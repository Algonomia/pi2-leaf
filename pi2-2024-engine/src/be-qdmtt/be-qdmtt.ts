import {
    type Art19ParagraphKey,
    Art19ParagraphKeys,
    type BeQdmttGroupTotalsOutput,
    type BeQdmttSubgroupOutput,
    type InputBeQdmttSource,
    Pillar2PrepaymentKeys,
    type PrepaymentQuarterKey,
    PrepaymentQuarterKeys,
    type PrepaymentReductionKey,
    PrepaymentReductionKeys
} from "./be-qdmtt.interface.ts";
import {beQdmttParser} from "./be-qdmtt-parser.ts";
import type {TopUpTaxComputation} from "../gir/top-up-tax-computation/top-up-tax-computation.ts";
import type {TopUpTaxAggregate} from "../gir/top-up-tax-computation/top-up-tax-computation.interface.ts";
import type {Entity, SubPerimeter} from "../gir/scope/scope.interface.ts";
import {SafeHarbourGIRType, type SubPerimeterSHR} from "../gir/safe-harbour/safe-harbour.interface.ts";
import {type Money, sum, sub, mul, div, min, opp, clamp0, gt0} from "../gir/utils/money.ts";

export async function getBeQdmttOut(
    jsonData: Parameters<typeof beQdmttParser>[0],
    tutComputation: TopUpTaxComputation,
): Promise<{beQdmttSubgroups?: BeQdmttSubgroupOutput[], beQdmttGroupTotals?: BeQdmttGroupTotalsOutput[]}> {
    const input = beQdmttParser(jsonData);
    if (!input) {
        return {};
    }
    const beQdmtt = new BeQdmtt(input, tutComputation);
    const beQdmttSubgroups = await beQdmtt.getSubgroupsOut();
    return {beQdmttSubgroups, beQdmttGroupTotals: [beQdmtt.getGroupTotalsOut(beQdmttSubgroups)]};
}

export class BeQdmtt {

    // Decision: QDMTT minimum rate 15% (art. 28, § 2, 1°, L 19.12.2023), kept apart from
    // the GloBE TopUpTaxComputation.minTaxRate.
    static minTaxRate = 0.15;

    static jurisdiction = 'BE';

    // Note p.25 (QB052, QB053): boxes 5.3.1.e and 5.3.1.f are 0 under a transitional CbCR safe harbour.
    static transitionalCbcrSafeHarbours: readonly SafeHarbourGIRType[] = [
        SafeHarbourGIRType['GIR1203 - Transitional CbCR Safe Harbour – De minimis test'],
        SafeHarbourGIRType['GIR1204 - Transitional CbCR Safe Harbour – ETR test'],
        SafeHarbourGIRType['GIR1205 - Transitional CbCR Safe Harbour – Routine profit test'],
    ];

    constructor(private readonly _input: InputBeQdmttSource, private readonly _tutComputation: TopUpTaxComputation) {}

    // Reads only the aggregate fields built eagerly in getTUTAggregates(); the lazily
    // mutated ones (domestic_TUT, tut, tut_etr_*) are not read.
    public async getSubgroupsOut(): Promise<BeQdmttSubgroupOutput[]> {
        const [subPerimeterJurisdictionEntities, aggregates, safeHarbourOuts, shrById] = await Promise.all([
            this._tutComputation.scope.getSubPerimeterJurisdictionEntities(),
            this._tutComputation.getTUTAggregates(),
            this._tutComputation.safeHarbour.getSafeHarbourOut(),
            this._tutComputation.safeHarbour.getSubPerimeterSHRById(),
        ]);
        const shrIdByEntityId = new Map(safeHarbourOuts.map(out => [out.entity_id, out.sub_perimeter_shr_id]));
        const ret: BeQdmttSubgroupOutput[] = [];
        aggregates.forEach((jurisdictionAggregates, subPerimeter) => {
            const aggregate = jurisdictionAggregates.get(BeQdmtt.jurisdiction);
            if (aggregate) {
                const entities = subPerimeterJurisdictionEntities.get(subPerimeter)?.get(BeQdmtt.jurisdiction) ?? [];
                // The subgroup's SHR record is found as in TopUpTaxComputation.getTUTAggregatesOut.
                const shrId = entities.map(entity => shrIdByEntityId.get(entity.entity_id)).find(id => id) ?? '';
                ret.push(this._buildSubgroup(subPerimeter, aggregate, entities, shrById.get(shrId)));
            }
        });
        return ret;
    }

    // Section 7 for the whole group, in EUR by law: read per currency like every amount of the engine, the
    // consumer takes the EUR one. Rows of entities outside the scope are ignored, as for the section 5 inputs.
    public getGroupTotalsOut(subgroups: BeQdmttSubgroupOutput[]): BeQdmttGroupTotalsOutput {
        const entities = this._tutComputation.scope.entityList;
        const prepayments = this._input.pi2_be_qdmtt_prepayments;
        const increases = this._input.pi2_be_qdmtt_prepayment_increase;

        // 7.2.3 to 7.2.10 BaseAmount: totals per quarter of boxes 6.1.1.c-f and 6.2.2.a-d (QB078, QB079). Like every sum
        // here, 0 when no row brings an amount.
        const baseAmounts = BeQdmtt._sumsForEntities(entities, prepayments, PrepaymentQuarterKeys);
        const reductions = BeQdmtt._sumsForEntities(entities, increases, PrepaymentReductionKeys);
        const gross_increase = BeQdmtt._sumForEntities(entities, increases, 'gross_increase');
        // 7.1.1 = 7.2.1: total of the subgroup amounts (QB076, QB077).
        const total_qdmtt = sum(...subgroups.map(subgroup => subgroup.qdmtt_amount));
        // 7.2.11 = 7.2.2 − Σ CalculatedAmount of 7.2.3 to 7.2.10, never below 0 (note p.30, QB080).
        const net_increase = clamp0(sub(gross_increase, sum(...PrepaymentReductionKeys.map(key => reductions[key]))));
        // 7.3.1 = 7.1.1 + 7.2.11.
        const total_due = sum(total_qdmtt, net_increase);
        // 7.3.2: total of the Pillar 2 prepayments of section 6.1 (QB068); the CIT surpluses are not part of it.
        const total_pillar2_prepayments = sum(...Pillar2PrepaymentKeys.map(key => baseAmounts[key]));
        // 7.3.3 = 7.3.1 − 7.3.2: payable when positive, receivable when negative.
        const payable_receivable = sub(total_due, total_pillar2_prepayments);

        return {
            total_qdmtt,
            gross_increase,
            ...baseAmounts,
            ...reductions,
            net_increase,
            total_due,
            total_pillar2_prepayments,
            payable_receivable,
        };
    }

    private _buildSubgroup(
        subPerimeter: SubPerimeter, aggregate: TopUpTaxAggregate, entities: Entity[], shr: SubPerimeterSHR | undefined,
    ): BeQdmttSubgroupOutput {
        const allocations = this._input.pi2_be_qdmtt_allocations;

        // 5.2.1.c: raw entity income tax; GloBE income_tax_expense includes cross-allocations.
        const current_tax_expense = sum(...entities.map(entity => this._tutComputation.getTUTEntriesForEntity(entity)?.income_tax));
        const paragraphs = Art19ParagraphKeys.reduce((acc, key) => {
            acc[key] = BeQdmtt._sumForEntities(entities, allocations, `${key}_addition`);
            return acc;
        }, {} as Record<Art19ParagraphKey, Money>);
        const domestic_withholding_tax = BeQdmtt._sumForEntities(entities, allocations, 'domestic_withholding_tax');
        const art19_net_of_withholding = sub(sum(...Art19ParagraphKeys.map(key => paragraphs[key])), domestic_withholding_tax);
        const domestic_adjusted_covered_tax = sub(aggregate.adjusted_covered_tax, art19_net_of_withholding);
        const hasNetIncome = gt0(aggregate.net_globe_income);
        // 5.2.1.g: true value, may be negative (the XSLT writes 0); not computed without net income (note p.26).
        const domestic_rate = hasNetIncome ? div(domestic_adjusted_covered_tax, aggregate.net_globe_income) : undefined;
        // 5.3.1.a: domestic_rate is not floored, −4% gives 19% (note p.26).
        const top_up_tax_percentage = domestic_rate !== undefined ? clamp0(sub(BeQdmtt.minTaxRate, domestic_rate)) : undefined;
        const additional_top_up_tax = sum(
            BeQdmtt._sumForEntities(entities, this._input.pi2_be_qdmtt_computation, 'additional_domestic_top_up_tax'),
            hasNetIncome ? 0 : this._getNoNetIncomeAdditionalTopUpTax(domestic_adjusted_covered_tax, aggregate.net_globe_loss),
        );
        // 5.3.1.e = 5.3.1.a × 5.3.1.c + 5.3.1.d (note p.27); GIR qdmtt_amount is a different figure.
        // 0 under a transitional CbCR safe harbour, whose boxes 5.3.1.a to 5.3.1.d are not filed.
        const qdmtt_amount = BeQdmtt._isUnderTransitionalCbcrSafeHarbour(shr) ? 0
            : top_up_tax_percentage !== undefined
                ? sum(mul(top_up_tax_percentage, aggregate.excess_profit), additional_top_up_tax)
                : additional_top_up_tax;

        return {
            sub_perimeter_tut_id: `${subPerimeter.sub_perimeter_id}_\${${BeQdmtt.jurisdiction}}`,
            current_tax_expense,
            ...paragraphs,
            domestic_withholding_tax,
            art19_net_of_withholding,
            domestic_adjusted_covered_tax,
            domestic_rate,
            top_up_tax_percentage,
            additional_top_up_tax,
            qdmtt_amount,
        };
    }

    private static _isUnderTransitionalCbcrSafeHarbour(shr: SubPerimeterSHR | undefined): boolean {
        return (shr?.safe_harbour ?? []).some(code => BeQdmtt.transitionalCbcrSafeHarbours.includes(code));
    }

    // Decision: a row whose entity_id matches no scope entity is ignored silently, aligned on the SHR computation.
    private static _sumForEntities<K extends string>(entities: Entity[], rows: ({entity_id: string} & Partial<Record<K, Money>>)[], key: K): Money {
        return sum(...entities.map(entity => sum(...rows
            .filter(row => row.entity_id === entity.entity_id)
            .map(row => row[key]))));
    }

    private static _sumsForEntities<K extends PrepaymentQuarterKey | PrepaymentReductionKey>(
        entities: Entity[], rows: ({entity_id: string} & Partial<Record<K, Money>>)[], keys: readonly K[],
    ): Record<K, Money> {
        return keys.reduce((acc, key) => {
            acc[key] = BeQdmtt._sumForEntities(entities, rows, key);
            return acc;
        }, {} as Record<K, Money>);
    }

    // Decision (to be confirmed by tax): 5.3.1.d loss case mirrors GloBE art. 4.1.5 on the
    // QDMTT figures: max(0, −min(0, 5.2.1.f) − 15% × net qualifying loss), applied whenever
    // there is no net qualifying income (note p.26 and circular n° 592: an additional QDMTT
    // may remain due on a net loss).
    private _getNoNetIncomeAdditionalTopUpTax(domestic_adjusted_covered_tax: Money, net_globe_loss: Money): Money {
        return clamp0(sub(opp(min(0, domestic_adjusted_covered_tax)), mul(BeQdmtt.minTaxRate, net_globe_loss)));
    }
}
