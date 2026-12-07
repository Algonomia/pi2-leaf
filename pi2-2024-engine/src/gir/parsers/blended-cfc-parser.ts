import type {InputBlendedCFCSource} from "../blended-cfc/blended-cfc.interface.ts";
import {getValueFromKeyIfTypeCompatibleMandatory, getMoneyFromKeyMandatory} from "../utils/common.ts";
import type {TJsonObject} from "../utils/common.ts";

export function blendedCFCParser(jsonData: {pi2_blended_cfc_entries?: TJsonObject[]}): InputBlendedCFCSource {
    return {
        pi2_blended_cfc_entries: (jsonData.pi2_blended_cfc_entries ?? []).map(entry => {
            return {
                entity_id: getValueFromKeyIfTypeCompatibleMandatory<string>('entity_id', entry, 'string'),
                counterparty_entity_id: getValueFromKeyIfTypeCompatibleMandatory<string>('counterparty_entity_id', entry, 'string'),
                cfc_jur_agg_alloc_tax_ce: getMoneyFromKeyMandatory('cfc_jur_agg_alloc_tax_ce', entry),
            };
        }),
    };
}
