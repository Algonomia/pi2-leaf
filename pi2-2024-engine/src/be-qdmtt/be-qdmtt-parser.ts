import {type InputBeQdmttSource, PrepaymentQuarterKeys, PrepaymentReductionKeys} from "./be-qdmtt.interface.ts";
import {getMoneyFromKey, getValueFromKeyIfTypeCompatibleMandatory, parseMoneyFieldsByCodes} from "../gir/utils/common.ts";
import type {TJsonObject} from "../gir/utils/common.ts";

const BeQdmttTableKeys = [
    'pi2_be_qdmtt_allocations', 'pi2_be_qdmtt_computation', 'pi2_be_qdmtt_prepayments', 'pi2_be_qdmtt_prepayment_increase',
] as const;

type BeQdmttJson = Partial<Record<typeof BeQdmttTableKeys[number], TJsonObject[] | null>>;

export function beQdmttParser(jsonData: BeQdmttJson): InputBeQdmttSource | undefined {
    if (BeQdmttTableKeys.every(key => jsonData[key] === undefined || jsonData[key] === null)) {
        return undefined;
    }
    return {
        pi2_be_qdmtt_allocations: _getRows(jsonData, 'pi2_be_qdmtt_allocations').map(entry => ({
            entity_id: _entityId(entry),
            art19_paragraph_1_addition: getMoneyFromKey('art19_paragraph_1_addition', entry),
            art19_paragraph_3_addition: getMoneyFromKey('art19_paragraph_3_addition', entry),
            art19_paragraph_4_addition: getMoneyFromKey('art19_paragraph_4_addition', entry),
            art19_paragraph_5_addition: getMoneyFromKey('art19_paragraph_5_addition', entry),
            domestic_withholding_tax: getMoneyFromKey('domestic_withholding_tax', entry),
        })),
        pi2_be_qdmtt_computation: _getRows(jsonData, 'pi2_be_qdmtt_computation').map(entry => ({
            entity_id: _entityId(entry),
            additional_domestic_top_up_tax: getMoneyFromKey('additional_domestic_top_up_tax', entry),
        })),
        pi2_be_qdmtt_prepayments: _getRows(jsonData, 'pi2_be_qdmtt_prepayments').map(entry => ({
            entity_id: _entityId(entry),
            ...parseMoneyFieldsByCodes('', PrepaymentQuarterKeys, entry),
        })),
        pi2_be_qdmtt_prepayment_increase: _getRows(jsonData, 'pi2_be_qdmtt_prepayment_increase').map(entry => ({
            entity_id: _entityId(entry),
            gross_increase: getMoneyFromKey('gross_increase', entry),
            ...parseMoneyFieldsByCodes('', PrepaymentReductionKeys, entry),
        })),
    };
}

function _entityId(entry: TJsonObject): string {
    return getValueFromKeyIfTypeCompatibleMandatory<string>('entity_id', entry, 'string');
}

function _getRows(jsonData: BeQdmttJson, key: keyof BeQdmttJson): TJsonObject[] {
    const rows = jsonData[key] ?? [];
    if (!(rows instanceof Array)) {
        throw new Error(`Wrong type for key "${key}", should be an array`);
    }
    return rows;
}
