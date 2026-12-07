import {describe, expect, it, vi} from 'vitest';
import {evaluateXPath} from '@algonomia/xml-core/testing';
import type {INationalPipeline, TChecksReport} from '../OECD-GIR/reports';
import {GirOecdPipeline} from '../OECD-GIR/GirOecdPipeline';
import {GirOecdLuPipeline} from '../LU-GIR/GirOecdLuPipeline';
import {GirLuOecdPipeline} from '../LU-GIR/GirLuOecdPipeline';
import {OecdToLuTransformer} from '../LU-GIR/transform/OecdToLuTransformer';
import {EGirConsolidationFailure} from './consolidation/GirConsolidation';
import {GirConsolidationPipeline} from './GirConsolidationPipeline';

const named = (...xmls: string[]) => xmls.map((xml, index) => ({name: `gir-${index + 1}.xml`, xml}));

const _textsOf = (xml: string, localName: string) => evaluateXPath(xml, `//*[local-name() = '${localName}']/string()`);

const spec = (docType: string, docRefId: string, corrDocRefId?: string) =>
    `<stf:DocTypeIndic>${docType}</stf:DocTypeIndic><stf:DocRefId>${docRefId}</stf:DocRefId>`
    + (corrDocRefId ? `<stf:CorrDocRefId>${corrDocRefId}</stf:CorrDocRefId>` : '');

const declaration = (cc: string, tin: string, messageRefId: string, indic: string, timestamp: string, filingInfoSpec: string, upeName: string, generalSectionSpec: string) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns:iso="urn:oecd:ties:isoglobetypes:v1" xmlns:stf="urn:oecd:ties:globestf:v5" xmlns="urn:oecd:ties:globe:v2" version="1.0">
   <MessageSpec>
      <SendingEntityIN>${tin}</SendingEntityIN>
      <TransmittingCountry>${cc}</TransmittingCountry>
      <ReceivingCountry>${cc}</ReceivingCountry>
      <MessageType>GIR</MessageType>
      <MessageRefId>${messageRefId}</MessageRefId>
      <MessageTypeIndic>${indic}</MessageTypeIndic>
      <ReportingPeriod>2024-12-31</ReportingPeriod>
      <Timestamp>${timestamp}</Timestamp>
   </MessageSpec>
   <GLOBEBody>
      <FilingInfo>
         <FilingCE>
            <ResCountryCode>${cc}</ResCountryCode>
            <Name>Entity One</Name>
            <TIN issuedBy="${cc}" TypeOfTIN="GIR3001">${tin}</TIN>
            <Role>GIR401</Role>
         </FilingCE>
         <AccountingInfo>
            <CFSofUPE>GIR501</CFSofUPE>
            <FAS>IFRS</FAS>
            <Currency>EUR</Currency>
         </AccountingInfo>
         <Period>
            <Start>2024-01-01</Start>
            <End>2024-12-31</End>
         </Period>
         <NameMNE>Test MNE</NameMNE>
         <DocSpec>${filingInfoSpec}</DocSpec>
      </FilingInfo>
      <GeneralSection>
         <RecJurCode>${cc}</RecJurCode>
         <CorporateStructure>
            <UPE>
               <OtherUPE>
                  <ID>
                     <Name>${upeName}</Name>
                     <ResCountryCode>${cc}</ResCountryCode>
                     <TIN issuedBy="${cc}" TypeOfTIN="GIR3001">${tin}</TIN>
                     <Rules>GIR201</Rules>
                     <GlobeStatus>GIR301</GlobeStatus>
                  </ID>
               </OtherUPE>
            </UPE>
         </CorporateStructure>
         <DocSpec>${generalSectionSpec}</DocSpec>
      </GeneralSection>
   </GLOBEBody>
</GLOBE_OECD>`;

const initialAndCorrection = (cc: string, tin: string) => [
    declaration(cc, tin, `${cc}2024${cc}DECL1MSG`, 'GIR101', '2025-01-15T10:00:00Z',
        spec('OECD1', `${cc}2024DECL1FI`), 'Entity One', spec('OECD1', `${cc}2024DECL1GS`)),
    declaration(cc, tin, `${cc}2024${cc}DECL2MSG`, 'GIR102', '2025-03-15T10:00:00Z',
        spec('OECD0', `${cc}2024DECL1FI`), 'Entity One renamed', spec('OECD2', `${cc}2024DECL2GS`, `${cc}2024DECL1GS`)),
];

const xsdAndOecdRulesFindings = (report: TChecksReport) => [...report.xsd as unknown[], ...report['oecd-rules'] as unknown[]];

describe('GirConsolidationPipeline', () => {
    it('should_read_every_gir_with_toOecd_and_write_the_consolidation_with_fromOecd', async () => {
        const national = {
            toOecd: vi.fn<INationalPipeline['toOecd']>(xml => xml),
            fromOecd: vi.fn<INationalPipeline['fromOecd']>(() => '<national/>'),
        };
        const [initial, correction] = initialAndCorrection('FR', '123456789');

        const report = GirConsolidationPipeline.for(national).run(named(correction!, initial!));

        expect(national.toOecd).toHaveBeenCalledTimes(2);
        expect(national.fromOecd).toHaveBeenCalledWith(report['oecd-xml']);
        expect(report['submission-xml']).toBe('<national/>');
        expect(await _textsOf(report['oecd-xml'], 'DocRefId')).toEqual(['FR2024DECL1FI', 'FR2024DECL2GS']);
    });

    it('should_give_an_oecd_gir_conform_to_the_xsd_and_the_oecd_rules', async () => {
        const report = GirConsolidationPipeline.for(GirOecdPipeline).run(named(...initialAndCorrection('FR', '123456789').reverse()));

        expect(report['submission-xml']).toBe(report['oecd-xml']);
        expect(await _textsOf(report['oecd-xml'], 'DocTypeIndic')).toEqual(['OECD1', 'OECD1']);
        expect(await _textsOf(report['oecd-xml'], 'Name')).toContain('Entity One renamed');
        expect(await _textsOf(report['oecd-xml'], 'MessageTypeIndic')).toEqual(['GIR101']);
        expect(xsdAndOecdRulesFindings(await GirOecdPipeline.runChecks(report['oecd-xml']))).toEqual([]);
    });

    it('should_consolidate_luxembourgish_envelopes_into_a_luxembourgish_envelope_conform_to_the_lu_xsd_and_the_oecd_rules', async () => {
        const envelopes = initialAndCorrection('LU', '12345678910').map(xml => OecdToLuTransformer.run(xml));

        const report = GirConsolidationPipeline.for(GirOecdLuPipeline).run(named(...envelopes));

        const submission = report['submission-xml'];
        expect(await evaluateXPath(submission, 'local-name(/*)')).toEqual(['eForm']);
        expect(await _textsOf(submission, 'DocRefId')).toEqual(['LU2024DECL1FI', 'LU2024DECL2GS']);
        expect(await _textsOf(submission, 'Name')).toContain('Entity One renamed');
        expect(xsdAndOecdRulesFindings(await GirLuOecdPipeline.runChecks(submission))).toEqual([]);
    });

    it('should_name_the_file_when_a_national_gir_does_not_convert_to_oecd', async () => {
        expect(() => GirConsolidationPipeline.for(GirOecdPipeline).run([{name: 'lu.xml', xml: '<eForm/>'}]))
            .toThrow(expect.objectContaining({failure: EGirConsolidationFailure.MissingGlobe, message: expect.stringContaining('lu.xml')}));
    });
});
