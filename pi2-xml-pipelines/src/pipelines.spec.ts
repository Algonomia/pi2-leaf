import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { describe, expect, it } from 'vitest';

import {Pipeline, SanityValidator} from '@algonomia/xml-core';
import { OECDXSDValidator } from './OECD-GIR/schema/OECDXSDValidator';
import { OECDRulesValidator, OECDRulesCatalog } from './OECD-GIR/rules/OECDRulesValidator';
import { CoherenceCatalog } from './OECD-GIR/coherence/CoherenceValidator';
import { FrRulesCatalog } from './FRENCH-GIR/rules/FrRulesValidator';
import { OecdToLuTransformer } from './LU-GIR/transform/OecdToLuTransformer';
import { GirOecdPipeline } from './OECD-GIR/GirOecdPipeline';
import { GirOecdFrPipeline } from './FRENCH-GIR/GirOecdFrPipeline';
import { GirOecdLiPipeline } from './LI-GIR/GirOecdLiPipeline';
import { GirLuOecdPipeline } from './LU-GIR/GirLuOecdPipeline';
import { GirOecdLuPipeline } from './LU-GIR/GirOecdLuPipeline';
import { QdmttBePipeline } from './BELGIAN-QDMTT/QdmttBePipeline';

type TNestedBag = { [key: string]: TNestedBag };

const oecdXml = readFileSync(resolve(__dirname, 'OECD-GIR/valid-globe-2024.test.xml'), 'utf-8');

const luXml = `<?xml version="1.0" encoding="UTF-8"?>
<eForm>
  <guFile><eFormType>ACD_P2_GIR_XML</eFormType></guFile>
  <Payload>
    <GLOBE_OECD version="1.0">
      <MessageSpec>
        <TransmittingCountry>LU</TransmittingCountry>
        <ReceivingCountry>LU</ReceivingCountry>
        <MessageType>GIR</MessageType>
        <MessageRefId>LU2025LU0000000001</MessageRefId>
        <MessageTypeIndic>GIR101</MessageTypeIndic>
        <ReportingPeriod>2025-01-01</ReportingPeriod>
        <Timestamp>2025-04-07T14:30:00Z</Timestamp>
      </MessageSpec>
      <GLOBEBody>
        <GeneralSection>
          <RecJurCode>LU</RecJurCode>
          <DocSpec><DocTypeIndic>OECD1</DocTypeIndic><DocRefId>LU2025GEN0001</DocRefId></DocSpec>
        </GeneralSection>
      </GLOBEBody>
    </GLOBE_OECD>
  </Payload>
</eForm>`;

describe('pipelines produce the expected context bag', () => {
    it('gir-oecd: rules bag (sanity + oecd-rules + coherence) plus a separate xsd', async () => {
        const bag = (await GirOecdPipeline.run(oecdXml)) as TNestedBag;
        expect(Object.keys(bag)).toEqual(['oecd-gir', 'rules', 'xsd']);
        expect(Array.isArray(bag['xsd'])).toBe(true);
        expect(Array.isArray(bag['rules']['oecd-rules'])).toBe(true);
        expect(Array.isArray(bag['rules']['coherence'])).toBe(true);
    });

    it('gir-oecd-fr nests the OECD pipeline as a step and adds FR rules', async () => {
        const bag = (await GirOecdFrPipeline.run(oecdXml)) as TNestedBag;
        expect(Array.isArray(bag['oecd']['rules']['oecd-rules'])).toBe(true);
        expect(Array.isArray(bag['fr-rules'])).toBe(true);
    });

    it('gir-oecd-li nests the OECD pipeline and adds LI rules', async () => {
        const bag = (await GirOecdLiPipeline.run(oecdXml)) as TNestedBag;
        expect(Array.isArray(bag['oecd']['rules']['coherence'])).toBe(true);
        expect(Array.isArray(bag['li-rules'])).toBe(true);
    });

    it('gir-lu-oecd: produces the OECD-normalized doc mid-pipeline, then runs OECD + LU rules on it', async () => {
        const bag = await GirLuOecdPipeline.run(luXml);
        expect(bag['oecd-gir']).toContain('xmlns="urn:oecd:ties:globe:v2"');
        expect(Array.isArray(bag['lu-xsd'])).toBe(true);
        expect(Array.isArray(bag['oecd-rules'])).toBe(true);
        expect(Array.isArray(bag['lu-rules'])).toBe(true);
    });

    it('qdmtt-be runs the sanity step, the xsd step then the belgian business rules step', async () => {
        expect(Object.keys(await QdmttBePipeline.run(oecdXml))).toEqual(['qdmtt-be', 'qdmtt-sanity', 'qdmtt-xsd', 'qdmtt-rules']);
    });
});

describe('runChecks returns the error checks only, with no raw or transformed XML', () => {
    it('gir-oecd: flat sanity + xsd + oecd-rules + coherence, no national rules', async () => {
        const report = await GirOecdPipeline.runChecks(oecdXml);
        expect(Object.keys(report)).toEqual(['sanity', 'xsd', 'oecd-rules', 'coherence']);
        expect(Array.isArray(report['xsd'])).toBe(true);
        expect(Array.isArray(report['oecd-rules'])).toBe(true);
        expect(Array.isArray(report['coherence'])).toBe(true);
    });

    it('gir-lu-oecd: keeps LU xsd + national rules, drops lu-gir and the transformed oecd-gir', async () => {
        const report = await GirLuOecdPipeline.runChecks(luXml);
        expect(Object.keys(report)).toEqual(['sanity', 'xsd', 'oecd-rules', 'coherence', 'national-rules']);
        expect(Array.isArray(report['xsd'])).toBe(true);
        expect(Array.isArray(report['national-rules'])).toBe(true);
    });

    it('gir-oecd-fr: flattens the nested OECD bag and adds national rules, without submission-xml', async () => {
        const report = await GirOecdFrPipeline.runChecks(oecdXml);
        expect(Object.keys(report)).toEqual(['sanity', 'xsd', 'oecd-rules', 'coherence', 'national-rules']);
        expect(Array.isArray(report['oecd-rules'])).toBe(true);
        expect(Array.isArray(report['national-rules'])).toBe(true);
    });
});

describe('runForSubmission returns the checks plus the submission document', () => {
    it('gir-oecd-fr: France submits the OECD GIR input unchanged', async () => {
        const report = await GirOecdFrPipeline.runForSubmission(oecdXml);
        expect(Object.keys(report)).toEqual(
            ['submission-xml', 'sanity', 'xsd', 'oecd-rules', 'coherence', 'national-rules']
        );
        expect(report['submission-xml']).toContain('<GLOBE_OECD');
        expect(Array.isArray(report['national-rules'])).toBe(true);
    });

    it('gir-oecd-lu: submission-xml is the MyGuichet envelope validated against the LU xsd', async () => {
        const report = await GirOecdLuPipeline.runForSubmission(oecdXml);
        expect(report['submission-xml']).toContain('<eForm>');
        expect(Array.isArray(report['xsd'])).toBe(true);
        expect(Array.isArray(report['national-rules'])).toBe(true);
    });

    it('gir-oecd-lu: runChecks drops the submission-xml', async () => {
        const report = await GirOecdLuPipeline.runChecks(oecdXml);
        expect(Object.keys(report)).not.toContain('submission-xml');
    });
});

describe('gir-oecd-lu emits a Luxembourg submission', () => {
    it('wraps a namespace-less GLOBE_OECD in the MyGuichet envelope', async () => {
        const bag = await GirOecdLuPipeline.run(oecdXml);
        const submission = bag['lu-submission'] as string;
        expect(submission).toContain('<eForm>');
        expect(submission).toContain('<eFormType>ACD_P2_GIR_XML</eFormType>');
        expect(submission).toContain('<GLOBE_OECD');
        expect(submission).not.toContain('xmlns');
        expect(submission).not.toContain('stf:');
        expect(submission).not.toContain('schemaLocation');
        expect(Array.isArray(bag['lu-xsd'])).toBe(true);
    });

    it('OecdToLuTransformer is usable as a standalone step', () => {
        expect(OecdToLuTransformer.run(oecdXml)).toContain('<eFormType>ACD_P2_GIR_XML</eFormType>');
    });
});

describe('glue: an armada you compose by hand', () => {
    it('runs the chosen steps under chosen keys, including catalog-as-a-step', async () => {
        const custom = new Pipeline('src', [
            { step: SanityValidator, inputKey: 'src', outputKey: 'a' },
            { step: OECDXSDValidator, inputKey: 'src', outputKey: 'b' },
            { step: OECDRulesValidator, inputKey: 'src', outputKey: 'c' },
            { step: OECDRulesCatalog, inputKey: 'src', outputKey: 'oecd-catalog' },
            { step: CoherenceCatalog, inputKey: 'src', outputKey: 'coherence-catalog' },
        ]);
        const bag = (await custom.run(oecdXml)) as TNestedBag;
        expect(Object.keys(bag)).toEqual(['src', 'a', 'b', 'c', 'oecd-catalog', 'coherence-catalog']);
        expect(Array.isArray(bag['b'])).toBe(true);
        expect(bag['oecd-catalog']['OECD-GIR']).toBeDefined();
        expect(bag['coherence-catalog']['COHERENCE-CHECK']).toBeDefined();
    });
});

describe('rule catalogs', () => {
    it('each schematron ruleset exposes its own catalog keyed by ruleset name', () => {
        expect(OECDRulesCatalog.run()['OECD-GIR']).toBeDefined();
        expect(CoherenceCatalog.run()['COHERENCE-CHECK']).toBeDefined();
        expect(FrRulesCatalog.run()['FR-GIR']).toBeDefined();
    });
});
