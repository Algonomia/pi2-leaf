import type {SubPerimeterType, TransitionRulesArt9JurisdictionSumKey, TypeofSubGroup} from "../scope/scope.interface.ts";
import type {Money} from "../utils/money.ts";

export interface SubPerimeterTUT extends
    Partial<Record<TransitionRulesArt9JurisdictionSumKey, Money>> {
    sub_perimeter_tut_id: string;
    sub_perimeter_tut_type: SubPerimeterType;
    sub_perimeter_jur: string;
    perimeter_pe: string;
    typeof_sub_group: TypeofSubGroup;
    etr_typeof_sub_group: EtrTypeofSubGroup;
    sub_perimeter_shr_id: string;
    jur_with_taxing_rights: string[];
    rec_jur_code: string[];
    transition_rules_art9_transition_year?: number;
    transition_rules_art9_deferred_tax_assets_total?: Money;
}

// GIR-MCAA signatories (Status as of 29 May 2026)
export const RecJurCodeWhitelist: ReadonlySet<string> = new Set<string>([
    // EU jurisdictions
    'AT', 'BE', 'HR', 'CY', 'CZ', 'DK', 'FI', 'FR', 'DE', 'GR', 'HU', 'IE',
    'IT', 'LU', 'NL', 'PT', 'RO', 'SK', 'SI', 'ES', 'SE',
    // Non-EU jurisdictions
    'AU', 'BB', 'CA', 'GI', 'HK', 'IM', 'JP', 'KR', 'LI', 'NZ', 'NO', 'SG',
    'ZA', 'CH', 'GB',
]);

export enum EtrTypeofSubGroup {
    'GIR1601 - Constituent Entities' =                                          'GIR1601 - Constituent Entities',
    'GIR1602 - Minority-Owned Subgroup' =                                       'GIR1602 - Minority-Owned Subgroup',
    'GIR1603 - Standalone MOCEs' =                                              'GIR1603 - Standalone MOCEs',
    'GIR1604 - Investment Entities' =                                           'GIR1604 - Investment Entities',
    'GIR1605 - JV Group' =                                                      'GIR1605 - JV Group',
    'GIR1606 - Stateless Constituent Entity' =                                  'GIR1606 - Stateless Constituent Entity',
    'GIR1607 - Transitional CbCR Safe Harbour - Constituent Entities' =         'GIR1607 - Transitional CbCR Safe Harbour - Constituent Entities',
    'GIR1608 - Transitional CbCR Safe Harbour - JV Group' =                     'GIR1608 - Transitional CbCR Safe Harbour - JV Group',
    'GIR1609 - Transitional UTPR Safe Harbour' =                                'GIR1609 - Transitional UTPR Safe Harbour',
}

export interface InputTopUpTaxComputationSource {
    pi2_top_up_tax_computation_entries: TopUpTaxComputationEntry[];
    pi2_excess_negative_tax_expense_entries?: ExcessNegativeTaxExpenseEntry[];
}

export interface ExcessNegativeTaxExpenseEntry {
    sub_perimeter_tut_id: string;
    prior_year_balance?: Money; // default 0
    utilized_in_RFY_override_input?: Money;
    election_4_1_5?: boolean; // default true
}

export const GloBEAdjustmentItemCodes = [
    'GIR2001', 'GIR2002', 'GIR2003', 'GIR2004', 'GIR2005', 'GIR2006', 'GIR2007',
    'GIR2008', 'GIR2009', 'GIR2010', 'GIR2011', 'GIR2012', 'GIR2013', 'GIR2014',
    'GIR2015', 'GIR2016', 'GIR2017', 'GIR2018', 'GIR2019', 'GIR2020', 'GIR2021',
    'GIR2022', 'GIR2023', 'GIR2024', 'GIR2025', 'GIR2026',
] as const;

export type GloBEAdjustmentItemKey = `adjustment_item_${typeof GloBEAdjustmentItemCodes[number]}`;

export const CurrentAdjustedTaxCodes = [
    'GIR2401', 'GIR2402', 'GIR2403', 'GIR2404', 'GIR2405', 'GIR2406',
    'GIR2407', 'GIR2408', 'GIR2409', 'GIR2410', 'GIR2411', 'GIR2412',
    'GIR2413', 'GIR2414', 'GIR2415', 'GIR2416', 'GIR2417',
] as const;

export type CurrentAdjustedTaxKey = `current_tax_adjustment_${typeof CurrentAdjustedTaxCodes[number]}`;

export const DeferredAdjustedTaxCodes = [
    'GIR2501', 'GIR2502', 'GIR2503', 'GIR2504', 'GIR2505', 'GIR2506',
    'GIR2507', 'GIR2508', 'GIR2509', 'GIR2510', 'GIR2511', 'GIR2512',
    'GIR2513', 'GIR2514', 'GIR2515', 'GIR2516',
] as const;

export type DeferredAdjustedTaxKey = `deferred_adjusted_tax_${typeof DeferredAdjustedTaxCodes[number]}`;

export const FinalAdjustedTaxCodes = [
    'GIR2701', 'GIR2702', 'GIR2703', 'GIR2704', 'GIR2705', 'GIR2706', 'GIR2707',
    'GIR2708', 'GIR2709', 'GIR2710', 'GIR2711', 'GIR2712', 'GIR2713', 'GIR2714',
    'GIR2715', 'GIR2716', 'GIR2717', 'GIR2718', 'GIR2719', 'GIR2720',
] as const;

export type FinalAdjustedTaxKey = `final_adjusted_tax_${typeof FinalAdjustedTaxCodes[number]}`;

// Maps each FinalAdjustedTax (GIR27xx) to its corresponding CurrentAdjustedTax (GIR24xx).
// `null` means no direct mapping (formula or zero placeholder).
export const FinalToCurrentAdjustedTaxMapping: Record<typeof FinalAdjustedTaxCodes[number], typeof CurrentAdjustedTaxCodes[number] | null> = {
    GIR2701: 'GIR2401',
    GIR2702: null, // GloBE Loss Deferred Tax Asset (formula — currently zero)
    GIR2703: 'GIR2402',
    GIR2704: 'GIR2403',
    GIR2705: 'GIR2404',
    GIR2706: 'GIR2405',
    GIR2707: 'GIR2406',
    GIR2708: 'GIR2407',
    GIR2709: 'GIR2408',
    GIR2710: 'GIR2409',
    GIR2711: 'GIR2410',
    GIR2712: 'GIR2411',
    GIR2713: 'GIR2412',
    GIR2714: 'GIR2413',
    GIR2715: 'GIR2414',
    GIR2716: 'GIR2415',
    GIR2717: 'GIR2416',
    GIR2718: 'GIR2417',
    GIR2719: null, // = sum of excess_negative_tax_expense_generated_in_RFY
    GIR2720: null, // = sum of excess_negative_tax_expense_utilized_in_RFY
};

export interface TopUpTaxComputationEntry extends
    Partial<Record<GloBEAdjustmentItemKey, Money>>,
    Partial<Record<CurrentAdjustedTaxKey, Money>>,
    Partial<Record<DeferredAdjustedTaxKey, Money>> {
    entity_id: string,
    payroll_costs?: Money, // TODO: Separate to another table
    tangible_assets?: Money, // TODO: Separate to another table
    additional_TUT?: Money,
    domestic_TUT_override?: Money, // Manual override of the Domestic Top-up Tax
    FANIL?: Money,
    main_entity_PE_and_FTE_addition?: Money,
    main_entity_PE_and_FTE_reduction?: Money,
    cross_border_adjustments_addition?: Money,
    cross_border_adjustments_reduction?: Money,
    UPE_adjustments_addition?: Money,
    UPE_adjustments_reduction?: Money,
    income_tax?: Money,
    cross_allocation_addition?: Money,
    cross_allocation_reduction?: Money,
    deferred_tax_expense?: Money,
    recast_higher?: Money,
    recast_lower?: Money,
    diff_carry_value?: Money,
    globe_value?: Money,
    revenues?: Money;
    total_revenues_year_n?: Money,
    globe_revenue_year_n?: Money,
    net_globe_income_year_n?: Money,
    FANIL_year_n?: Money,
    total_revenues_year_n_minus_1?: Money,
    globe_revenue_year_n_minus_1?: Money,
    net_globe_income_year_n_minus_1?: Money,
    FANIL_year_n_minus_1?: Money,
    total_revenues_year_n_minus_2?: Money,
    globe_revenue_year_n_minus_2?: Money,
    net_globe_income_year_n_minus_2?: Money,
    FANIL_year_n_minus_2?: Money,
    // Art3.2.1.c — Equity Investment Inclusion Election: qualified ownership interest movements.
    qual_owner_intent_balance?: Money,
    qual_owner_intent_additions?: Money,
    qual_owner_intent_reductions?: Money,
}

export interface TopUpTaxAggregate extends
    Record<GloBEAdjustmentItemKey, Money>,
    Record<FinalAdjustedTaxKey, Money>,
    Record<DeferredAdjustedTaxKey, Money> {
    FANIL: Money,
    adjusted_FANIL: Money,
    globe_income_or_loss: Money,
    net_globe_income: Money,
    net_globe_loss: Money,
    tangible_assets: Money,
    payroll_costs: Money,
    income_tax_expense: Money,
    adjusted_covered_tax_before_excess_negative_tax_expense: Money,
    prior_year_balance: Money,
    utilized_in_RFY_override_input: Money,
    election_4_1_5: boolean,
    utilized_in_RFY_auto: Money,
    utilized_in_RFY: Money,
    generated_in_RFY: Money,
    remaining: Money,
    adjusted_covered_tax: Money,
    deferred_tax_amount: Money,
    diff_carry_value: Money,
    globe_value: Money,
    before_recast_adjustment: Money,
    total_adjustment: Money,
    pre_recast: Money,
    recast_higher: Money,
    recast_lower: Money,
    deferred_tax_adjustment_total: Money,
    substance_based_income_exclusion: Money,
    additional_TUT: Money,
    domestic_TUT: Money,
    etr: Money,
    tut_etr_positive_before_DMTT?: Money,
    tut_etr_negative_before_DMTT?: Money,
    tut_etr_before_DMTT?: Money,
    // Top-up after crediting the Domestic Top-up Tax: per-entity Σ max(0, pre-DMTT top-up − Domestic Top-up Tax).
    tut?: Money,
    excess_profit: Money,
    // Art3.2.1.c — qualified ownership interest outstanding balance; 0 when the election is inactive.
    outstanding_balance: Money,
}

export interface TopUpTaxAggregateOutput extends TopUpTaxAggregate {
    sub_perimeter_jurisdiction_id: string;
    sub_perimeter_tut_id: string;
    sub_perimeter_shr_id: string;
    tax_jurisdiction: string;
    etr_typeof_sub_group: EtrTypeofSubGroup;
}

export interface TopUpTaxComputationEntryOutput extends TopUpTaxComputationEntry {
    FANIL_adjustments_main_entity_PE_and_FTE: Money
    FANIL_adjustments_cross_border_adjustments: Money
    FANIL_adjustments_UPE_adjustments: Money
    adjusted_FANIL: Money
    income_tax_adjustment_cross_allocation: Money
    adjusted_income_tax: Money
    adjusted_covered_tax: Money
    deferred_tax_adjustment_total: Money
    globe_income_or_loss: Money
    globe_income: Money
    globe_loss: Money
    top_up_tax_generated: Money
    top_up_tax_generated_positive: Money
    top_up_tax_generated_negative: Money
    etr: Money;
    top_up_tax_generated_no_safe_harbour: Money
    top_up_tax_generated_no_safe_harbour_positive: Money
    top_up_tax_generated_no_safe_harbour_negative: Money
    etr_no_safe_harbour: Money;
}
