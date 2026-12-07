import {describe, expect, it} from 'vitest';

import type {SchematronErrors} from '@algonomia/xml-core';
import type {TChecksReport} from '../OECD-GIR/reports';
import {GirOecdUkPipeline} from './GirOecdUkPipeline';

// A UK GIR is a plain OECD GLOBE_OECD document (urn:oecd:ties:globe:v2) filed with HMRC.
const ukXml = (opts: {transmittingCountry?: string; messageTypeIndic?: string; role?: string; body?: string} = {}) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" xmlns:stf="urn:oecd:ties:globestf:v5" version="1.0">
  <MessageSpec>
    <SendingEntityIN>XXPLR0123456789</SendingEntityIN>
    <TransmittingCountry>${opts.transmittingCountry ?? 'GB'}</TransmittingCountry>
    <ReceivingCountry>GB</ReceivingCountry>
    <MessageType>GIR</MessageType>
    <MessageRefId>GB2025GB-XXPLR0123456789-A123BCDEF45678</MessageRefId>
    <MessageTypeIndic>${opts.messageTypeIndic ?? 'GIR101'}</MessageTypeIndic>
    <ReportingPeriod>2025-12-31</ReportingPeriod>
    <Timestamp>2026-01-15T10:00:00Z</Timestamp>
  </MessageSpec>
  <GLOBEBody>
    <FilingInfo>
      <DocSpec><stf:DocTypeIndic>OECD1</stf:DocTypeIndic><stf:DocRefId>GB2025GB-XXPLR0123456789-A123BCDEF45678-FI1</stf:DocRefId></DocSpec>
      <FilingCE><ResCountryCode>GB</ResCountryCode><Name>ACME Holdings plc</Name><TIN issuedBy="GB">1234567890</TIN><Role>${opts.role ?? 'GIR401'}</Role></FilingCE>
      <Period><Start>2025-01-01</Start><End>2025-12-31</End></Period>
    </FilingInfo>
    <GeneralSection>
      <RecJurCode>GB</RecJurCode>
      <DocSpec><stf:DocTypeIndic>OECD1</stf:DocTypeIndic><stf:DocRefId>GB2025GB-XXPLR0123456789-A123BCDEF45678-GS1</stf:DocRefId></DocSpec>
    </GeneralSection>
    ${opts.body ?? ''}
  </GLOBEBody>
</GLOBE_OECD>`;

const ceComputation = (inner: string) => `<JurisdictionSection><GLoBETax><ETR><ETRStatus><ETRComputation>${inner}</ETRComputation></ETRStatus></ETR></GLoBETax></JurisdictionSection>`;

const oecdFirings = (report: TChecksReport, patternIdPrefix: string) =>
    (report['oecd-rules'] as SchematronErrors[]).filter(e => e.patternId.startsWith(patternIdPrefix));

describe('GirOecdUkPipeline', () => {
    it('should_report_every_step_under_the_national_report_keys', async () => {
        const report = await GirOecdUkPipeline.runChecks(ukXml());
        expect(Object.keys(report)).toEqual(['sanity', 'xsd', 'oecd-rules', 'coherence', 'national-rules']);
    });

    it('should_report_HMRC_rules_as_national_rules', async () => {
        const report = await GirOecdUkPipeline.runChecks(ukXml({messageTypeIndic: 'GIR103'}));
        expect((report['national-rules'] as SchematronErrors[]).some(e => e.message.includes('[GIR HMRC 15]'))).toBe(true);
    });

    it('should_return_the_submitted_xml_for_submission', async () => {
        const xml = ukXml();
        const report = await GirOecdUkPipeline.runForSubmission(xml);
        expect(report['submission-xml']).toBe(xml);
        expect(report['national-rules']).toEqual([]);
    });

    it('should_compare_integers_with_outward_integer_bounds', async () => {
        const body = `<PostFilingAdjust><DeferTaxAsset><Total>9</Total><AmountAttributed><Amount>10</Amount></AmountAttributed></DeferTaxAsset></PostFilingAdjust>`;
        expect(oecdFirings(await GirOecdUkPipeline.runChecks(ukXml({body})), 'rule-70064')).toHaveLength(0);
    });

    it('should_apply_the_one_percent_tolerance_to_rule_70105', async () => {
        const body = `<UTPRAttribution><Attribution>
            <UTPRTopUpTaxCarryForward>0</UTPRTopUpTaxCarryForward><UTPRTopUpTaxAttributed>1000</UTPRTopUpTaxAttributed>
            <AddCashTaxExpense>0</AddCashTaxExpense><UTPRTopUpTaxCarriedForward>1010</UTPRTopUpTaxCarriedForward>
        </Attribution></UTPRAttribution>`;
        expect(oecdFirings(await GirOecdUkPipeline.runChecks(ukXml({body})), 'rule-70105')).toHaveLength(0);
    });

    it('should_tell_zero_from_minus_zero_in_amount_pairs', async () => {
        const body = ceComputation('<CEComputation><NetGlobeIncome><Adjustments><Amount>0</Amount><Amount>-0</Amount></Adjustments></NetGlobeIncome></CEComputation>');
        expect(oecdFirings(await GirOecdUkPipeline.runChecks(ukXml({body})), 'rule-70114')).toHaveLength(0);
    });

    it('should_compare_a_local_lodgement_RecJurCode_with_ReceivingCountry', async () => {
        const report = await GirOecdUkPipeline.runChecks(ukXml({transmittingCountry: 'FR', role: 'GIR403'}));
        expect(oecdFirings(report, 'rule-60019')).toHaveLength(0);
    });

    it('should_still_report_OECD_rules_HMRC_deactivated', async () => {
        const body = ceComputation('<OverallComputation><NetGlobeIncome><Total>-5</Total></NetGlobeIncome></OverallComputation>');
        expect(oecdFirings(await GirOecdUkPipeline.runChecks(ukXml({body})), 'rule-70088')).toHaveLength(1);
    });
});
