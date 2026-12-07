import type {Money} from "../gir/utils/money.ts";

export interface InputBeQdmttSource {
    pi2_be_qdmtt_allocations: BeQdmttAllocationEntry[];
    pi2_be_qdmtt_computation: BeQdmttComputationEntry[];
    pi2_be_qdmtt_prepayments: BeQdmttPrepaymentEntry[];
    pi2_be_qdmtt_prepayment_increase: BeQdmttPrepaymentIncreaseEntry[];
}

export const Art19ParagraphKeys = [
    'art19_paragraph_1', 'art19_paragraph_3', 'art19_paragraph_4', 'art19_paragraph_5',
] as const;

export type Art19ParagraphKey = typeof Art19ParagraphKeys[number];

export const Quarters = ['q1', 'q2', 'q3', 'q4'] as const;

export type Quarter = typeof Quarters[number];

export type Pillar2PrepaymentKey = `pillar2_prepayment_${Quarter}`;

export type PrepaymentQuarterKey = Pillar2PrepaymentKey | `corp_tax_surplus_${Quarter}`;

export const Pillar2PrepaymentKeys: readonly Pillar2PrepaymentKey[] = Quarters.map(quarter => `pillar2_prepayment_${quarter}` as const);

export const PrepaymentQuarterKeys: readonly PrepaymentQuarterKey[] = [
    ...Pillar2PrepaymentKeys,
    ...Quarters.map(quarter => `corp_tax_surplus_${quarter}` as const),
];

export type PrepaymentReductionKey = `${PrepaymentQuarterKey}_reduction`;

export const PrepaymentReductionKeys: readonly PrepaymentReductionKey[] =
    PrepaymentQuarterKeys.map(key => `${key}_reduction` as const);

export interface BeQdmttAllocationEntry {
    entity_id: string;
    art19_paragraph_1_addition?: Money;
    art19_paragraph_3_addition?: Money;
    art19_paragraph_4_addition?: Money;
    art19_paragraph_5_addition?: Money;
    domestic_withholding_tax?: Money;
}

export interface BeQdmttComputationEntry {
    entity_id: string;
    additional_domestic_top_up_tax?: Money;
}

// Sections 6.1 and 6.2: quarterly Pillar 2 prepayments and applicable CIT prepayment surpluses of a paying
// entity, in EUR (sections 6 and 7 are in EUR by law).
export interface BeQdmttPrepaymentEntry extends Partial<Record<PrepaymentQuarterKey, Money>> {
    entity_id: string;
}

// Box 7.2.2 and the CalculatedAmount of boxes 7.2.3 to 7.2.10, in EUR. The notice (p.30) gives no formula for
// them, so the filer enters them. They are group figures: every row is summed, whichever entity carries it.
export interface BeQdmttPrepaymentIncreaseEntry extends Partial<Record<PrepaymentReductionKey, Money>> {
    entity_id: string;
    gross_increase?: Money;
}

export interface BeQdmttSubgroupOutput extends Record<Art19ParagraphKey, Money> {
    sub_perimeter_tut_id: string; // join key on the GloBE aggregate rows
    current_tax_expense: Money; // 5.2.1.c
    domestic_withholding_tax: Money; // 5.4.e
    art19_net_of_withholding: Money; // 5.2.1.e = 5.4.f
    domestic_adjusted_covered_tax: Money; // 5.2.1.f
    domestic_rate?: Money; // 5.2.1.g
    top_up_tax_percentage?: Money; // 5.3.1.a
    additional_top_up_tax: Money; // 5.3.1.d
    qdmtt_amount: Money; // 5.3.1.e
}

// Section 7, a single row for the group. The PrepaymentQuarterKeys carry the BaseAmount of boxes 7.2.3 to 7.2.10,
// the PrepaymentReductionKeys their CalculatedAmount. Every figure is a sum, 0 when no row brings an amount.
export interface BeQdmttGroupTotalsOutput extends Record<PrepaymentQuarterKey | PrepaymentReductionKey, Money> {
    total_qdmtt: Money; // 7.1.1 = 7.2.1
    gross_increase: Money; // 7.2.2
    net_increase: Money; // 7.2.11
    total_due: Money; // 7.3.1
    total_pillar2_prepayments: Money; // 7.3.2
    payable_receivable: Money; // 7.3.3
}
