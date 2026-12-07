import type {Money} from "../utils/money.ts";

export interface InputBlendedCFCSource {
    pi2_blended_cfc_entries: BlendedCFCEntry[];
}

export interface BlendedCFCEntry {
    entity_id: string;
    counterparty_entity_id: string;
    cfc_jur_agg_alloc_tax_ce: Money;
}

export interface BlendedCFCEntryOut extends BlendedCFCEntry {
    cfc_counterparty_jur: string;
    cfc_sub_group_tin: string;
    cfc_jur_agg_alloc_tax: Money;
}

export interface BlendedCFCMatrixOut {
    sub_perimeter_tut_id_ce: string;
    sub_perimeter_tut_id_counterparty: string;
    cfc_jur_total: Money;
}
