import {describe, expect, it} from 'vitest';

import {GirOecdLiPipeline} from './GirOecdLiPipeline';

// A Liechtenstein GIR is a plain OECD GLOBE_OECD document (urn:oecd:ties:globe:v2),
// validated against the standard OECD GLOBEXML_v1.0 XSD plus the LI-specific
// Schematron (STV XML-Zusatzspezifikation GIR, XML-Schema v1.0).
const liXml = (opts: {
    sendingEntityIN?: string;
    transmittingCountry?: string;
    receivingCountry?: string;
    messageRefId?: string;
    messageTypeIndic?: string;
    reportingPeriod?: string;
    docTypeIndic?: string;
    docRefId?: string;
    tinAttrs?: string;
    tinValue?: string;
    summaryName?: string;
} = {}) => {
    const sendingEntityIN = opts.sendingEntityIN ?? '1123456';
    const transmittingCountry = opts.transmittingCountry ?? 'LI';
    const receivingCountry = opts.receivingCountry ?? 'LI';
    const messageRefId = opts.messageRefId ?? 'LI2024.AdfTR4fj874xwP86';
    const messageTypeIndic = opts.messageTypeIndic ?? 'GIR101';
    const reportingPeriod = opts.reportingPeriod ?? '2024-12-31';
    const docTypeIndic = opts.docTypeIndic ?? 'OECD1';
    const docRefId = opts.docRefId ?? 'LI2024.FilingRef001';
    const tinAttrs = opts.tinAttrs ?? 'issuedBy="LI"';
    const tinValue = opts.tinValue ?? '1234567';
    const summaryName = opts.summaryName ?? 'ACME Group';
    return `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" xmlns:stf="urn:oecd:ties:globestf:v5" version="1.0">
  <MessageSpec>
    <SendingEntityIN>${sendingEntityIN}</SendingEntityIN>
    <TransmittingCountry>${transmittingCountry}</TransmittingCountry>
    <ReceivingCountry>${receivingCountry}</ReceivingCountry>
    <MessageType>GIR</MessageType>
    <MessageRefId>${messageRefId}</MessageRefId>
    <MessageTypeIndic>${messageTypeIndic}</MessageTypeIndic>
    <ReportingPeriod>${reportingPeriod}</ReportingPeriod>
    <Timestamp>2026-01-01T00:00:00Z</Timestamp>
  </MessageSpec>
  <GLOBEBody>
    <FilingInfo>
      <DocSpec><stf:DocTypeIndic>${docTypeIndic}</stf:DocTypeIndic><stf:DocRefId>${docRefId}</stf:DocRefId></DocSpec>
      <FilingMNE><FilingCE><TIN ${tinAttrs}>${tinValue}</TIN></FilingCE></FilingMNE>
    </FilingInfo>
    <Summary>
      <DocSpec><stf:DocTypeIndic>${docTypeIndic}</stf:DocTypeIndic><stf:DocRefId>LI2024.SummaryRef001</stf:DocRefId></DocSpec>
      <Name>${summaryName}</Name>
    </Summary>
  </GLOBEBody>
</GLOBE_OECD>`;
};

const liErrors = async (xml: string): Promise<string[]> => {
    const bag: any = await GirOecdLiPipeline.run(xml);
    return (bag['li-rules'] as Array<{ message: string }>).map(e => e.message);
};

// Restrict to LI-specific rule codes so OECD rule firings don't interfere.
const LI_CODE_RE = /\[(LI24\d{2}|LLV001|LLV003|LLV005|LLV28)\]/;
const liOnly = (errors: string[]) => errors.filter(e => LI_CODE_RE.test(e));

describe('GirOecdLiPipeline — LI-specific rules', () => {
    it('accepts a well-formed Liechtenstein GIR (no LI-specific errors)', async () => {
        expect(liOnly(await liErrors(liXml()))).toEqual([]);
    });

    it('LI2401: flags a SendingEntityIN that is not a 1-7 digit PEID', async () => {
        const errors = liOnly(await liErrors(liXml({ sendingEntityIN: '11234567' })));
        expect(errors.some(e => e.includes('[LI2401]'))).toBe(true);
    });

    it('LI2402: flags a TransmittingCountry that is not LI', async () => {
        const errors = liOnly(await liErrors(liXml({ transmittingCountry: 'FR' })));
        expect(errors.some(e => e.includes('[LI2402]'))).toBe(true);
    });

    it('LI2403: flags a ReceivingCountry that is not LI', async () => {
        const errors = liOnly(await liErrors(liXml({ receivingCountry: 'FR' })));
        expect(errors.some(e => e.includes('[LI2403]'))).toBe(true);
    });

    it('LI2404: flags a MessageRefId not matching LI<year>.<guid>', async () => {
        const errors = liOnly(await liErrors(liXml({ messageRefId: 'LI2024 BADREF' })));
        expect(errors.some(e => e.includes('[LI2404]'))).toBe(true);
    });

    it('LI2405: flags a DocRefId not matching LI<year>.<guid>', async () => {
        const errors = liOnly(await liErrors(liXml({ docRefId: 'BADDOCREF' })));
        expect(errors.some(e => e.includes('[LI2405]'))).toBe(true);
    });

    it('LI2406: flags a LI TIN that is not exactly 7 digits', async () => {
        const errors = liOnly(await liErrors(liXml({ tinValue: '12345' })));
        expect(errors.some(e => e.includes('[LI2406]'))).toBe(true);
    });

    it('LI2406: does not flag a non-LI TIN', async () => {
        const errors = liOnly(await liErrors(liXml({ tinAttrs: 'issuedBy="FR"', tinValue: '12345' })));
        expect(errors.some(e => e.includes('[LI2406]'))).toBe(false);
    });

    it('LI2407: flags OECD2/OECD3 data in a GIR101 message', async () => {
        const errors = liOnly(await liErrors(liXml({ messageTypeIndic: 'GIR101', docTypeIndic: 'OECD2' })));
        expect(errors.some(e => e.includes('[LI2407]'))).toBe(true);
    });

    it('LLV001: flags a file mixing production and test data', async () => {
        const xml = liXml().replace('<stf:DocTypeIndic>OECD1</stf:DocTypeIndic><stf:DocRefId>LI2024.SummaryRef001</stf:DocRefId>',
            '<stf:DocTypeIndic>OECD11</stf:DocTypeIndic><stf:DocRefId>LI2024.SummaryRef001</stf:DocRefId>');
        expect(liOnly(await liErrors(xml)).some(e => e.includes('[LLV001]'))).toBe(true);
    });

    it('LLV003: flags a GIR103 (NIL) message', async () => {
        const errors = liOnly(await liErrors(liXml({ messageTypeIndic: 'GIR103' })));
        expect(errors.some(e => e.includes('[LLV003]'))).toBe(true);
    });

    it('LLV005: flags a ReportingPeriod before 2024-01-01', async () => {
        const errors = liOnly(await liErrors(liXml({ reportingPeriod: '2023-12-31' })));
        expect(errors.some(e => e.includes('[LLV005]'))).toBe(true);
    });

    it('LLV28: flags an element filled with only whitespace', async () => {
        const errors = liOnly(await liErrors(liXml({ summaryName: '   ' })));
        expect(errors.some(e => e.includes('[LLV28]'))).toBe(true);
    });
});
