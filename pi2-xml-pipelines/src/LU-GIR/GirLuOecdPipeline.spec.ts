import {describe, expect, it} from 'vitest';

import {GirLuOecdPipeline} from './GirLuOecdPipeline';

// A real LU GIR is a namespace-less MyGuichet envelope (eForm/guFile/Payload)
// wrapping GLOBE_OECD. The pipeline re-casts the GLOBE_OECD subtree into the
// OECD namespaces before the schematron runs, so the shared OECD + LU rules
// apply even though the file is namespace-less and the GIR is nested.
const luXml = (opts: {
    tinAttrs?: string;
    tinValue?: string;
    recJurCodes?: string;
}) => {
    const tinAttrs = opts.tinAttrs ?? 'issuedBy="LU" TypeOfTIN="GIR3001"';
    const tinValue = opts.tinValue ?? '12345678910';
    const recJurCodes = opts.recJurCodes ?? '<RecJurCode>LU</RecJurCode>';
    return `<?xml version="1.0" encoding="UTF-8"?>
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
          ${recJurCodes}
          <DocSpec><DocTypeIndic>OECD1</DocTypeIndic><DocRefId>LU2025GEN0001</DocRefId></DocSpec>
          <CorporateStructure>
            <CE>
              <ID><TIN ${tinAttrs}>${tinValue}</TIN><ResCountryCode>LU</ResCountryCode>
                <Rules>GIR202</Rules><GlobeStatus>GIR301</GlobeStatus></ID>
            </CE>
          </CorporateStructure>
        </GeneralSection>
      </GLOBEBody>
    </GLOBE_OECD>
  </Payload>
</eForm>`;
};

// Every schematron message is gathered so a single document can be asserted against both OECD ([60018]) and LU ([LU2401]/[LU2402]) rules.
const luErrors = async (xml: string): Promise<string[]> => {
    const bag: any = await GirLuOecdPipeline.run(xml);
    return ['oecd-rules', 'coherence', 'lu-rules']
        .flatMap(key => bag[key] as Array<{ message: string }>)
        .map(e => e.message);
};

const luOnly = (errors: string[]) => errors.filter(e => /\[LU240[12]\]/.test(e));

describe('GirLuOecdPipeline — LU-specific rules (LU2401 / LU2402)', () => {
    it('accepts a well-formed Luxembourg GIR (no LU-specific errors)', async () => {
        expect(luOnly(await luErrors(luXml({})))).toEqual([]);
    });

    it('LU2401: flags a LU TIN whose TypeOfTIN is not GIR3001', async () => {
        const errors = luOnly(await luErrors(luXml({ tinAttrs: 'issuedBy="LU" TypeOfTIN="GIR3002"' })));
        expect(errors.some(e => e.includes('[LU2401]'))).toBe(true);
    });

    it('LU2401: flags a LU TIN that is not exactly 11 digits', async () => {
        const errors = luOnly(await luErrors(luXml({ tinValue: '123456789' })));
        expect(errors.some(e => e.includes('[LU2401]'))).toBe(true);
    });

    it('LU2401: flags a LU TIN carrying the unknown attribute', async () => {
        const errors = luOnly(await luErrors(luXml({ tinAttrs: 'issuedBy="LU" TypeOfTIN="GIR3001" unknown="false"' })));
        expect(errors.some(e => e.includes('[LU2401]'))).toBe(true);
    });

    it('LU2401: does not flag a non-LU TIN', async () => {
        const errors = luOnly(await luErrors(luXml({ tinAttrs: 'issuedBy="FR" TypeOfTIN="GIR3001"', tinValue: '500000000' })));
        expect(errors.some(e => e.includes('[LU2401]'))).toBe(false);
    });

    it('LU2402: flags a GeneralSection missing the LU RecJurCode', async () => {
        const errors = luOnly(await luErrors(luXml({ recJurCodes: '<RecJurCode>FR</RecJurCode>' })));
        expect(errors.some(e => e.includes('[LU2402]'))).toBe(true);
    });
});

describe('GirLuOecdPipeline — namespace normalization', () => {
    const badLuGir = luXml({
        tinAttrs: 'issuedBy="LU" TypeOfTIN="GIR3002"',
        tinValue: '123456789',
        recJurCodes: '<RecJurCode>FR</RecJurCode>',
    });

    it('fires OECD rules on a namespace-less, Payload-wrapped LU document', async () => {
        const errors = await luErrors(badLuGir);
        expect(errors.some(e => e.includes('[60018]'))).toBe(true);
    });

    it('fires LU-specific rules on a namespace-less, Payload-wrapped LU document', async () => {
        const errors = await luErrors(badLuGir);
        expect(errors.some(e => e.includes('[LU2401]'))).toBe(true);
        expect(errors.some(e => e.includes('[LU2402]'))).toBe(true);
    });
});
