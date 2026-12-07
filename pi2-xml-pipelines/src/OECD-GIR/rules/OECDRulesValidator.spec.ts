import {describe, expect, it} from 'vitest';

import {OECDRulesValidator, type TOecdRulesParameters} from './OECDRulesValidator';

// Each document carries only the elements the rule under test reads. Other OECD rules may fire on
// such a fragment, so every assertion is restricted to the pattern of the rule under test.
const globe = (messageSpec: string, body: string) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" xmlns:stf="urn:oecd:ties:globestf:v5" version="1.0">
  <MessageSpec>${messageSpec}</MessageSpec>
  <GLOBEBody>${body}</GLOBEBody>
</GLOBE_OECD>`;

const OECD_DEFAULTS: TOecdRulesParameters = {
    integerTolerance: 'rounded-operands',
    rule70105Comparison: 'exact',
    amountPairSign: 'numeric',
    rule60019Reference: 'transmitting-country',
};

const withDefaultsAnd = (overrides: Partial<TOecdRulesParameters>) =>
    OECDRulesValidator.withParameters({...OECD_DEFAULTS, ...overrides});

const firings = (errors: Array<{patternId: string; message: string}>, patternId: string) =>
    errors.filter(e => e.patternId === patternId);

// 70064: DeferTaxAsset/Total = sum(AmountAttributed/Amount), compared with f:integersWithin1pct.
const rule70064 = (total: number, attributed: number) => globe('', `
    <PostFilingAdjust><DeferTaxAsset>
      <Total>${total}</Total>
      <AmountAttributed><Amount>${attributed}</Amount></AmountAttributed>
    </DeferTaxAsset></PostFilingAdjust>`);

const rule70105 = (carriedForward: number) => globe('', `
    <UTPRAttribution><Attribution>
      <UTPRTopUpTaxCarryForward>0</UTPRTopUpTaxCarryForward>
      <UTPRTopUpTaxAttributed>1000</UTPRTopUpTaxAttributed>
      <AddCashTaxExpense>0</AddCashTaxExpense>
      <UTPRTopUpTaxCarriedForward>${carriedForward}</UTPRTopUpTaxCarriedForward>
    </Attribution></UTPRAttribution>`);

const amounts = (pair: [string, string]) => pair.map(a => `<Amount>${a}</Amount>`).join('');
const ceComputation = (inner: string) => `
    <JurisdictionSection><GLoBETax><ETR><ETRStatus><ETRComputation>
      <CEComputation>${inner}</CEComputation>
    </ETRComputation></ETRStatus></ETR></GLoBETax></JurisdictionSection>`;
const rule70114 = (pair: [string, string]) => globe('', ceComputation(`<NetGlobeIncome><Adjustments>${amounts(pair)}</Adjustments></NetGlobeIncome>`));
const rule70118 = (pair: [string, string]) => globe('', ceComputation(`<AdjustedCoveredTax><Adjustments>${amounts(pair)}</Adjustments></AdjustedCoveredTax>`));
const rule70122 = (pair: [string, string]) => globe('', ceComputation(`<AdjustedCoveredTax><DeferTaxAdjustAmt><Adjustment>${amounts(pair)}</Adjustment></DeferTaxAdjustAmt></AdjustedCoveredTax>`));

const rule60019 = (recJurCode: string) => globe(
    '<TransmittingCountry>FR</TransmittingCountry><ReceivingCountry>GB</ReceivingCountry>', `
    <FilingInfo><FilingCE><Role>GIR403</Role></FilingCE></FilingInfo>
    <GeneralSection><RecJurCode>${recJurCode}</RecJurCode></GeneralSection>`);

// 60001 / 60011: identifiers start with TransmittingCountry, the ReportingPeriod year, (MessageRefID only) ReceivingCountry.
const identifiers = (opts: {messageRefId?: string; docRefId?: string; reportingPeriod?: string}) => globe(`
    <TransmittingCountry>NZ</TransmittingCountry><ReceivingCountry>LU</ReceivingCountry>
    <MessageRefId>${opts.messageRefId ?? 'NZ2026LU123456789'}</MessageRefId>
    <ReportingPeriod>${opts.reportingPeriod ?? '2026-12-31'}</ReportingPeriod>`, `
    <FilingInfo>
      <DocSpec><stf:DocTypeIndic>OECD1</stf:DocTypeIndic><stf:DocRefId>${opts.docRefId ?? 'NZ2026286abc123xyz'}</stf:DocRefId></DocSpec>
    </FilingInfo>`);

describe('OECDRulesValidator.run — identifier structure (60001 / 60011)', () => {
    it('should_accept_identifiers_built_from_the_MessageSpec', () => {
        const errors = OECDRulesValidator.run(identifiers({}));
        expect(firings(errors, 'rule-60001')).toHaveLength(0);
        expect(firings(errors, 'rule-60011')).toHaveLength(0);
    });

    it('should_reject_identifiers_using_the_year_a_non_calendar_reporting_period_begins', () => {
        const errors = OECDRulesValidator.run(identifiers({
            messageRefId: 'NZ2025LU123456789', docRefId: 'NZ2025286abc123xyz', reportingPeriod: '2026-06-30',
        }));
        expect(firings(errors, 'rule-60001')).toHaveLength(1);
        expect(firings(errors, 'rule-60011')).toHaveLength(1);
    });

    it('should_reject_a_MessageRefID_whose_year_differs_from_the_ReportingPeriod_year', () => {
        const errors = firings(OECDRulesValidator.run(identifiers({messageRefId: 'NZ2024LU123456789'})), 'rule-60001');
        expect(errors).toHaveLength(1);
        expect(errors[0].message).toContain('reporting year (2026)');
    });

    it('should_reject_a_MessageRefID_not_starting_with_TransmittingCountry', () => {
        expect(firings(OECDRulesValidator.run(identifiers({messageRefId: 'AU2026LU123456789'})), 'rule-60001')).toHaveLength(1);
    });

    it('should_reject_a_MessageRefID_not_naming_ReceivingCountry', () => {
        expect(firings(OECDRulesValidator.run(identifiers({messageRefId: 'NZ2026FR123456789'})), 'rule-60001')).toHaveLength(1);
    });

    it('should_report_a_malformed_MessageRefID_once', () => {
        expect(firings(OECDRulesValidator.run(identifiers({messageRefId: 'INVALID-REFID'})), 'rule-60001')).toHaveLength(1);
    });

    it('should_reject_a_DocRefID_whose_year_differs_from_the_ReportingPeriod_year', () => {
        expect(firings(OECDRulesValidator.run(identifiers({docRefId: 'NZ2024286abc123xyz'})), 'rule-60011')).toHaveLength(1);
    });

    it('should_reject_a_DocRefID_not_starting_with_TransmittingCountry', () => {
        const errors = firings(OECDRulesValidator.run(identifiers({docRefId: 'AU2026286abc123xyz'})), 'rule-60011');
        expect(errors).toHaveLength(1);
        expect(errors[0].message).toContain('TransmittingCountry (NZ)');
    });

    it('should_report_a_malformed_DocRefID_once', () => {
        expect(firings(OECDRulesValidator.run(identifiers({docRefId: 'abc123xyz'})), 'rule-60011')).toHaveLength(1);
    });
});

describe('OECDRulesValidator.run — schematron defaults', () => {
    it('should_reject_an_integer_outside_one_percent_of_the_rounded_expected_value', () => {
        expect(firings(OECDRulesValidator.run(rule70064(9, 10)), 'rule-70064')).toHaveLength(1);
    });

    it('should_require_exact_equality_for_rule_70105', () => {
        expect(firings(OECDRulesValidator.run(rule70105(1005)), 'rule-70105')).toHaveLength(1);
    });

    it('should_reject_an_amount_pair_containing_zero_and_minus_zero', () => {
        expect(firings(OECDRulesValidator.run(rule70114(['0', '-0'])), 'rule-70114')).toHaveLength(1);
    });

    it('should_compare_rule_60019_RecJurCode_with_TransmittingCountry', () => {
        const errors = firings(OECDRulesValidator.run(rule60019('GB')), 'rule-60019-generalsection');
        expect(errors).toHaveLength(1);
        expect(errors[0].message).toContain('must match TransmittingCountry (FR)');
    });

    it('should_report_the_same_findings_as_explicit_default_parameters', () => {
        const documents = [rule70064(9, 10), rule70105(1005), rule70114(['0', '-0']), rule60019('GB')];
        for (const xml of documents) {
            expect(OECDRulesValidator.withParameters(OECD_DEFAULTS).run(xml)).toEqual(OECDRulesValidator.run(xml));
        }
    });
});

describe('OECDRulesValidator.withParameters — integerTolerance', () => {
    const outward = withDefaultsAnd({integerTolerance: 'outward-integer-bounds'});

    it.each([
        [9, 10], [10, 10], [11, 10],
        [990, 1000], [1010, 1000],
        [-11, -10], [-9, -10],
        [707, 700],
    ])('should_accept_%i_for_expected_%i_with_outward_integer_bounds', (actual, expected) => {
        expect(firings(outward.run(rule70064(actual, expected)), 'rule-70064')).toHaveLength(0);
    });

    it.each([
        [8, 10], [12, 10],
        [989, 1000], [1011, 1000],
        [-12, -10], [-8, -10],
        [708, 700],
    ])('should_reject_%i_for_expected_%i_with_outward_integer_bounds', (actual, expected) => {
        expect(firings(outward.run(rule70064(actual, expected)), 'rule-70064')).toHaveLength(1);
    });

    it('should_reject_9_for_expected_10_with_rounded_operands', () => {
        const rounded = withDefaultsAnd({integerTolerance: 'rounded-operands'});
        expect(firings(rounded.run(rule70064(9, 10)), 'rule-70064')).toHaveLength(1);
    });
});

describe('OECDRulesValidator.withParameters — rule70105Comparison', () => {
    const tolerant = withDefaultsAnd({rule70105Comparison: 'integer-tolerance'});

    it('should_accept_a_carried_forward_amount_within_one_percent', () => {
        expect(firings(tolerant.run(rule70105(1010)), 'rule-70105')).toHaveLength(0);
    });

    it('should_reject_a_carried_forward_amount_beyond_one_percent', () => {
        const errors = firings(tolerant.run(rule70105(1011)), 'rule-70105');
        expect(errors).toHaveLength(1);
        expect(errors[0].message).toContain('within 1% margin');
    });

    it('should_apply_the_integerTolerance_parameter_to_rule_70105', () => {
        const outward = withDefaultsAnd({rule70105Comparison: 'integer-tolerance', integerTolerance: 'outward-integer-bounds'});
        const tenExpected = globe('', `<UTPRAttribution><Attribution>
            <UTPRTopUpTaxCarryForward>0</UTPRTopUpTaxCarryForward><UTPRTopUpTaxAttributed>10</UTPRTopUpTaxAttributed>
            <AddCashTaxExpense>0</AddCashTaxExpense><UTPRTopUpTaxCarriedForward>11</UTPRTopUpTaxCarriedForward>
        </Attribution></UTPRAttribution>`);
        expect(firings(outward.run(tenExpected), 'rule-70105')).toHaveLength(0);
        expect(firings(tolerant.run(tenExpected), 'rule-70105')).toHaveLength(1);
    });

    it('should_keep_exact_equality_when_set_to_exact', () => {
        const exact = withDefaultsAnd({rule70105Comparison: 'exact'});
        expect(firings(exact.run(rule70105(1005)), 'rule-70105')).toHaveLength(1);
        expect(firings(exact.run(rule70105(1000)), 'rule-70105')).toHaveLength(0);
    });
});

describe('OECDRulesValidator.withParameters — amountPairSign', () => {
    const lexical = withDefaultsAnd({amountPairSign: 'lexical'});
    const numeric = withDefaultsAnd({amountPairSign: 'numeric'});

    it.each([
        [['0', '-0']], [['-0', '0']], [['0', '-5']], [['5', '-3']], [[' -0 ', '+0']],
    ] as Array<[[string, string]]>)('should_accept_%j_when_signs_are_lexical', (pair) => {
        expect(firings(lexical.run(rule70114(pair)), 'rule-70114')).toHaveLength(0);
    });

    it.each([
        [['0', '5']], [['0', '0']], [['-0', '-5']], [['5', '3']], [['-1', '-2']],
    ] as Array<[[string, string]]>)('should_reject_%j_when_signs_are_lexical', (pair) => {
        expect(firings(lexical.run(rule70114(pair)), 'rule-70114')).toHaveLength(1);
    });

    it.each([
        [['0', '-0']], [['0', '-5']], [['5', '3']],
    ] as Array<[[string, string]]>)('should_reject_%j_when_signs_are_numeric', (pair) => {
        expect(firings(numeric.run(rule70114(pair)), 'rule-70114')).toHaveLength(1);
    });

    it('should_accept_a_strictly_positive_and_strictly_negative_pair_when_signs_are_numeric', () => {
        expect(firings(numeric.run(rule70114(['5', '-3'])), 'rule-70114')).toHaveLength(0);
    });

    it('should_apply_the_sign_mode_to_rules_70118_and_70122', () => {
        expect(firings(lexical.run(rule70118(['0', '-0'])), 'rule-70118')).toHaveLength(0);
        expect(firings(lexical.run(rule70122(['0', '-0'])), 'rule-70122')).toHaveLength(0);
        expect(firings(numeric.run(rule70118(['0', '-0'])), 'rule-70118')).toHaveLength(1);
        expect(firings(numeric.run(rule70122(['0', '-0'])), 'rule-70122')).toHaveLength(1);
    });
});

describe('OECDRulesValidator.withParameters — rule60019Reference', () => {
    const receiving = withDefaultsAnd({rule60019Reference: 'receiving-country'});
    const transmitting = withDefaultsAnd({rule60019Reference: 'transmitting-country'});

    it('should_accept_a_RecJurCode_equal_to_ReceivingCountry', () => {
        expect(firings(receiving.run(rule60019('GB')), 'rule-60019-generalsection')).toHaveLength(0);
    });

    it('should_reject_a_RecJurCode_other_than_ReceivingCountry_and_name_it', () => {
        const errors = firings(receiving.run(rule60019('FR')), 'rule-60019-generalsection');
        expect(errors).toHaveLength(1);
        expect(errors[0].message).toContain('must match ReceivingCountry (GB)');
    });

    it('should_accept_a_RecJurCode_equal_to_TransmittingCountry', () => {
        expect(firings(transmitting.run(rule60019('FR')), 'rule-60019-generalsection')).toHaveLength(0);
    });

    it('should_reject_a_RecJurCode_other_than_TransmittingCountry', () => {
        expect(firings(transmitting.run(rule60019('GB')), 'rule-60019-generalsection')).toHaveLength(1);
    });
});

describe('OECDRulesValidator.withParameters — unknown parameters', () => {
    it('should_reject_an_unknown_parameter_value_when_built', () => {
        const bogus = {...OECD_DEFAULTS, integerTolerance: 'bankers-rounding'} as unknown as TOecdRulesParameters;
        expect(() => OECDRulesValidator.withParameters(bogus)).toThrow(RangeError);
        expect(() => OECDRulesValidator.withParameters(bogus)).toThrow(/integerTolerance.*rounded-operands, outward-integer-bounds/);
    });

    it('should_reject_an_unknown_parameter_name_when_built', () => {
        const bogus = {...OECD_DEFAULTS, rule99999Mode: 'strict'} as unknown as TOecdRulesParameters;
        expect(() => OECDRulesValidator.withParameters(bogus)).toThrow(/Unknown OECD GIR rules parameter "rule99999Mode"/);
    });
});
