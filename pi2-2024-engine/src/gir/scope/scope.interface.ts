import type {PluriannualElection} from "../elections/elections.interface.ts";
import type {Money} from "../utils/money.ts";

export interface InputScopeSource {
    pi2_group_entity_characteristics: Entity[],
    pi2_ownership_interests: Ownership[],
    pi2_jurisdiction_elections?: Election[]
}

// Transition Rules — Article 9, entity inputs.
export const TransitionRulesArt9EntityCodes = [
    'deferred_tax_liability_start_ce',
    'deferred_tax_liability_recast_ce',
    'deferred_tax_asset_start_ce',
    'deferred_tax_asset_recast_ce',
    'deferred_tax_asset_excluded_ce',
    'net_dta_dtl_ce',
    'carrying_value_ce',
    'tax_paid_ce',
    'dta_dtl_ce',
] as const;

export type TransitionRulesArt9EntityCode = typeof TransitionRulesArt9EntityCodes[number];
export type TransitionRulesArt9EntityKey = `transition_rules_art9_${TransitionRulesArt9EntityCode}`;

// Transition Rules — Article 9, jurisdiction sums (only when year <= transition_year).
export const TransitionRulesArt9JurisdictionSumCodes = [
    'deferred_tax_liability_start',
    'deferred_tax_liability_recast',
    'deferred_tax_asset_start',
    'deferred_tax_asset_recast',
    'deferred_tax_asset_excluded',
] as const;

export type TransitionRulesArt9JurisdictionSumCode = typeof TransitionRulesArt9JurisdictionSumCodes[number];
export type TransitionRulesArt9JurisdictionSumKey = `transition_rules_art9_${TransitionRulesArt9JurisdictionSumCode}`;

export const TRANSITION_RULES_ART9_DEFAULT_TRANSITION_YEAR = 2024;

// Recapture Mechanism — entity inputs.
export const RecaptureEntityCodes = [
    'dtl_rfy_minus_5_ce',
    'recap_dtl_rfy_minus_5_ce',
    'dtl_rfy_ce',
    'rfy_amount_pre_transition_ce',
    'rfy_amount_out_balance_ce',
    'rfy_amount_unjustified_ce',
    'pfy_amount_pre_transition_ce',
    'pfy_amount_out_balance_ce',
    'pfy_amount_unjustified_ce',
] as const;

export type RecaptureEntityCode = typeof RecaptureEntityCodes[number];
export type RecaptureEntityKey = `recapture_${RecaptureEntityCode}`;

// Recapture Mechanism — jurisdiction sums.
export const RecaptureJurisdictionSumCodes = [
    'dtl_rfy_minus_5',
    'recap_dtl_rfy_minus_5',
    'dtl_rfy',
    'rfy_amount_pre_transition',
    'rfy_amount_out_balance',
    'rfy_amount_unjustified',
    'pfy_amount_pre_transition',
    'pfy_amount_out_balance',
    'pfy_amount_unjustified',
] as const;

export type RecaptureJurisdictionSumCode = typeof RecaptureJurisdictionSumCodes[number];
export type RecaptureJurisdictionSumKey = `recapture_${RecaptureJurisdictionSumCode}`;

// Loss Carry Back — entity inputs (N−1 … N−4).
export const LossCarryBackEntityCodes = [
    'defer_tax_asset_amount_n-1_ce',
    'defer_tax_asset_amount_n-2_ce',
    'defer_tax_asset_amount_n-3_ce',
    'defer_tax_asset_amount_n-4_ce',
    'covered_tax_refund_amount_n-1_ce',
    'covered_tax_refund_amount_n-2_ce',
    'covered_tax_refund_amount_n-3_ce',
    'covered_tax_refund_amount_n-4_ce',
] as const;

export type LossCarryBackEntityCode = typeof LossCarryBackEntityCodes[number];
export type LossCarryBackEntityKey = `loss_carry_back_${LossCarryBackEntityCode}`;

// Loss Carry Back — jurisdiction sums; emitted only when non-zero.
export const LossCarryBackJurisdictionSumPairs = [
    {ce: 'defer_tax_asset_amount_n-1_ce', total: 'defer_tax_asset_amount_total_n-1'},
    {ce: 'defer_tax_asset_amount_n-2_ce', total: 'defer_tax_asset_amount_total_n-2'},
    {ce: 'defer_tax_asset_amount_n-3_ce', total: 'defer_tax_asset_amount_total_n-3'},
    {ce: 'defer_tax_asset_amount_n-4_ce', total: 'defer_tax_asset_amount_total_n-4'},
    {ce: 'covered_tax_refund_amount_n-1_ce', total: 'covered_tax_refund_amount_total_n-1'},
    {ce: 'covered_tax_refund_amount_n-2_ce', total: 'covered_tax_refund_amount_total_n-2'},
    {ce: 'covered_tax_refund_amount_n-3_ce', total: 'covered_tax_refund_amount_total_n-3'},
    {ce: 'covered_tax_refund_amount_n-4_ce', total: 'covered_tax_refund_amount_total_n-4'},
] as const;

export type LossCarryBackJurisdictionSumCode = typeof LossCarryBackJurisdictionSumPairs[number]['total'];
export type LossCarryBackJurisdictionSumKey = `loss_carry_back_${LossCarryBackJurisdictionSumCode}`;

export interface Entity extends
    Partial<Record<TransitionRulesArt9EntityKey, Money>>,
    Partial<Record<RecaptureEntityKey, Money>>,
    Partial<Record<LossCarryBackEntityKey, Money>> {
    entity_id: string,
    tax_jurisdiction: string,
    is_group_entity: boolean,
    group_entity_name?: string,
    group_entity_base_type: GroupEntityBaseType[],
    consolidation_method: ConsolidationMethod,
    is_main_upe?: boolean,
    is_filing_ce?: boolean,
    is_excluded_entity?: boolean,
    is_nmce?: boolean,
    "151_special_activity": SpecialActivity,
    "152ai_criterium"?: boolean,
    "152aii_criterium"?: boolean,
    "152b_criterium"?: boolean,
    state_of_election_of_153?: boolean,
    ownership_interest_total?: number,
    ownership_globe_scope?: boolean,
    is_ns_held_for_sale?: boolean,
    nmce_rfy_total_revenue?: Money,
    nmce_rfy_minus_1_total_revenue?: Money,
    nmce_rfy_minus_2_total_revenue?: Money,
    nmce_rfy_aggregate_simplified?: Money,
    'Art3.2.1'?: boolean,
    'Art1.5.3'?: PluriannualElection,
    'Art3.2.1b'?: PluriannualElection,
    'Art3.2.1c'?: PluriannualElection,
    'Art4.4.7'?: PluriannualElection,
    tin?: string,
}

export interface Ownership {
    owner: string,
    subsidiary_group_entity: string,
    ownership_interest_number_of_shares?: number,
    is_controlling_interest?: boolean,
    ownership_interest_percent?: number
    ownership_interest_total?: number
}

// TODO : Split Tax jusrisdiction char and elections
export interface Election {
    tax_jurisdiction: string,
    exclusion_de_minimis?: boolean,
    '82_safe_harbour_choice'?: boolean,
    fte?: number,
    tangible_assets_UTPR?: Money,
    tangible_assets_TUT?: Money,
    has_last_year_UTPR?: boolean,
    safe_harbour_QDMTT?: boolean,
    has_QIIR_other_jurisdictions?: boolean,         // Has a QIIR applying to other jurisdictions only
    has_QIIR_all_jurisdictions?: boolean,
    has_QUTPR?: boolean,                            // Has a Qualified UTPR
    has_QDMTT?: boolean,                            // Has a Qualified Domestic Minimum Top-up Tax
    auto_QDMTT?: boolean,                           // QDMTT is computed automatically by the engine
    negative_offset_on_SBIE_rates?: number,        // Integer offset applied to the SBIE carve-out rates
    local_currency_iso3?: string,                       // Local currency — ISO 4217 alpha-3 code
    local_currency_election_entry_year?: number,   // First year the Local Currency election applies
    'Art3.2.6'?: boolean,   // Aggregate asset gain election — default false
    'Art4.1.5'?: boolean,   // Negative Tax Expense Carry-forward — default true
    'Art4.6.1'?: boolean,   // Immaterial decrease in Covered Taxes — default false
    'Art5.3.1'?: boolean,   // Election not to apply the SBIE — default false
    'Art3.2.2'?: PluriannualElection,           // Stock-based compensation election
    'Art3.2.5'?: PluriannualElection,           // Realisation principle election
    'Art3.2.8'?: PluriannualElection,           // Intra-group transactions election
    'Art3.2.1.c'?: PluriannualElection,         // Equity Investment Inclusion Election
    'NoDefTaxAllocation'?: PluriannualElection, // Election not to allocate cross-border deferred tax
    transition_rules_art9_transition_year_input?: number, // Article 9 transition window end; default 2024
}

export interface SubPerimeter {
    sub_perimeter_id: string,
    sub_perimeter_type: SubPerimeterType,
    perimeter_pe: string,
    typeof_sub_group: TypeofSubGroup
}

export interface EntityOut extends Omit<Entity, 'Art1.5.3' | 'Art3.2.1b' | 'Art3.2.1c' | 'Art4.4.7'> {
    sub_perimeter_tut_id?: string
    detention_by_upe?: number
    exclusion_reason?: ExclusionReason
    ko_reason?: KOReason[]
    id_globe_status?: IDGlobeStatus[]
    excluded_entity?: SpecialActivity | ExclusionReason152
    ownership_type?: OwnershipType
    'Art1.5.3'?: boolean,
    'Art3.2.1b'?: boolean,
    'Art3.2.1c'?: boolean,
    'Art4.4.7'?: boolean,
}

export interface ElectionOut extends
    Omit<Election, 'Art3.2.2' | 'Art3.2.5' | 'Art3.2.8' | 'Art3.2.1.c' | 'NoDefTaxAllocation'>,
    Partial<Record<RecaptureJurisdictionSumKey, Money>>,
    Partial<Record<LossCarryBackJurisdictionSumKey, Money>> {
    utpr?: Money,
    // Pluriannual elections are returned as the computed applies_for_current_year boolean.
    'Art3.2.2'?: boolean,
    'Art3.2.5'?: boolean,
    'Art3.2.8'?: boolean,
    'Art3.2.1.c'?: boolean,
    'NoDefTaxAllocation'?: boolean,
    rules?: IDTypeRules[],
}

export enum IDTypeRules {
    GIR201 = 'GIR201',
    GIR202 = 'GIR202',
    GIR203 = 'GIR203',
    GIR204 = 'GIR204',
    GIR205 = 'GIR205',
}


export interface OwnershipOut extends Ownership {
    indirect_ownership_percent?: number;
    controlling_interest?: number;
    degree_parentality_min?: number;
    degree_parentality_max?: number;
}

export enum SubPerimeterType {
    'MOMNE'=    'MOMNE',
    'JV'=       'JV',
    'MOCE'=     'MOCE',
    'IVJUR'=    'IVJUR',
    'MAIN'=     'MAIN'
}

export enum TypeofSubGroup {
    'GIR1101 - Constituent Entities'=           'GIR1101 - Constituent Entities',
    'GIR1102 - Minority-Owned Subgroup'=        'GIR1102 - Minority-Owned Subgroup',
    'GIR1103 - Standalone MOCEs'=               'GIR1103 - Standalone MOCEs',
    'GIR1104 - Investment Entities'=            'GIR1104 - Investment Entities',
    'GIR1105 - JV Group'=                       'GIR1105 - JV Group',
    'GIR1106 - Stateless Constituent Entity'=   'GIR1106 - Stateless Constituent Entity'
}

export enum SpecialActivity {
    'None'=                                                        'None',
    'GIR1001 - Governmental Entity'=                               'GIR1001',
    'GIR1002 - International Organisation'=                        'GIR1002',
    'GIR1003 - Non-profit Organisation'=                           'GIR1003',
    'GIR1004 - Pension Fund'=                                      'GIR1004',
    'GIR1005 - Investment Fund that is an UPE'=                    'GIR1005',
    'GIR1006 - Real Estate Investment Vehicle that is an UPE'=     'GIR1006',
}

export enum GroupEntityBaseType {
    'Standard legal entity'=                     'Standard legal entity',
    'Flow-Through Entity - Tax Transparent'=     'Flow-Through Entity - Tax Transparent',
    'Flow-Through Entity - Reverse Hybrid'=      'Flow-Through Entity - Reverse Hybrid',
    'Hybrid Entity'=                             'Hybrid Entity',
    'Permanent Establishment'=                   'Permanent Establishment',
    'Investment Entity'=                         'Investment Entity',
    'Insurance Investment Entity'=               'Insurance Investment Entity',
    'Securitisation Entity'=                     'Securitisation Entity'
}

export enum ConsolidationMethod {
    'Equity'=           'Equity' ,
    'PCON'=             'PCON',
    'FULL'=             'FULL',
    'Not consolidated'= 'Not consolidated'
}

export enum ExclusionReason {
    '1.5.1' =       '1.5.1',
    '1.5.2.(a).i'=  '1.5.2.(a).i',
    '1.5.2.(a).ii'= '1.5.2.(a).ii',
    '1.5.2.(b)'=    '1.5.2.(b)'
}

export enum KOReason {
    'Consolidation method fail' =   'Consolidation method fail',
    'In group but not in UPE' =     'In group but not in UPE',
    'Not really out of group' =     'Not really out of group'
}

export enum IDGlobeStatus {
    'GIR301 - Constituent Entity'=                                           'GIR301 - Constituent Entity',
    'GIR302 - Flow-Through Entity - Tax Transparent'=                        'GIR302 - Flow-Through Entity - Tax Transparent',
    'GIR303 - Flow-Through Entity - Reverse Hybrid'=                         'GIR303 - Flow-Through Entity - Reverse Hybrid',
    'GIR304 - Hybrid Entity'=                                                'GIR304 - Hybrid Entity',
    'GIR305 - Permanent Establishment'=                                      'GIR305 - Permanent Establishment',
    'GIR306 - Main Entity'=                                                  'GIR306 - Main Entity',
    'GIR307 - Minority-Owned Parent Entity'=                                 'GIR307 - Minority-Owned Parent Entity',
    'GIR308 - Minority-Owned Subsidiary'=                                    'GIR308 - Minority-Owned Subsidiary',
    'GIR309 - Minority-Owned Constituent Entity'=                            'GIR309 - Minority-Owned Constituent Entity',
    'GIR310 - Investment Entity'=                                            'GIR310 - Investment Entity',
    'GIR311 - Insurance Investment Entity'=                                  'GIR311 - Insurance Investment Entity',
    'GIR312 - Securitisation Entity'=                                        'GIR312 - Securitisation Entity',
    'GIR313 - JV'=                                                           'GIR313 - JV',
    'GIR314 - JV Subsidiary'=                                                'GIR314 - JV Subsidiary',
    'GIR315 - Non-Material Constituent Entity'=                              'GIR315 - Non-Material Constituent Entity',
    'GIR316 - Excluded Entity'=                                              'GIR316 - Excluded Entity',
    'GIR317 - Parent Entity required to apply a QIIR under Art. 10.3.5'=     'GIR317 - Parent Entity required to apply a QIIR under Art. 10.3.5',
    'GIR318 - Non-Group member'=                                             'GIR318 - Non-Group member'
}

export enum ExclusionReason152 {
    'GIR1007 - Entity owned by Excluded Entities under Article 1.5.2(a)'=   'GIR1007 - Entity owned by Excluded Entities under Article 1.5.2(a)',
    'GIR1008 - Entity owned by Excluded Entities under Article 1.5.2(b)'=   'GIR1008 - Entity owned by Excluded Entities under Article 1.5.2(b)'
}

export enum OwnershipType {
    'GIR801 - UPE'=                             'GIR801 - UPE',
    'GIR802 - Constituent Entities'=            'GIR802 - Constituent Entities',
    'GIR803 - JVs'=                             'GIR803 - JVs',
    'GIR804 - JV Subsidiaries'=                 'GIR804 - JV Subsidiaries',
    'GIR805 - Excluded Entities (aggregate)'=   'GIR805 - Excluded Entities (aggregate)',
    'GIR806 - Non-Group Members (aggregate)'=   'GIR806 - Non-Group Members (aggregate)'
}