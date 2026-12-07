import type {InputSafeHarbourSource} from "../safe-harbour/safe-harbour.interface.ts";
import {getValueFromKeyIfTypeCompatibleMandatory, getMoneyFromKey, getMoneyFromKeyMandatory} from "../utils/common.ts";
import type {TJsonObject} from "../utils/common.ts";

export function safeHarbourParser(jsonData: {pi2_safe_harbour: TJsonObject[]}): InputSafeHarbourSource {
    return {
        pi2_safe_harbour_entries: jsonData.pi2_safe_harbour?.map(entry => {
            return {
                entity_id: getValueFromKeyIfTypeCompatibleMandatory<string>('entity_id', entry, 'string'),
                total_revenue: getMoneyFromKeyMandatory('total_revenue', entry, Infinity),
                PBT: getMoneyFromKey('PBT', entry),
                simplified_covered_tax: getMoneyFromKey('simplified_covered_tax', entry),
                payroll_costs: getMoneyFromKey('payroll_costs', entry),
                tangible_assets: getMoneyFromKey('tangible_assets', entry)
            }
        })
    }
}
