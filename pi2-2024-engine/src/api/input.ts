import type {TJsonObject} from "../gir/utils/common.ts";

export type {TJsonObject};

/** Scope tables of the request body (validated by the engine's parsers). */
export interface ScopeInput {
    pi2_group_entity_characteristics: TJsonObject[];
    pi2_ownership_interests: TJsonObject[];
    pi2_jurisdiction_elections?: TJsonObject[];
}

/** Everything the GloBE Information Return computation reads. */
export interface GirInput extends ScopeInput {
    year: number | string;
    pi2_safe_harbour: TJsonObject[];
    pi2_top_up_tax_computation: TJsonObject[];
    pi2_excess_negative_tax_expense?: TJsonObject[];
    pi2_blended_cfc_entries?: TJsonObject[];
}

/** The full request body: GIR plus the optional Belgian QDMTT tables. */
export interface Pi2Input extends GirInput {
    pi2_be_qdmtt_allocations?: TJsonObject[] | null;
    pi2_be_qdmtt_computation?: TJsonObject[] | null;
    pi2_be_qdmtt_prepayments?: TJsonObject[] | null;
    pi2_be_qdmtt_prepayment_increase?: TJsonObject[] | null;
}
