import type {Money} from "../utils/money.ts";

export interface ChargingProvisionsOutput {
    entity_id: string,
    is_iir_direct: boolean,
    is_pe: boolean,
    is_pope: boolean,
    is_ipe: boolean,
    offset_excluded: boolean,
    allocable_share: Money,
    top_up_tax_to_pay: Money,
    utpr_contribution: Money,
    exclusion_from_iir?: 'Art2.1.3' | 'Art2.1.5',
    pope_ipe?: POPEIPEType,
    entity_id_from_exception_parent?: string,
    // LTCE (Low-Taxed Constituent Entity) — entity-level GIR fields.
    is_ltce: boolean,                  // entity generated top-up tax (tutPositive > 0)
    top_up_tax_amount: Money,          // sum by jurisdiction of the sub-perimeters' TUT
    ltce_tin?: string,                 // from entity data
    ltce_net_globe_income: Money,      // from entity data (net GloBE income)
    ltce_top_up_tax: Money             // TUT generated affected to the entity
}

export interface AllocableSharesOutput {
    owner: string,
    subsidiary_group_entity: string,
    allocable_share: Money,                 // = ParentEntity_TopUpTax (post-offset)
    parent_entity_tin?: string,             // TIN of the owner entity
    parent_entity_res_country_code: string, // jurisdiction of the owner entity
    inclusion_ratio: number,                // indirect ownership interest on the link
    top_up_tax_share: Money,                // inclusion ratio x TUT of the LTCE subsidiary
    iir_offset: Money,                      // top_up_tax_share - allocable_share
    other_ownership_allocation: Money       // max(0, (1 - inclusion ratio) x GloBE income)
}

export enum POPEIPEType {
    'GIR901 - POPE'= 'GIR901 - POPE',
    'GIR902 - Intermediate Parent Entity'= 'GIR902 - Intermediate Parent Entity'
}