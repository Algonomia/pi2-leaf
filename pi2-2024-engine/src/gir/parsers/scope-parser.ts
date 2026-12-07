import {
    ConsolidationMethod,
    GroupEntityBaseType,
    type InputScopeSource,
    LossCarryBackEntityCodes,
    RecaptureEntityCodes,
    SpecialActivity,
    TransitionRulesArt9EntityCodes,
} from "../scope/scope.interface.ts";
import type {PluriannualElection} from "../elections/elections.interface.ts";
import {
    getValueFromKeyIfTypeCompatible,
    getValueFromKeyIfTypeCompatibleMandatory,
    getMoneyFromKey,
    parseMoneyFieldsByCodes,
    validateISO31661Alpha2,
    validateISO4217Alpha3
} from "../utils/common.ts";
import type {TJsonObject} from "../utils/common.ts";


// Parses a pluriannual election from flat input keys (`<key>-ElectionYear` /
// `<key>-RevocationYear`); undefined when `<key>-ElectionYear` is absent.
function parsePluriannualElection(key: string, entry: TJsonObject): PluriannualElection | undefined {
    const electionYearKey = `${key}-ElectionYear`;
    const rawElectionYear = (entry as Record<string, unknown>)[electionYearKey];
    if (rawElectionYear === undefined || rawElectionYear === null) {
        return undefined;
    }
    return {
        electionYear: getValueFromKeyIfTypeCompatibleMandatory<number>(electionYearKey, entry, 'number'),
        revocationYear: getValueFromKeyIfTypeCompatible<number>(`${key}-RevocationYear`, entry, 'number'),
    };
}

export function scopeParser(jsonData: {pi2_jurisdiction_elections?: TJsonObject[], pi2_group_entity_characteristics: TJsonObject[], pi2_ownership_interests: TJsonObject[]}): InputScopeSource {
    return {
        pi2_jurisdiction_elections: jsonData.pi2_jurisdiction_elections?.map(entry => {
            return {
                tax_jurisdiction: validateISO31661Alpha2(getValueFromKeyIfTypeCompatibleMandatory<string>('tax_jurisdiction', entry, 'string'), 'pi2_jurisdiction_elections.tax_jurisdiction'),
                "82_safe_harbour_choice": getValueFromKeyIfTypeCompatible<boolean>('82_safe_harbour_choice', entry, 'boolean'),
                exclusion_de_minimis: getValueFromKeyIfTypeCompatible<boolean>('exclusion_de_minimis', entry, 'boolean'),
                fte: getValueFromKeyIfTypeCompatible<number>('fte', entry, 'number'),
                tangible_assets_UTPR: getMoneyFromKey('tangible_assets_UTPR', entry),
                tangible_assets_TUT: getMoneyFromKey('tangible_assets_TUT', entry),
                has_last_year_UTPR: getValueFromKeyIfTypeCompatible<boolean>('has_last_year_UTPR', entry, 'boolean'),
                safe_harbour_QDMTT: getValueFromKeyIfTypeCompatible<boolean>('safe_harbour_QDMTT', entry, 'boolean'),
                has_QIIR_other_jurisdictions: getValueFromKeyIfTypeCompatible<boolean>('has_QIIR_other_jurisdictions', entry, 'boolean'),
                has_QIIR_all_jurisdictions: getValueFromKeyIfTypeCompatible<boolean>('has_QIIR_all_jurisdictions', entry, 'boolean'),
                has_QUTPR: getValueFromKeyIfTypeCompatible<boolean>('has_QUTPR', entry, 'boolean'),
                has_QDMTT: getValueFromKeyIfTypeCompatible<boolean>('has_QDMTT', entry, 'boolean'),
                auto_QDMTT: getValueFromKeyIfTypeCompatible<boolean>('auto_QDMTT', entry, 'boolean'),
                negative_offset_on_SBIE_rates: getValueFromKeyIfTypeCompatible<number>('negative_offset_on_SBIE_rates', entry, 'number'),
                local_currency_iso3: validateISO4217Alpha3(getValueFromKeyIfTypeCompatible<string>('local_currency_iso3', entry, 'string'), 'pi2_jurisdiction_elections.local_currency_iso3'),
                local_currency_election_entry_year: getValueFromKeyIfTypeCompatible<number>('local_currency_election_entry_year', entry, 'number'),
                "Art3.2.6": getValueFromKeyIfTypeCompatible<boolean>('Art3.2.6', entry, 'boolean'),
                "Art4.1.5": getValueFromKeyIfTypeCompatible<boolean>('Art4.1.5', entry, 'boolean'),
                "Art4.6.1": getValueFromKeyIfTypeCompatible<boolean>('Art4.6.1', entry, 'boolean'),
                "Art5.3.1": getValueFromKeyIfTypeCompatible<boolean>('Art5.3.1', entry, 'boolean'),
                "Art3.2.2": parsePluriannualElection('Art3.2.2', entry),
                "Art3.2.5": parsePluriannualElection('Art3.2.5', entry),
                "Art3.2.8": parsePluriannualElection('Art3.2.8', entry),
                "Art3.2.1.c": parsePluriannualElection('Art3.2.1.c', entry),
                "NoDefTaxAllocation": parsePluriannualElection('NoDefTaxAllocation', entry),
                transition_rules_art9_transition_year_input: getValueFromKeyIfTypeCompatible<number>('transition_rules_art9_transition_year_input', entry, 'number'),
            }
        }),
        pi2_group_entity_characteristics: jsonData.pi2_group_entity_characteristics.map(entry => {
            return {
                entity_id: getValueFromKeyIfTypeCompatibleMandatory<string>('entity_id', entry, 'string'),
                tax_jurisdiction: validateISO31661Alpha2(getValueFromKeyIfTypeCompatibleMandatory<string>('tax_jurisdiction', entry, 'string'), 'pi2_group_entity_characteristics.tax_jurisdiction'),
                is_group_entity: getValueFromKeyIfTypeCompatibleMandatory<boolean>('is_group_entity', entry, 'boolean'),
                group_entity_name: getValueFromKeyIfTypeCompatible<string>('group_entity_name', entry, 'string'),
                group_entity_base_type: getValueFromKeyIfTypeCompatibleMandatory<GroupEntityBaseType[]>('group_entity_base_type', entry, GroupEntityBaseType, true),
                consolidation_method: getValueFromKeyIfTypeCompatibleMandatory<ConsolidationMethod>('consolidation_method', entry, ConsolidationMethod, false, ConsolidationMethod['Not consolidated']),
                is_main_upe: getValueFromKeyIfTypeCompatible<boolean>('is_main_upe', entry, 'boolean'),
                is_filing_ce: getValueFromKeyIfTypeCompatible<boolean>('is_filing_ce', entry, 'boolean'),
                is_excluded_entity: getValueFromKeyIfTypeCompatible<boolean>('is_excluded_entity', entry, 'boolean'),
                is_nmce: getValueFromKeyIfTypeCompatible<boolean>('is_nmce', entry, 'boolean'),
                "151_special_activity": getValueFromKeyIfTypeCompatibleMandatory<SpecialActivity>('151_special_activity', entry, SpecialActivity, false, SpecialActivity.None),
                "152ai_criterium": getValueFromKeyIfTypeCompatible<boolean>('152ai_criterium', entry, 'boolean'),
                "152aii_criterium": getValueFromKeyIfTypeCompatible<boolean>('152aii_criterium', entry, 'boolean'),
                "152b_criterium": getValueFromKeyIfTypeCompatible<boolean>('152b_criterium', entry, 'boolean'),
                state_of_election_of_153: getValueFromKeyIfTypeCompatible<boolean>('state_of_election_of_153', entry, 'boolean'),
                ownership_interest_total: getValueFromKeyIfTypeCompatible<number>('ownership_interest_total', entry, 'number'),
                ownership_globe_scope: getValueFromKeyIfTypeCompatible<boolean>('ownership_globe_scope', entry, 'boolean'),
                is_ns_held_for_sale: getValueFromKeyIfTypeCompatible<boolean>('is_ns_held_for_sale', entry, 'boolean'),
                nmce_rfy_total_revenue: getMoneyFromKey('nmce_rfy_total_revenue', entry),
                nmce_rfy_minus_1_total_revenue: getMoneyFromKey('nmce_rfy_minus_1_total_revenue', entry),
                nmce_rfy_minus_2_total_revenue: getMoneyFromKey('nmce_rfy_minus_2_total_revenue', entry),
                nmce_rfy_aggregate_simplified: getMoneyFromKey('nmce_rfy_aggregate_simplified', entry),
                "Art3.2.1": getValueFromKeyIfTypeCompatible<boolean>('Art3.2.1', entry, 'boolean'),
                "Art1.5.3": parsePluriannualElection('Art1.5.3', entry),
                "Art3.2.1b": parsePluriannualElection('Art3.2.1b', entry),
                "Art3.2.1c": parsePluriannualElection('Art3.2.1c', entry),
                "Art4.4.7": parsePluriannualElection('Art4.4.7', entry),
                tin: getValueFromKeyIfTypeCompatible<string>('tin', entry, 'string'),
                ...parseMoneyFieldsByCodes('transition_rules_art9_', TransitionRulesArt9EntityCodes, entry),
                ...parseMoneyFieldsByCodes('recapture_', RecaptureEntityCodes, entry),
                ...parseMoneyFieldsByCodes('loss_carry_back_', LossCarryBackEntityCodes, entry),
            }
        }),
        pi2_ownership_interests: jsonData.pi2_ownership_interests.map(entry => {
            return {
                owner: getValueFromKeyIfTypeCompatibleMandatory<string>('owner', entry, 'string'),
                subsidiary_group_entity: getValueFromKeyIfTypeCompatibleMandatory<string>('subsidiary_group_entity', entry, 'string'),
                ownership_interest_number_of_shares: getValueFromKeyIfTypeCompatible<number>('ownership_interest_number_of_shares', entry, 'number'),
                is_controlling_interest: getValueFromKeyIfTypeCompatible<boolean>('is_controlling_interest', entry, 'boolean'),
                ownership_interest_percent: getValueFromKeyIfTypeCompatible<number>('ownership_interest_percent', entry, 'number'),
                ownership_interest_total: getValueFromKeyIfTypeCompatible<number>('ownership_interest_total', entry, 'number')
            }
        })
    }
}
