import {describe, expect, it} from 'vitest';

import {UkRulesValidator} from './UkRulesValidator';

// A UK GIR is a plain OECD GLOBE_OECD document (urn:oecd:ties:globe:v2) filed with HMRC. The
// default document below satisfies every HMRC rule, and each test changes the one value a rule reads.
const MESSAGE_REF_ID = 'GB2025GB-XXPLR0123456789-A123BCDEF45678';

const docSpec = (docTypeIndic: string, docRefId: string) =>
    `<DocSpec><stf:DocTypeIndic>${docTypeIndic}</stf:DocTypeIndic><stf:DocRefId>${docRefId}</stf:DocRefId></DocSpec>`;

const summary = (opts: {docTypeIndic?: string; docRefId?: string; jurisdiction?: string | null; subgroupTins?: string[]; safeHarbour?: string} = {}) => {
    const jurisdiction = opts.jurisdiction === undefined ? 'GB' : opts.jurisdiction;
    const subgroups = (opts.subgroupTins ?? ['SG001'])
        .map(tin => `<Subgroup><TIN issuedBy="GB">${tin}</TIN><TypeofSubGroup>GIR1101</TypeofSubGroup></Subgroup>`)
        .join('');
    return `<Summary>
      <RecJurCode>GB</RecJurCode>
      ${docSpec(opts.docTypeIndic ?? 'OECD1', opts.docRefId ?? `${MESSAGE_REF_ID}-SU1`)}
      <Jurisdiction>${jurisdiction === null ? '' : `<JurisdictionName>${jurisdiction}</JurisdictionName>`}${subgroups}</Jurisdiction>
      <SafeHarbour>${opts.safeHarbour ?? 'GIR1204'}</SafeHarbour>
    </Summary>`;
};

const ukXml = (opts: {
    sendingEntityIN?: string | null;
    messageRefId?: string;
    messageTypeIndic?: string;
    reportingPeriod?: string;
    periodEnd?: string;
    filingDocTypeIndic?: string;
    filingDocRefId?: string;
    generalDocTypeIndic?: string;
    generalDocRefId?: string;
    jurisdictionDocTypeIndic?: string;
    role?: string;
    recJurCode?: string;
    filingCEName?: string;
    summaries?: string;
    extraBody?: string;
} = {}) => {
    const sendingEntityIN = opts.sendingEntityIN === undefined ? 'XXPLR0123456789' : opts.sendingEntityIN;
    return `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" xmlns:stf="urn:oecd:ties:globestf:v5" version="1.0">
  <MessageSpec>
    ${sendingEntityIN === null ? '' : `<SendingEntityIN>${sendingEntityIN}</SendingEntityIN>`}
    <TransmittingCountry>GB</TransmittingCountry>
    <ReceivingCountry>GB</ReceivingCountry>
    <MessageType>GIR</MessageType>
    <MessageRefId>${opts.messageRefId ?? MESSAGE_REF_ID}</MessageRefId>
    <MessageTypeIndic>${opts.messageTypeIndic ?? 'GIR101'}</MessageTypeIndic>
    <ReportingPeriod>${opts.reportingPeriod ?? '2025-12-31'}</ReportingPeriod>
    <Timestamp>2026-01-15T10:00:00Z</Timestamp>
  </MessageSpec>
  <GLOBEBody>
    <FilingInfo>
      ${docSpec(opts.filingDocTypeIndic ?? 'OECD1', opts.filingDocRefId ?? `${MESSAGE_REF_ID}-FI1`)}
      <FilingCE>
        <ResCountryCode>GB</ResCountryCode>
        <Name>${opts.filingCEName ?? 'ACME Holdings plc'}</Name>
        <TIN issuedBy="GB">1234567890</TIN>
        <Role>${opts.role ?? 'GIR401'}</Role>
      </FilingCE>
      <Period><Start>2025-01-01</Start><End>${opts.periodEnd ?? '2025-12-31'}</End></Period>
    </FilingInfo>
    <GeneralSection>
      <RecJurCode>${opts.recJurCode ?? 'GB'}</RecJurCode>
      ${docSpec(opts.generalDocTypeIndic ?? 'OECD1', opts.generalDocRefId ?? `${MESSAGE_REF_ID}-GS1`)}
    </GeneralSection>
    ${opts.summaries ?? summary()}
    <JurisdictionSection>
      <RecJurCode>GB</RecJurCode>
      ${docSpec(opts.jurisdictionDocTypeIndic ?? 'OECD1', `${MESSAGE_REF_ID}-JS1`)}
      <Jurisdiction>GB</Jurisdiction>
      <GLoBETax><ETR>
        <SubGroup><TIN issuedBy="GB">SG001</TIN><TypeofSubGroup>GIR1101</TypeofSubGroup></SubGroup>
        <ETRStatus><ETRException><TransitionalCbCRSafeHarbour>
          <Profit>100</Profit><IncomeTax>20</IncomeTax>
        </TransitionalCbCRSafeHarbour></ETRException></ETRStatus>
      </ETR></GLoBETax>
    </JurisdictionSection>
    ${opts.extraBody ?? ''}
  </GLOBEBody>
</GLOBE_OECD>`;
};

const firings = (xml: string, ruleId: string) =>
    UkRulesValidator.run(xml).filter(e => e.message.includes(`[${ruleId}]`));

describe('UkRulesValidator', () => {
    it('should_accept_a_well_formed_UK_GIR', () => {
        expect(UkRulesValidator.run(ukXml())).toEqual([]);
    });

    describe('50009 — no test data', () => {
        it('should_accept_production_DocTypeIndic', () => {
            expect(firings(ukXml({generalDocTypeIndic: 'OECD1'}), '50009')).toHaveLength(0);
        });

        it('should_reject_a_test_data_DocTypeIndic', () => {
            expect(firings(ukXml({generalDocTypeIndic: 'OECD11'}), '50009')).toHaveLength(1);
        });
    });

    describe('60019 — local lodgement is GB only', () => {
        it('should_accept_RecJurCode_GB_for_a_local_lodgement', () => {
            expect(firings(ukXml({role: 'GIR403', recJurCode: 'GB'}), '60019')).toHaveLength(0);
        });

        it('should_reject_another_RecJurCode_for_a_local_lodgement', () => {
            expect(firings(ukXml({role: 'GIR405', recJurCode: 'FR'}), '60019')).toHaveLength(1);
        });

        it('should_ignore_RecJurCode_when_the_filing_is_exchanged', () => {
            expect(firings(ukXml({role: 'GIR401', recJurCode: 'FR'}), '60019')).toHaveLength(0);
        });
    });

    describe('70036 — one Summary per subgroup', () => {
        it('should_accept_one_Summary_per_distinct_subgroup', () => {
            const summaries = summary({docRefId: `${MESSAGE_REF_ID}-SU1`, subgroupTins: ['SG001']})
                + summary({docRefId: `${MESSAGE_REF_ID}-SU2`, subgroupTins: ['SG002']});
            expect(firings(ukXml({summaries}), '70036')).toHaveLength(0);
        });

        it('should_reject_a_Summary_without_Subgroup', () => {
            expect(firings(ukXml({summaries: summary({subgroupTins: []})}), '70036')).toHaveLength(1);
        });

        it('should_reject_two_Summaries_reporting_the_same_subgroup', () => {
            const summaries = summary({docRefId: `${MESSAGE_REF_ID}-SU1`, subgroupTins: ['SG001']})
                + summary({docRefId: `${MESSAGE_REF_ID}-SU2`, subgroupTins: ['SG001']});
            expect(firings(ukXml({summaries}), '70036')).toHaveLength(2);
        });

        it('should_leave_a_Summary_with_several_Subgroups_to_the_OECD_rule', () => {
            const summaries = summary({docRefId: `${MESSAGE_REF_ID}-SU1`, subgroupTins: ['SG001', 'SG002']})
                + summary({docRefId: `${MESSAGE_REF_ID}-SU2`, subgroupTins: []});
            expect(firings(ukXml({summaries}), '70036')).toHaveLength(0);
        });

        it('should_ignore_a_stateless_Summary', () => {
            expect(firings(ukXml({summaries: summary({jurisdiction: null, subgroupTins: []})}), '70036')).toHaveLength(0);
        });
    });

    describe('70048 — IncomeTax only with SafeHarbour GIR1204', () => {
        it('should_accept_IncomeTax_matched_by_a_GIR1204_Summary', () => {
            expect(firings(ukXml({summaries: summary({safeHarbour: 'GIR1204'})}), '70048')).toHaveLength(0);
        });

        it('should_reject_IncomeTax_when_the_matching_Summary_claims_another_safe_harbour', () => {
            expect(firings(ukXml({summaries: summary({safeHarbour: 'GIR1203'})}), '70048')).toHaveLength(1);
        });
    });

    describe('GIR HMRC 1 — no prohibited characters in identifiers', () => {
        it('should_accept_identifiers_without_prohibited_characters', () => {
            expect(firings(ukXml(), 'GIR HMRC 1')).toHaveLength(0);
        });

        it('should_reject_a_DocRefId_carrying_an_escaped_ampersand', () => {
            expect(firings(ukXml({generalDocRefId: `${MESSAGE_REF_ID}-A&amp;B`}), 'GIR HMRC 1')).toHaveLength(1);
        });

        it('should_reject_a_MessageRefId_carrying_an_apostrophe', () => {
            expect(firings(ukXml({messageRefId: `${MESSAGE_REF_ID}'`}), 'GIR HMRC 1')).toHaveLength(1);
        });
    });

    describe('GIR HMRC 2 — no element empty after whitespace collapse', () => {
        it('should_accept_values_with_inner_whitespace', () => {
            expect(firings(ukXml({filingCEName: 'ACME  Holdings plc'}), 'GIR HMRC 2')).toHaveLength(0);
        });

        it('should_reject_a_value_made_of_whitespace_only', () => {
            expect(firings(ukXml({filingCEName: '   '}), 'GIR HMRC 2')).toHaveLength(1);
        });
    });

    describe('GIR HMRC 5 — MessageRefId format', () => {
        it('should_accept_the_HMRC_example', () => {
            expect(firings(ukXml(), 'GIR HMRC 5')).toHaveLength(0);
        });

        it('should_reject_a_MessageRefId_with_another_structure', () => {
            expect(firings(ukXml({messageRefId: 'GB2025GB1234567890'}), 'GIR HMRC 5')).toHaveLength(1);
        });

        it('should_reject_a_year_other_than_the_ReportingPeriod_year', () => {
            const errors = firings(ukXml({messageRefId: 'GB2024GB-XXPLR0123456789-A123'}), 'GIR HMRC 5');
            expect(errors).toHaveLength(1);
            expect(errors[0].message).toContain('ReportingPeriod year');
        });

        it('should_reject_a_PLR_reference_other_than_SendingEntityIN', () => {
            const errors = firings(ukXml({messageRefId: 'GB2025GB-XXPLR9999999999-A123'}), 'GIR HMRC 5');
            expect(errors).toHaveLength(1);
            expect(errors[0].message).toContain('SendingEntityIN');
        });
    });

    describe('GIR HMRC 7 — ReportingPeriod from 2024', () => {
        it('should_accept_a_2024_ReportingPeriod', () => {
            expect(firings(ukXml({reportingPeriod: '2024-01-01', periodEnd: '2024-01-01'}), 'GIR HMRC 7')).toHaveLength(0);
        });

        it('should_reject_a_ReportingPeriod_before_2024', () => {
            expect(firings(ukXml({reportingPeriod: '2023-12-31'}), 'GIR HMRC 7')).toHaveLength(1);
        });
    });

    describe('GIR HMRC 8 — a single GLOBEBody', () => {
        it('should_accept_one_GLOBEBody', () => {
            expect(firings(ukXml(), 'GIR HMRC 8')).toHaveLength(0);
        });

        it('should_reject_a_second_GLOBEBody', () => {
            const xml = ukXml().replace('</GLOBEBody>', '</GLOBEBody><GLOBEBody/>');
            expect(firings(xml, 'GIR HMRC 8')).toHaveLength(1);
        });
    });

    describe('GIR HMRC 9 — DocRefId format', () => {
        it('should_accept_a_DocRefId_built_on_the_MessageRefId', () => {
            expect(firings(ukXml({generalDocRefId: `${MESSAGE_REF_ID}-${'X'.repeat(63)}`}), 'GIR HMRC 9')).toHaveLength(0);
        });

        it('should_reject_a_DocRefId_not_built_on_the_MessageRefId', () => {
            expect(firings(ukXml({generalDocRefId: 'GB2025GB-OTHER-GS1'}), 'GIR HMRC 9')).toHaveLength(1);
        });

        it('should_reject_a_submitter_element_longer_than_63_characters', () => {
            expect(firings(ukXml({generalDocRefId: `${MESSAGE_REF_ID}-${'X'.repeat(64)}`}), 'GIR HMRC 9')).toHaveLength(1);
        });

        it('should_not_check_the_DocRefId_of_an_OECD0_resend', () => {
            expect(firings(ukXml({filingDocTypeIndic: 'OECD0', filingDocRefId: 'PREVIOUS-FI1'}), 'GIR HMRC 9')).toHaveLength(0);
        });
    });

    describe('GIR HMRC 10 — Period End equals ReportingPeriod', () => {
        it('should_accept_an_End_equal_to_the_ReportingPeriod', () => {
            expect(firings(ukXml(), 'GIR HMRC 10')).toHaveLength(0);
        });

        it('should_reject_an_End_before_the_ReportingPeriod', () => {
            expect(firings(ukXml({periodEnd: '2025-06-30'}), 'GIR HMRC 10')).toHaveLength(1);
        });
    });

    describe('GIR HMRC 11 — DocTypeIndic of a GIR101', () => {
        it('should_accept_an_OECD0_FilingInfo_with_OECD1_sections', () => {
            expect(firings(ukXml({filingDocTypeIndic: 'OECD0'}), 'GIR HMRC 11')).toHaveLength(0);
        });

        it('should_reject_an_OECD2_FilingInfo', () => {
            expect(firings(ukXml({filingDocTypeIndic: 'OECD2'}), 'GIR HMRC 11')).toHaveLength(1);
        });

        it('should_reject_an_OECD0_section_outside_FilingInfo', () => {
            expect(firings(ukXml({generalDocTypeIndic: 'OECD0'}), 'GIR HMRC 11')).toHaveLength(1);
        });
    });

    describe('GIR HMRC 12 — no OECD1 in a GIR102', () => {
        const correction = (generalDocTypeIndic: string) => ukXml({
            messageTypeIndic: 'GIR102',
            filingDocTypeIndic: 'OECD2',
            generalDocTypeIndic,
            jurisdictionDocTypeIndic: 'OECD2',
            summaries: summary({docTypeIndic: 'OECD3'}),
        });

        it('should_accept_corrections_and_deletions_only', () => {
            expect(firings(correction('OECD2'), 'GIR HMRC 12')).toHaveLength(0);
        });

        it('should_reject_an_OECD1_record', () => {
            expect(firings(correction('OECD1'), 'GIR HMRC 12')).toHaveLength(1);
        });
    });

    describe('GIR HMRC 15 — no nil report', () => {
        it('should_accept_a_GIR101_message', () => {
            expect(firings(ukXml({messageTypeIndic: 'GIR101'}), 'GIR HMRC 15')).toHaveLength(0);
        });

        it('should_reject_a_GIR103_message', () => {
            expect(firings(ukXml({messageTypeIndic: 'GIR103'}), 'GIR HMRC 15')).toHaveLength(1);
        });
    });

    describe('GIR HMRC 16 — SendingEntityIN present', () => {
        it('should_accept_a_SendingEntityIN', () => {
            expect(firings(ukXml(), 'GIR HMRC 16')).toHaveLength(0);
        });

        it('should_reject_a_missing_SendingEntityIN', () => {
            expect(firings(ukXml({sendingEntityIN: null}), 'GIR HMRC 16')).toHaveLength(1);
        });
    });

    describe('GIR HMRC 22 — no GeneralSection deletion under an OECD0/OECD2 FilingInfo', () => {
        it('should_accept_a_corrected_GeneralSection', () => {
            expect(firings(ukXml({filingDocTypeIndic: 'OECD2', generalDocTypeIndic: 'OECD2'}), 'GIR HMRC 22')).toHaveLength(0);
        });

        it('should_reject_a_deleted_GeneralSection', () => {
            expect(firings(ukXml({filingDocTypeIndic: 'OECD0', generalDocTypeIndic: 'OECD3'}), 'GIR HMRC 22')).toHaveLength(1);
        });
    });

    describe('GIR HMRC 23 — no emojis', () => {
        it('should_accept_accented_letters_and_common_symbols', () => {
            expect(firings(ukXml({filingCEName: 'Société Générale © ™ – €'}), 'GIR HMRC 23')).toHaveLength(0);
        });

        it.each(['ACME 😀', 'ACME 🇬🇧', 'ACME ☀', 'ACME ❤️'])('should_reject_%s', (name) => {
            expect(firings(ukXml({filingCEName: name}), 'GIR HMRC 23')).toHaveLength(1);
        });
    });
});
