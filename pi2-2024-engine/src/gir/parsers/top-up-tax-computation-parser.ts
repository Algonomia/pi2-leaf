import {
    CurrentAdjustedTaxCodes,
    DeferredAdjustedTaxCodes,
    GloBEAdjustmentItemCodes,
    type InputTopUpTaxComputationSource
} from "../top-up-tax-computation/top-up-tax-computation.interface.ts";
import {
    getValueFromKeyIfTypeCompatible,
    getValueFromKeyIfTypeCompatibleMandatory,
    getMoneyFromKey,
    parseMoneyFieldsByCodes
} from "../utils/common.ts";
import type {TJsonObject} from "../utils/common.ts";

export function topUpTaxComputationParser(jsonData: {pi2_top_up_tax_computation: TJsonObject[], pi2_excess_negative_tax_expense?: TJsonObject[]}): InputTopUpTaxComputationSource {
    return {
        pi2_top_up_tax_computation_entries: jsonData.pi2_top_up_tax_computation?.map(entry => {
            return {
                entity_id: getValueFromKeyIfTypeCompatibleMandatory<string>('entity_id', entry, 'string'),
                FANIL: getMoneyFromKey('FANIL', entry),
                main_entity_PE_and_FTE_addition: getMoneyFromKey('main_entity_PE_and_FTE_addition', entry),
                main_entity_PE_and_FTE_reduction: getMoneyFromKey('main_entity_PE_and_FTE_reduction', entry),
                cross_border_adjustments_addition: getMoneyFromKey('cross_border_adjustments_addition', entry),
                cross_border_adjustments_reduction: getMoneyFromKey('cross_border_adjustments_reduction', entry),
                UPE_adjustments_addition: getMoneyFromKey('UPE_adjustments_addition', entry),
                UPE_adjustments_reduction: getMoneyFromKey('UPE_adjustments_reduction', entry),
                ...parseMoneyFieldsByCodes('adjustment_item_', GloBEAdjustmentItemCodes, entry),
                income_tax: getMoneyFromKey('income_tax', entry),
                cross_allocation_addition: getMoneyFromKey('cross_allocation_addition', entry),
                cross_allocation_reduction: getMoneyFromKey('cross_allocation_reduction', entry),
                ...parseMoneyFieldsByCodes('current_tax_adjustment_', CurrentAdjustedTaxCodes, entry),
                deferred_tax_expense: getMoneyFromKey('deferred_tax_expense', entry),
                recast_higher: getMoneyFromKey('recast_higher', entry),
                recast_lower: getMoneyFromKey('recast_lower', entry),
                diff_carry_value: getMoneyFromKey('diff_carry_value', entry),
                globe_value: getMoneyFromKey('globe_value', entry),
                ...parseMoneyFieldsByCodes('deferred_adjusted_tax_', DeferredAdjustedTaxCodes, entry),
                payroll_costs: getMoneyFromKey('payroll_costs', entry),
                tangible_assets: getMoneyFromKey('tangible_assets', entry),
                additional_TUT: getMoneyFromKey('additional_TUT', entry),
                domestic_TUT_override: getMoneyFromKey('domestic_TUT_override', entry),
                revenues: getMoneyFromKey('revenues', entry),
                total_revenues_year_n: getMoneyFromKey('total_revenues_year_n', entry),
                globe_revenue_year_n: getMoneyFromKey('globe_revenue_year_n', entry),
                net_globe_income_year_n: getMoneyFromKey('net_globe_income_year_n', entry),
                FANIL_year_n: getMoneyFromKey('FANIL_year_n', entry),
                total_revenues_year_n_minus_1: getMoneyFromKey('total_revenues_year_n_minus_1', entry),
                globe_revenue_year_n_minus_1: getMoneyFromKey('globe_revenue_year_n_minus_1', entry),
                net_globe_income_year_n_minus_1: getMoneyFromKey('net_globe_income_year_n_minus_1', entry),
                FANIL_year_n_minus_1: getMoneyFromKey('FANIL_year_n_minus_1', entry),
                total_revenues_year_n_minus_2: getMoneyFromKey('total_revenues_year_n_minus_2', entry),
                globe_revenue_year_n_minus_2: getMoneyFromKey('globe_revenue_year_n_minus_2', entry),
                net_globe_income_year_n_minus_2: getMoneyFromKey('net_globe_income_year_n_minus_2', entry),
                FANIL_year_n_minus_2: getMoneyFromKey('FANIL_year_n_minus_2', entry),
                qual_owner_intent_balance: getMoneyFromKey('qual_owner_intent_balance', entry),
                qual_owner_intent_additions: getMoneyFromKey('qual_owner_intent_additions', entry),
                qual_owner_intent_reductions: getMoneyFromKey('qual_owner_intent_reductions', entry),
            }
        }),
        pi2_excess_negative_tax_expense_entries: jsonData.pi2_excess_negative_tax_expense?.map(entry => {
            return {
                sub_perimeter_tut_id: getValueFromKeyIfTypeCompatibleMandatory<string>('sub_perimeter_tut_id', entry, 'string'),
                prior_year_balance: getMoneyFromKey('prior_year_balance', entry),
                utilized_in_RFY_override_input: getMoneyFromKey('utilized_in_RFY_override_input', entry),
                election_4_1_5: getValueFromKeyIfTypeCompatible<boolean>('election_4_1_5', entry, 'boolean'),
            };
        }),
    }
}
