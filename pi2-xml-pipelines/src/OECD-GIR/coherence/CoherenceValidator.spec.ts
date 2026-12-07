import {describe, expect, it} from 'vitest';

import {GirOecdPipeline} from '../GirOecdPipeline';
import {GirOecdFrPipeline} from '../../FRENCH-GIR/GirOecdFrPipeline';
import {CoherenceCatalog} from './CoherenceValidator';

const rulesXml = (reportingPeriod: string) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" version="1.0">
  <MessageSpec>
    <TransmittingCountry>FR</TransmittingCountry>
    <ReceivingCountry>FR</ReceivingCountry>
    <MessageType>GIR</MessageType>
    <MessageRefId>FR2024FR9999999999</MessageRefId>
    <MessageTypeIndic>GIR101</MessageTypeIndic>
    <ReportingPeriod>${reportingPeriod}</ReportingPeriod>
    <Timestamp>2024-04-07T14:30:00Z</Timestamp>
  </MessageSpec>
  <GLOBEBody>
    <GeneralSection>
      <CorporateStructure>
        <CE>
          <ID><TIN issuedBy="FR">500000000</TIN><ResCountryCode>FR</ResCountryCode>
            <Rules>GIR202</Rules><Rules>GIR203</Rules><Rules>GIR204</Rules>
            <GlobeStatus>GIR301</GlobeStatus></ID>
        </CE>
        <CE>
          <ID><TIN issuedBy="FR">600000000</TIN><ResCountryCode>FR</ResCountryCode>
            <Rules>GIR202</Rules>
            <GlobeStatus>GIR301</GlobeStatus></ID>
        </CE>
        <CE>
          <ID><TIN issuedBy="FR">700000000</TIN><ResCountryCode>FR</ResCountryCode>
            <Rules>GIR202</Rules><Rules>GIR203</Rules><Rules>GIR204</Rules><Rules>GIR205</Rules>
            <GlobeStatus>GIR301</GlobeStatus></ID>
        </CE>
        <CE>
          <ID><TIN issuedBy="US">800000000</TIN><ResCountryCode>US</ResCountryCode>
            <Rules>GIR205</Rules>
            <GlobeStatus>GIR301</GlobeStatus></ID>
        </CE>
        <CE>
          <ID><TIN issuedBy="US">900000000</TIN><ResCountryCode>US</ResCountryCode>
            <Rules>GIR202</Rules>
            <GlobeStatus>GIR301</GlobeStatus></ID>
        </CE>
      </CorporateStructure>
    </GeneralSection>
  </GLOBEBody>
</GLOBE_OECD>`;

const RULES_XML_2025 = rulesXml('2025-01-01');
const RULES_XML_2024 = rulesXml('2024-01-01');

// Fixture for ALGO00017: GIR1205 (Transitional CbCR SH – Routine profit test) + PBT/SBIE coherence.
const sbieXml = (opts: { safeHarbour?: string; profit: number; sbie: number }) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" version="1.0">
  <MessageSpec>
    <ReportingPeriod>2025-01-01</ReportingPeriod>
  </MessageSpec>
  <GLOBEBody>
    <Summary>
      <Jurisdiction><JurisdictionName>FR</JurisdictionName></Jurisdiction>
      ${opts.safeHarbour ? `<SafeHarbour>${opts.safeHarbour}</SafeHarbour>` : ''}
    </Summary>
    <JurisdictionSection>
      <Jurisdiction>FR</Jurisdiction>
      <GLoBETax>
        <ETR>
          <ETRStatus>
            <ETRException>
              <TransitionalCbCRSafeHarbour><Profit>${opts.profit}</Profit></TransitionalCbCRSafeHarbour>
            </ETRException>
            <ETRComputation>
              <OverallComputation>
                <SubstanceExclusion><Total>${opts.sbie}</Total></SubstanceExclusion>
              </OverallComputation>
            </ETRComputation>
          </ETRStatus>
        </ETR>
      </GLoBETax>
    </JurisdictionSection>
  </GLOBEBody>
</GLOBE_OECD>`;

// Fixture for ALGO00014: a QIIR/Exception TIN must resolve to a CE or an UPE declaring GIR201/GIR202.
const exceptionXml = (refTin: string) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" version="1.0">
  <MessageSpec>
    <ReportingPeriod>2025-01-01</ReportingPeriod>
  </MessageSpec>
  <GLOBEBody>
    <GeneralSection>
      <CorporateStructure>
        <UPE>
          <OtherUPE>
            <ID><TIN issuedBy="FR">100000000</TIN><Rules>GIR201</Rules></ID>
          </OtherUPE>
          <ExcludedUPE>
            <ID><TIN issuedBy="FR">200000000</TIN><Rules>GIR205</Rules></ID>
          </ExcludedUPE>
        </UPE>
        <CE>
          <ID><TIN issuedBy="FR">300000000</TIN><Rules>GIR202</Rules></ID>
        </CE>
        <CE>
          <ID><TIN issuedBy="FR">400000000</TIN><Rules>GIR205</Rules></ID>
        </CE>
        <CE>
          <ID><TIN issuedBy="FR">999999999</TIN><Rules>GIR202</Rules></ID>
          <QIIR>
            <POPE-IPE>GIR901</POPE-IPE>
            <Exception>
              <ExceptionRule><Art2.1.3>true</Art2.1.3></ExceptionRule>
              <TIN issuedBy="FR">${refTin}</TIN>
            </Exception>
          </QIIR>
        </CE>
      </CorporateStructure>
    </GeneralSection>
  </GLOBEBody>
</GLOBE_OECD>`;

// Fixture for ALGO00018: a CEComputation deferred-tax Adjustment may only carry a Recast on GIR2516.
const recastXml = (item: string) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" version="1.0">
  <MessageSpec>
    <ReportingPeriod>2025-01-01</ReportingPeriod>
  </MessageSpec>
  <GLOBEBody>
    <JurisdictionSection>
      <Jurisdiction>FR</Jurisdiction>
      <GLoBETax>
        <ETR>
          <ETRStatus>
            <ETRComputation>
              <CEComputation>
                <AdjustedCoveredTax>
                  <DeferTaxAdjustAmt>
                    <Total>0</Total>
                    <DeferTaxExpense>0</DeferTaxExpense>
                    <Adjustment>
                      <Amount>100</Amount>
                      <AdjustmentItem>${item}</AdjustmentItem>
                      <Recast><Higher>10</Higher><Lower>5</Lower></Recast>
                    </Adjustment>
                  </DeferTaxAdjustAmt>
                </AdjustedCoveredTax>
                <TIN issuedBy="FR">123456789</TIN>
              </CEComputation>
            </ETRComputation>
          </ETRStatus>
        </ETR>
      </GLoBETax>
    </JurisdictionSection>
  </GLOBEBody>
</GLOBE_OECD>`;

// Fixture for ALGO00021 / ALGO00001 simplified-reporting coupling.
// OverallComputation/FANIL is intentionally set so it does NOT match the sum of
// CEComputation/AdjustedFANIL/FANIL, so ALGO00001 fires whenever it is not skipped.
const simplifiedXml = (opts: { topUpTax: number; simplified?: boolean; withCE?: boolean }) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" version="1.0">
  <MessageSpec>
    <ReportingPeriod>2025-01-01</ReportingPeriod>
  </MessageSpec>
  <GLOBEBody>
    <JurisdictionSection>
      <Jurisdiction>FR</Jurisdiction>
      <GLoBETax>
        <ETR>
          <ETRStatus>
            <ETRComputation>
              <OverallComputation>
                <FANIL>1000</FANIL>
                <TopUpTax>${opts.topUpTax}</TopUpTax>
              </OverallComputation>
              ${opts.withCE ? `<CEComputation>
                <AdjustedFANIL><FANIL>0</FANIL></AdjustedFANIL>
                <TIN issuedBy="FR">123456789</TIN>
              </CEComputation>` : ''}
            </ETRComputation>
          </ETRStatus>
          ${opts.simplified === undefined ? '' : `<Election><SimplifiedReporting>${opts.simplified}</SimplifiedReporting></Election>`}
        </ETR>
      </GLoBETax>
    </JurisdictionSection>
  </GLOBEBody>
</GLOBE_OECD>`;

// Fixture for ALGO00024 / ALGO00025: per-subgroup excess negative tax expense checks.
// ALGO00024 -> Art4.1.5 elected + NetGlobeIncome/Total > 0 + AdjustedCoveredTax/Total < 0 => GeneratedInRFY > 0.
// ALGO00025 -> GeneratedInRFY > 0 => Remaining > 0.
const enteXml = (opts: {
    art415?: boolean;
    netGlobeIncome?: number;
    adjustedCoveredTax?: number;
    generatedInRfy?: number;
    remaining?: number;
}) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" version="1.0">
  <MessageSpec>
    <ReportingPeriod>2025-01-01</ReportingPeriod>
  </MessageSpec>
  <GLOBEBody>
    <JurisdictionSection>
      <Jurisdiction>FR</Jurisdiction>
      <GLoBETax>
        <ETR>
          <ETRStatus>
            <ETRComputation>
              <OverallComputation>
                ${opts.netGlobeIncome === undefined ? '' : `<NetGlobeIncome><Total>${opts.netGlobeIncome}</Total></NetGlobeIncome>`}
                ${opts.adjustedCoveredTax === undefined ? '' : `<AdjustedCoveredTax><Total>${opts.adjustedCoveredTax}</Total></AdjustedCoveredTax>`}
                ${(opts.generatedInRfy === undefined && opts.remaining === undefined) ? '' : `<ExcessNegTaxExpense>${opts.generatedInRfy === undefined ? '' : `<GeneratedInRFY>${opts.generatedInRfy}</GeneratedInRFY>`}${opts.remaining === undefined ? '' : `<Remaining>${opts.remaining}</Remaining>`}</ExcessNegTaxExpense>`}
              </OverallComputation>
            </ETRComputation>
          </ETRStatus>
          ${opts.art415 === undefined ? '' : `<Election><Art4.1.5>${opts.art415}</Art4.1.5></Election>`}
        </ETR>
      </GLoBETax>
    </JurisdictionSection>
  </GLOBEBody>
</GLOBE_OECD>`;

// Fixture for ALGO00022: every JurisdictionSection/Jurisdiction that is also an
// automatic-exchange jurisdiction must be listed in GeneralSection/RecJurCode.
const recJurXml = (recCodes: string[], jurisdictions: string[]) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" version="1.0">
  <MessageSpec>
    <ReportingPeriod>2025-01-01</ReportingPeriod>
  </MessageSpec>
  <GLOBEBody>
    <GeneralSection>
      ${recCodes.map(c => `<RecJurCode>${c}</RecJurCode>`).join('\n      ')}
    </GeneralSection>
    ${jurisdictions.map(j => `<JurisdictionSection><Jurisdiction>${j}</Jurisdiction></JurisdictionSection>`).join('\n    ')}
  </GLOBEBody>
</GLOBE_OECD>`;

// Fixture for ALGO00003: a parent CE (owner of another CE) that applies the IIR
// (Rules GIR201/GIR202) and carries no QIIR is flagged, but a parent with neither rule is excluded.
const parentQiirXml = (parentRules: string[], parentHasQiir: boolean) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" version="1.0">
  <MessageSpec>
    <ReportingPeriod>2025-01-01</ReportingPeriod>
  </MessageSpec>
  <GLOBEBody>
    <GeneralSection>
      <CorporateStructure>
        <CE>
          <ID>
            <TIN issuedBy="FR">111111111</TIN>
            ${parentRules.map(r => `<Rules>${r}</Rules>`).join('\n            ')}
          </ID>
          ${parentHasQiir ? '<QIIR><POPE-IPE>GIR901</POPE-IPE></QIIR>' : ''}
        </CE>
        <CE>
          <ID><TIN issuedBy="FR">222222222</TIN><Rules>GIR205</Rules></ID>
          <Ownership><TIN issuedBy="FR">111111111</TIN></Ownership>
        </CE>
      </CorporateStructure>
    </GeneralSection>
  </GLOBEBody>
</GLOBE_OECD>`;

const coherence = async (xml: string): Promise<any[]> =>
    (await GirOecdPipeline.run(xml) as any)['rules']['coherence'];
const coherenceFr = async (xml: string): Promise<any[]> =>
    (await GirOecdFrPipeline.run(xml) as any)['oecd']['rules']['coherence'];
const coh = (errors: any[], patternId: string) =>
    (errors ?? []).filter((e: any) => e.patternId === patternId);

describe('Coherence-check schematron', () => {
    it('exposes the ALGO coherence catalog in OECD-GIR', () => {
        const catalog = CoherenceCatalog.run();
        expect(catalog['COHERENCE-CHECK']).toBeDefined();
        const ids = catalog['COHERENCE-CHECK'].map((r: any) => r.ruleId);
        expect(ids).toEqual(expect.arrayContaining([
            'ALGO00001', 'ALGO00002', 'ALGO00003', 'ALGO00004',
            'ALGO00005', 'ALGO00006', 'ALGO00007', 'ALGO00008',
            'ALGO00009', 'ALGO00010', 'ALGO00011', 'ALGO00012',
            'ALGO00013', 'ALGO00014', 'ALGO00015', 'ALGO00016',
            'ALGO00017', 'ALGO00018', 'ALGO00019',
        ]));
    });

    it('exposes the ALGO coherence catalog in FR-GIR as well', () => {
        const catalog = CoherenceCatalog.run();
        const ids = (catalog['COHERENCE-CHECK'] ?? []).map((r: any) => r.ruleId);
        expect(ids).toEqual(expect.arrayContaining([
            'ALGO00001', 'ALGO00016',
        ]));
    });

    it('flags declared Rules incoherent with the 2025 jurisdiction column (ALGO00016)', async () => {
        const errors = coh(await coherence(RULES_XML_2025), 'rule-ALGO00016');
        expect(errors.length).toBe(3);

        const e = errors.find((x: any) => x.message.includes('CE TIN=600000000'));
        expect(e.message).toMatch(/declares Rules 'GIR202' but the rules applicable .* 2025 are 'GIR202; GIR203; GIR204'/);

        const f = errors.find((x: any) => x.message.includes('CE TIN=700000000'));
        expect(f.message).toMatch(/declares Rules 'GIR202; GIR203; GIR204; GIR205'/);

        const h = errors.find((x: any) => x.message.includes('CE TIN=900000000'));
        expect(h.message).toMatch(/declares Rules 'GIR202' but the rules applicable .* 2025 are 'GIR205'/);

        expect(errors.some((x: any) => x.message.includes('CE TIN=500000000'))).toBe(false);
        expect(errors.some((x: any) => x.message.includes('CE TIN=800000000'))).toBe(false);
    });

    it('uses the 2024 jurisdiction column for a 2024 reporting period (ALGO00016)', async () => {
        const errors = coh(await coherence(RULES_XML_2024), 'rule-ALGO00016');

        const d = errors.find((x: any) => x.message.includes('CE TIN=500000000'));
        expect(d.message).toMatch(/the rules applicable .* 2024 are 'GIR202; GIR204'/);
        expect(errors.some((x: any) => x.message.includes('CE TIN=600000000'))).toBe(true);

        expect(errors.some((x: any) => x.message.includes('CE TIN=800000000'))).toBe(false);
    });

    it('flags GIR1205 with positive PBT but non-positive SBIE (ALGO00017)', async () => {
        const errors = coh(await coherence(sbieXml({ safeHarbour: 'GIR1205', profit: 1000, sbie: 0 })), 'rule-ALGO00017');
        expect(errors.length).toBe(1);
        expect(errors[0].message).toMatch(/Routine profit test \(GIR1205\) with a positive profit before tax \(1000\) but reports a non-positive substance-based income exclusion \(SBIE=0\)/);
    });

    it('does not flag ALGO00017 when SBIE is positive, PBT non-positive, or GIR1205 not elected', async () => {
        expect(coh(await coherence(sbieXml({ safeHarbour: 'GIR1205', profit: 1000, sbie: 5000 })), 'rule-ALGO00017').length).toBe(0);
        expect(coh(await coherence(sbieXml({ safeHarbour: 'GIR1205', profit: 0, sbie: 0 })), 'rule-ALGO00017').length).toBe(0);
        expect(coh(await coherence(sbieXml({ safeHarbour: 'GIR1204', profit: 1000, sbie: 0 })), 'rule-ALGO00017').length).toBe(0);
    });

    it('accepts a QIIR/Exception TIN pointing to an UPE declaring GIR201/GIR202 (ALGO00014)', async () => {
        // 100000000 is an OtherUPE declaring GIR201.
        expect(coh(await coherence(exceptionXml('100000000')), 'rule-ALGO00014').length).toBe(0);
        // 300000000 is a CE declaring GIR202.
        expect(coh(await coherence(exceptionXml('300000000')), 'rule-ALGO00014').length).toBe(0);
    });

    it('flags a QIIR/Exception TIN pointing to a CE or UPE without GIR201/GIR202 (ALGO00014)', async () => {
        // 200000000 is an ExcludedUPE declaring only GIR205.
        const upeErrors = coh(await coherence(exceptionXml('200000000')), 'rule-ALGO00014');
        expect(upeErrors.length).toBe(1);
        expect(upeErrors[0].message).toMatch(/TIN '200000000'.*must point to a CE or an UPE declaring Rules GIR201 or GIR202/);

        // 400000000 is a CE declaring only GIR205.
        expect(coh(await coherence(exceptionXml('400000000')), 'rule-ALGO00014').length).toBe(1);
    });

    it('flags a deferred-tax Recast filled on an AdjustmentItem other than GIR2516 (ALGO00018)', async () => {
        const errors = coh(await coherence(recastXml('GIR2511')), 'rule-ALGO00018');
        expect(errors.length).toBe(1);
        expect(errors[0].message).toMatch(/Recast \(Lower\/Higher\) on AdjustmentItem 'GIR2511' but Recast may only be filled on GIR2516/);
    });

    it('does not flag a deferred-tax Recast filled on GIR2516 (ALGO00018)', async () => {
        expect(coh(await coherence(recastXml('GIR2516')), 'rule-ALGO00018').length).toBe(0);
    });

    it('flags an IIR parent CE without a QIIR but excludes one with neither GIR201 nor GIR202 (ALGO00003)', async () => {
        const iirErr = coh(await coherence(parentQiirXml(['GIR201'], false)), 'rule-ALGO00003');
        expect(iirErr.length).toBe(1);
        expect(iirErr[0].message).toMatch(/CE TIN=111111111.*does not carry a QIIR element/);

        expect(coh(await coherence(parentQiirXml(['GIR202'], false)), 'rule-ALGO00003').length).toBe(1);

        expect(coh(await coherence(parentQiirXml(['GIR205'], false)), 'rule-ALGO00003').length).toBe(0);

        expect(coh(await coherence(parentQiirXml(['GIR201'], true)), 'rule-ALGO00003').length).toBe(0);
    });

    it('exposes the new ALGO00021 rule in the catalog', () => {
        const ids = CoherenceCatalog.run()['COHERENCE-CHECK'].map((r: any) => r.ruleId);
        expect(ids).toContain('ALGO00021');
    });

    it('warns when TopUpTax is 0 and simplified reporting is not elected (ALGO00021)', async () => {
        const warn = coh(await coherence(simplifiedXml({ topUpTax: 0, withCE: true })), 'rule-ALGO00021');
        expect(warn.length).toBe(1);
        expect(warn[0].message).toMatch(/eligible for simplified reporting/);

        expect(coh(await coherence(simplifiedXml({ topUpTax: 0, simplified: false, withCE: true })), 'rule-ALGO00021').length).toBe(1);
    });

    it('does not warn (ALGO00021) when simplified reporting is elected or TopUpTax is positive', async () => {
        expect(coh(await coherence(simplifiedXml({ topUpTax: 0, simplified: true, withCE: true })), 'rule-ALGO00021').length).toBe(0);
        expect(coh(await coherence(simplifiedXml({ topUpTax: 100, withCE: true })), 'rule-ALGO00021').length).toBe(0);
    });

    it('skips the OverallComputation-to-CE sum checks under simplified reporting (ALGO00001)', async () => {
        expect(coh(await coherence(simplifiedXml({ topUpTax: 100, withCE: true })), 'rule-ALGO00001').length).toBeGreaterThan(0);

        expect(coh(await coherence(simplifiedXml({ topUpTax: 100, simplified: true, withCE: true })), 'rule-ALGO00001').length).toBe(0);

        expect(coh(await coherence(simplifiedXml({ topUpTax: 0, withCE: false })), 'rule-ALGO00001').length).toBe(0);

        // No CEComputation but positive TopUpTax -> not eligible, mismatch still flagged.
        expect(coh(await coherence(simplifiedXml({ topUpTax: 100, withCE: false })), 'rule-ALGO00001').length).toBeGreaterThan(0);
    });

    it('exposes the new ALGO00022 rule in the catalog', () => {
        const ids = CoherenceCatalog.run()['COHERENCE-CHECK'].map((r: any) => r.ruleId);
        expect(ids).toContain('ALGO00022');
    });

    it('does not flag ALGO00022 when every auto-exchange JurisdictionSection is listed in RecJurCode', async () => {
        // JurisdictionSections DE and LU (both auto-exchange) are both present in RecJurCode.
        expect(coh(await coherence(recJurXml(['DE', 'LU'], ['DE', 'LU'])), 'rule-ALGO00022').length).toBe(0);
    });

    it('ignores auto-exchange codes that are not declared as a JurisdictionSection (ALGO00022)', async () => {
        // BR is the only JurisdictionSection (and BR is not in the auto list), so nothing is required —
        // none of the 36 auto-exchange codes need to be in RecJurCode.
        expect(coh(await coherence(recJurXml([], ['BR'])), 'rule-ALGO00022').length).toBe(0);
    });

    it('flags an auto-exchange JurisdictionSection jurisdiction missing from RecJurCode (ALGO00022)', async () => {
        // DE and LU JurisdictionSections (both auto-exchange) are declared, but RecJurCode only lists DE.
        const errors = coh(await coherence(recJurXml(['DE'], ['DE', 'LU'])), 'rule-ALGO00022');
        expect(errors.length).toBe(1);
        expect(errors[0].message).toMatch(/missing automatic-exchange jurisdiction\(s\) declared as a JurisdictionSection: LU/);
    });

    it('does not require a non-auto-exchange JurisdictionSection jurisdiction in RecJurCode (ALGO00022)', async () => {
        // US is a JurisdictionSection but not in the auto-exchange list, so it is not required.
        expect(coh(await coherence(recJurXml([], ['US'])), 'rule-ALGO00022').length).toBe(0);
    });

    it('exposes the new ALGO00024 and ALGO00025 rules in the catalog', () => {
        const ids = CoherenceCatalog.run()['COHERENCE-CHECK'].map((r: any) => r.ruleId);
        expect(ids).toContain('ALGO00024');
        expect(ids).toContain('ALGO00025');
    });

    it('flags Art4.1.5 + positive NetGlobeIncome + negative AdjustedCoveredTax with non-positive GeneratedInRFY (ALGO00024)', async () => {
        const errors = coh(await coherence(enteXml({ art415: true, netGlobeIncome: 1000, adjustedCoveredTax: -50, generatedInRfy: 0, remaining: 10 })), 'rule-ALGO00024');
        expect(errors.length).toBe(1);
        expect(errors[0].message).toMatch(/OverallComputation\/ExcessNegTaxExpense\/GeneratedInRFY \(0\) must be greater than 0/);

        expect(coh(await coherence(enteXml({ art415: true, netGlobeIncome: 1000, adjustedCoveredTax: -50 })), 'rule-ALGO00024').length).toBe(1);
    });

    it('does not flag ALGO00024 when GeneratedInRFY is positive or a precondition is unmet', async () => {
        expect(coh(await coherence(enteXml({ art415: true, netGlobeIncome: 1000, adjustedCoveredTax: -50, generatedInRfy: 30, remaining: 30 })), 'rule-ALGO00024').length).toBe(0);
        expect(coh(await coherence(enteXml({ art415: false, netGlobeIncome: 1000, adjustedCoveredTax: -50, generatedInRfy: 0 })), 'rule-ALGO00024').length).toBe(0);
        expect(coh(await coherence(enteXml({ art415: true, netGlobeIncome: 0, adjustedCoveredTax: -50, generatedInRfy: 0 })), 'rule-ALGO00024').length).toBe(0);
        expect(coh(await coherence(enteXml({ art415: true, netGlobeIncome: 1000, adjustedCoveredTax: 50, generatedInRfy: 0 })), 'rule-ALGO00024').length).toBe(0);
    });

    it('flags a positive GeneratedInRFY with a non-positive Remaining (ALGO00025)', async () => {
        const errors = coh(await coherence(enteXml({ generatedInRfy: 40, remaining: 0 })), 'rule-ALGO00025');
        expect(errors.length).toBe(1);
        expect(errors[0].message).toMatch(/GeneratedInRFY is positive \(40\), so OverallComputation\/ExcessNegTaxExpense\/Remaining \(0\) must be greater than 0/);

        expect(coh(await coherence(enteXml({ generatedInRfy: 40 })), 'rule-ALGO00025').length).toBe(1);
    });

    it('does not flag ALGO00025 when Remaining is positive or GeneratedInRFY is non-positive', async () => {
        expect(coh(await coherence(enteXml({ generatedInRfy: 40, remaining: 40 })), 'rule-ALGO00025').length).toBe(0);
        // GeneratedInRFY = 0 -> context not matched, no flag.
        expect(coh(await coherence(enteXml({ generatedInRfy: 0, remaining: 0 })), 'rule-ALGO00025').length).toBe(0);
    });

    it('runs the coherence rules for the FR-GIR validator as well', async () => {
        const errors = await coherenceFr(RULES_XML_2025);
        expect(coh(errors, 'rule-ALGO00016').length).toBe(3);
    });
});
