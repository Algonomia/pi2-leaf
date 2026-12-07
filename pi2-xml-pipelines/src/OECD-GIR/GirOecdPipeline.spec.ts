import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { describe, expect, it } from 'vitest';

import {GirOecdPipeline} from './GirOecdPipeline';
import {OECDRulesCatalog, type TOecdRulesParameters} from './rules/OECDRulesValidator';

const GIR_XML = readFileSync(resolve(__dirname, 'valid-globe-2024.test.xml'), 'utf-8');

const xsdErrors = (bag: any) => bag['xsd'];
const oecdRules = (bag: any): any[] => bag['rules']['oecd-rules'];

describe('GirOecdPipeline', () => {
    it('should validate XML and return XSD results', async () => {
        const bag: any = await GirOecdPipeline.run(GIR_XML);
        expect(bag['xsd']).toBeDefined();
        expect(Array.isArray(xsdErrors(bag))).toBe(true);
    });

    it('should produce a schematron report', async () => {
        const bag: any = await GirOecdPipeline.run(GIR_XML);
        expect(bag['rules']['oecd-rules']).toBeDefined();
        expect(Array.isArray(oecdRules(bag))).toBe(true);
    });

    it('should reject XML with DOCTYPE declarations', async () => {
        await expect(
            GirOecdPipeline.run('<!DOCTYPE foo><root/>')
        ).rejects.toThrow(/DOCTYPE.*ENTITY.*ATTLIST.*not allowed/);
    });

    it('should reject XML with ENTITY declarations', async () => {
        await expect(
            GirOecdPipeline.run('<!ENTITY foo "bar"><root/>')
        ).rejects.toThrow(/DOCTYPE.*ENTITY.*ATTLIST.*not allowed/);
    });

    it('should reject XML with external ATTLIST SYSTEM declarations', async () => {
        await expect(
            GirOecdPipeline.run('<root><!ATTLIST foo bar SYSTEM "http://evil.com"></root>')
        ).rejects.toThrow(/DOCTYPE.*ENTITY.*ATTLIST.*not allowed/);
    });

    it('should reject XML with external ATTLIST PUBLIC declarations', async () => {
        await expect(
            GirOecdPipeline.run('<root><!ATTLIST foo bar PUBLIC "http://evil.com"></root>')
        ).rejects.toThrow(/DOCTYPE.*ENTITY.*ATTLIST.*not allowed/);
    });

    it('should reject oversized input', async () => {
        const xml = '<r>' + 'x'.repeat(1024) + '</r>';
        await expect(
            GirOecdPipeline.run(xml, { maxMBInputSize: 1 / 1024 })
        ).rejects.toThrow(/exceeds maximum allowed size/);
    });

    it('should accept input within size limit', async () => {
        const bag: any = await GirOecdPipeline.run(GIR_XML, { maxMBInputSize: 50 });
        expect(bag['xsd']).toBeDefined();
    });

    it('should return XSD errors for invalid XML', async () => {
        const bag: any = await GirOecdPipeline.run('<?xml version="1.0" encoding="UTF-8"?><NotAValidGIRRoot/>');
        expect(xsdErrors(bag).length).toBeGreaterThan(0);
    });

    it('should handle deeply nested XML without crashing', async () => {
        const depth = 1_000;
        const xml = '<a>'.repeat(depth) + '<b/>' + '</a>'.repeat(depth);
        const bag: any = await GirOecdPipeline.run(xml);
        expect(xsdErrors(bag).length).toBeGreaterThan(0);
    });

    it('should respect timeout option', async () => {
        const bag: any = await GirOecdPipeline.run(GIR_XML, { timeoutMs: 60_000 });
        expect(bag['xsd']).toBeDefined();
    });

    it('should populate patternId for a triggered schematron rule (rule-60001)', async () => {
        const xml = GIR_XML.replace(
            /<MessageRefId>[^<]*<\/MessageRefId>/,
            '<MessageRefId>INVALID-REFID</MessageRefId>'
        );
        const bag: any = await GirOecdPipeline.run(xml);
        const rule60001 = oecdRules(bag).filter((e: any) => e.patternId === 'rule-60001');
        expect(rule60001.length).toBeGreaterThan(0);
        expect(rule60001[0].xPath).toMatch(/MessageRefId/);
    });

    const withRules = (otherUpeRules: string[], ceRules: string[]): string => {
        const toXml = (rules: string[]) => rules.map((r) => `<Rules>${r}</Rules>`).join('');
        return GIR_XML
            .replace(/<GloBEStatus>GIR301<\/GloBEStatus>\s*<Rules>GIR201<\/Rules>/, `<GloBEStatus>GIR301</GloBEStatus>${toXml(otherUpeRules)}`)
            .replace(/<GloBEStatus>GIR302<\/GloBEStatus>\s*<Rules>GIR201<\/Rules>/, `<GloBEStatus>GIR302</GloBEStatus>${toXml(ceRules)}`);
    };
    const rule70012 = (bag: any): any[] => oecdRules(bag).filter((e: any) => e.patternId === 'rule-70012');

    it('should accept same-jurisdiction entities declaring the same Rules in a different order (rule-70012)', async () => {
        const bag: any = await GirOecdPipeline.run(withRules(['GIR201', 'GIR202', 'GIR203'], ['GIR203', 'GIR201', 'GIR202']));
        expect(rule70012(bag)).toHaveLength(0);
    });

    it('should reject same-jurisdiction entities declaring different Rules (rule-70012)', async () => {
        const bag: any = await GirOecdPipeline.run(withRules(['GIR201', 'GIR202', 'GIR203'], ['GIR201', 'GIR202']));
        expect(rule70012(bag)).toHaveLength(1);
    });

    it('should ignore GIR204 when comparing same-jurisdiction Rules (rule-70012)', async () => {
        const bag: any = await GirOecdPipeline.run(withRules(['GIR201', 'GIR202'], ['GIR202', 'GIR204', 'GIR201']));
        expect(rule70012(bag)).toHaveLength(0);
    });

    const UK_STYLE_PARAMETERS: TOecdRulesParameters = {
        integerTolerance: 'outward-integer-bounds',
        rule70105Comparison: 'integer-tolerance',
        amountPairSign: 'lexical',
        rule60019Reference: 'receiving-country',
    };
    const localLodgement = GIR_XML
        .replace(/<TransmittingCountry>[^<]*<\/TransmittingCountry>/, '<TransmittingCountry>FR</TransmittingCountry>')
        .replace(/<ReceivingCountry>[^<]*<\/ReceivingCountry>/, '<ReceivingCountry>GB</ReceivingCountry>')
        .replace(/(<FilingCE>[\s\S]*?<Role>)[^<]*(<\/Role>)/, '$1GIR403$2')
        .replace('<GeneralSection>', '<GeneralSection><RecJurCode>GB</RecJurCode>');
    const rule60019 = (errors: any[]) => errors.filter((e: any) => e.patternId === 'rule-60019-generalsection');

    it('should run the OECD rules under the given parameters (withRulesParameters)', async () => {
        const defaults: any = await GirOecdPipeline.run(localLodgement);
        const variant: any = await GirOecdPipeline.withRulesParameters(UK_STYLE_PARAMETERS).run(localLodgement);
        expect(rule60019(defaults['rules']['oecd-rules'])).toHaveLength(1);
        expect(rule60019(variant['rules']['oecd-rules'])).toHaveLength(0);
        expect(variant['xsd']).toBeDefined();
    });

    it('should build a checks report from the parameterized rules (withRulesParameters)', async () => {
        const report: any = await GirOecdPipeline.withRulesParameters(UK_STYLE_PARAMETERS).runChecks(localLodgement);
        expect(Object.keys(report)).toEqual(['sanity', 'xsd', 'oecd-rules', 'coherence']);
        expect(rule60019(report['oecd-rules'])).toHaveLength(0);
    });

    it('should reject unknown rules parameter values when the variant is built', () => {
        const bogus = {...UK_STYLE_PARAMETERS, amountPairSign: 'absolute'} as unknown as TOecdRulesParameters;
        expect(() => GirOecdPipeline.withRulesParameters(bogus)).toThrow(/amountPairSign/);
    });

    it('should expose a rules catalog with errorType, ruleId and description', () => {
        const catalog = OECDRulesCatalog.run();
        expect(catalog['OECD-GIR']).toBeDefined();
        const rules = catalog['OECD-GIR'];
        expect(rules.length).toBe(158);

        const r60001 = rules.find((r: any) => r.patternId === 'rule-60001');
        expect(r60001).toMatchObject({
            patternId: 'rule-60001',
            errorType: 'Severe record errors',
            ruleId: '60001',
        });
        expect(r60001!.rule).toBeTruthy();
        expect(r60001!.description).toBeTruthy();
        expect(`${r60001!.rule} ${r60001!.description}`).toMatch(/MessageRefId/i);

        const types = new Set(rules.map((r: any) => r.errorType));
        expect(types.has('Severe record errors')).toBe(true);
        expect(types.has('Other record errors')).toBe(true);
    });

    it('should never return an empty patternId on a failed assertion', async () => {
        const xml = GIR_XML.replace(
            /<MessageRefId>[^<]*<\/MessageRefId>/,
            '<MessageRefId>INVALID-REFID</MessageRefId>'
        );
        const bag: any = await GirOecdPipeline.run(xml);
        const errors = oecdRules(bag);

        expect(errors.length).toBeGreaterThan(0);
        for (const err of errors) {
            expect(err.patternId).not.toBe('');
            expect(err.patternId).toMatch(/^rule-/);
        }
    });
});
