import {describe, it, expect, beforeAll, vi} from "vitest";
import {Scope} from "../gir/scope/scope.ts";
import {SafeHarbour} from "../gir/safe-harbour/safe-harbour.ts";
import {TopUpTaxComputation} from "../gir/top-up-tax-computation/top-up-tax-computation.ts";
import {scopeParser} from "../gir/parsers/scope-parser.ts";
import {safeHarbourParser} from "../gir/parsers/safe-harbour-parser.ts";
import {topUpTaxComputationParser} from "../gir/parsers/top-up-tax-computation-parser.ts";
import {BeQdmtt, getBeQdmttOut} from "./be-qdmtt.ts";
import {beQdmttParser} from "./be-qdmtt-parser.ts";
import type {BeQdmttSubgroupOutput} from "./be-qdmtt.interface.ts";
import {serializeDeep, sliceKey} from "../gir/utils/money.ts";
import {SafeHarbourGIRType} from "../gir/safe-harbour/safe-harbour.interface.ts";
import {computeAll, computeGir} from "../api/index.ts";

const YEAR = 2024;

const entity = (entity_id: string, tax_jurisdiction: string, is_main_upe = false) => ({
    entity_id, tax_jurisdiction, is_main_upe, is_group_entity: true, group_entity_base_type: ["Standard legal entity"],
    consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true,
});

const noSafeHarbour = (entity_id: string) =>
    ({entity_id, total_revenue: 20000000, PBT: 20000000, simplified_covered_tax: 0, payroll_costs: 0, tangible_assets: 0});

interface BeQdmttArrays {
    pi2_be_qdmtt_allocations?: object[], pi2_be_qdmtt_computation?: object[],
    pi2_be_qdmtt_prepayments?: object[], pi2_be_qdmtt_prepayment_increase?: object[],
}

// FR UPE (E1) wholly owning two Belgian CEs (E2, E3) in the MAIN sub-perimeter.
const makeBody = (e2Tut: object, e3Tut: object, beQdmtt: BeQdmttArrays = {}) => ({
    year: YEAR,
    pi2_group_entity_characteristics: [entity("E1", "FR", true), entity("E2", "BE"), entity("E3", "BE")],
    pi2_ownership_interests: [
        {owner: "E1", subsidiary_group_entity: "E2", ownership_interest_percent: 100, is_controlling_interest: true},
        {owner: "E1", subsidiary_group_entity: "E3", ownership_interest_percent: 100, is_controlling_interest: true},
    ],
    pi2_jurisdiction_elections: [{tax_jurisdiction: "FR", has_QIIR_all_jurisdictions: true}, {tax_jurisdiction: "BE", has_QDMTT: true}],
    pi2_safe_harbour: [noSafeHarbour("E2"), noSafeHarbour("E3")],
    pi2_top_up_tax_computation: [
        {entity_id: "E1", FANIL: {eur: 0}, income_tax: {eur: 0}},
        {entity_id: "E2", ...e2Tut},
        {entity_id: "E3", ...e3Tut},
    ],
    ...beQdmtt,
});

const noArrays = {pi2_be_qdmtt_allocations: [], pi2_be_qdmtt_computation: []};

function tutComputation(body: object): TopUpTaxComputation {
    const scope = new Scope(scopeParser(body as any));
    const safeHarbour = new SafeHarbour(safeHarbourParser(body as any), scope, YEAR);
    return new TopUpTaxComputation(topUpTaxComputationParser(body as any), scope, safeHarbour, YEAR);
}


const subgroupsByBody = new Map<object, Promise<BeQdmttSubgroupOutput[] | undefined>>();

async function beSubgroup(body: object): Promise<BeQdmttSubgroupOutput> {
    if (!subgroupsByBody.has(body)) {
        subgroupsByBody.set(body, getBeQdmttOut(body as any, tutComputation(body)).then(out => out.beQdmttSubgroups));
    }
    const beQdmttSubgroups = await subgroupsByBody.get(body);
    expect(beQdmttSubgroups).toHaveLength(1);
    return beQdmttSubgroups![0];
}

const eur = (x: any) => sliceKey(x, "EUR");

// Same pipeline as POST /getAll in index.ts; without `withBeQdmtt`, the GIR step alone.
async function getAll(body: any, withBeQdmtt: boolean) {
    return serializeDeep(withBeQdmtt ? await computeAll(body) : (await computeGir(body)).out);
}

describe("Belgian QDMTT parser", () => {

    const emptyInput = {
        pi2_be_qdmtt_allocations: [], pi2_be_qdmtt_computation: [], pi2_be_qdmtt_prepayments: [], pi2_be_qdmtt_prepayment_increase: [],
    };

    it("returns undefined when no array is present (absent or null)", () => {
        expect(beQdmttParser({})).toBeUndefined();
        expect(beQdmttParser({
            pi2_be_qdmtt_allocations: null, pi2_be_qdmtt_computation: null,
            pi2_be_qdmtt_prepayments: null, pi2_be_qdmtt_prepayment_increase: null,
        })).toBeUndefined();
    });

    it("parses when any array is present, even empty; the others are read as empty", () => {
        expect(beQdmttParser({pi2_be_qdmtt_allocations: []})).toEqual(emptyInput);
        expect(beQdmttParser({pi2_be_qdmtt_allocations: null, pi2_be_qdmtt_computation: []})).toEqual(emptyInput);
        expect(beQdmttParser({pi2_be_qdmtt_prepayments: []})).toEqual(emptyInput);
        expect(beQdmttParser({pi2_be_qdmtt_prepayment_increase: []})).toEqual(emptyInput);
    });

    it("parses the quarterly prepayments and the increase figures, missing ones undefined", () => {
        const input = beQdmttParser({
            pi2_be_qdmtt_prepayments: [{entity_id: "E2", pillar2_prepayment_q1: 10, corp_tax_surplus_q4: {eur: 4}}],
            pi2_be_qdmtt_prepayment_increase: [{entity_id: "E2", gross_increase: 30, corp_tax_surplus_q2_reduction: {eur: 2}}],
        })!;
        const [prepayment] = input.pi2_be_qdmtt_prepayments;
        expect(eur(prepayment.pillar2_prepayment_q1)).toBe(10);
        expect(eur(prepayment.corp_tax_surplus_q4)).toBe(4);
        expect(prepayment.pillar2_prepayment_q2).toBeUndefined();
        const [increase] = input.pi2_be_qdmtt_prepayment_increase;
        expect(eur(increase.gross_increase)).toBe(30);
        expect(eur(increase.corp_tax_surplus_q2_reduction)).toBe(2);
        expect(increase.pillar2_prepayment_q1_reduction).toBeUndefined();
    });

    it("keeps missing amounts undefined and parses per-currency Money", () => {
        const input = beQdmttParser({
            pi2_be_qdmtt_allocations: [{entity_id: "E2", art19_paragraph_3_addition: 10, domestic_withholding_tax: {eur: 5, usd: 6}}],
            pi2_be_qdmtt_computation: [{entity_id: "E3"}],
        })!;
        const [allocation] = input.pi2_be_qdmtt_allocations;
        expect(allocation.entity_id).toBe("E2");
        expect(eur(allocation.art19_paragraph_3_addition)).toBe(10);
        expect(sliceKey(allocation.domestic_withholding_tax, "USD")).toBe(6);
        expect(allocation.art19_paragraph_1_addition).toBeUndefined();
        expect(allocation.art19_paragraph_4_addition).toBeUndefined();
        expect(allocation.art19_paragraph_5_addition).toBeUndefined();
        expect(input.pi2_be_qdmtt_computation).toEqual([{entity_id: "E3", additional_domestic_top_up_tax: undefined}]);
    });

    it("rejects a row without entity_id and a non-array input", () => {
        expect(() => beQdmttParser({pi2_be_qdmtt_allocations: [{domestic_withholding_tax: 1}]})).toThrow(/entity_id/);
        expect(() => beQdmttParser({pi2_be_qdmtt_computation: [{additional_domestic_top_up_tax: 1}]})).toThrow(/entity_id/);
        expect(() => beQdmttParser({pi2_be_qdmtt_prepayments: [{pillar2_prepayment_q1: 1}]})).toThrow(/entity_id/);
        expect(() => beQdmttParser({pi2_be_qdmtt_prepayment_increase: [{gross_increase: 1}]})).toThrow(/entity_id/);
        expect(() => beQdmttParser({pi2_be_qdmtt_allocations: {} as any})).toThrow(/pi2_be_qdmtt_allocations/);
        expect(() => beQdmttParser({pi2_be_qdmtt_prepayments: {} as any})).toThrow(/pi2_be_qdmtt_prepayments/);
    });
});

describe("BE QDMTT section 5 — net qualifying income", () => {

    // E2: income tax 100, GloBE cross-allocation +58 / −12; E3: income tax 50. No SBIE.
    // GloBE adjusted covered tax = 100 + 46 + 50 = 196; net income = excess profit = 2000.
    // E1 is French: its rows belong to no Belgian subgroup.
    const body = makeBody(
        {FANIL: {eur: 1000}, income_tax: {eur: 100}, cross_allocation_addition: {eur: 58}, cross_allocation_reduction: {eur: -12}},
        {FANIL: {eur: 1000}, income_tax: {eur: 50}},
        {
            pi2_be_qdmtt_allocations: [
                {entity_id: "E2", art19_paragraph_1_addition: {eur: 6}, art19_paragraph_3_addition: {eur: 20}, domestic_withholding_tax: {eur: 2}},
                {entity_id: "E2", art19_paragraph_1_addition: {eur: 4}, art19_paragraph_4_addition: {eur: 15}, domestic_withholding_tax: {eur: 3}},
                {entity_id: "E3", art19_paragraph_5_addition: {eur: 5}},
                {entity_id: "E1", art19_paragraph_1_addition: {eur: 100}, domestic_withholding_tax: {eur: 50}},
            ],
            pi2_be_qdmtt_computation: [
                {entity_id: "E2", additional_domestic_top_up_tax: {eur: 7}},
                {entity_id: "E3", additional_domestic_top_up_tax: {eur: 3}},
                {entity_id: "E1", additional_domestic_top_up_tax: {eur: 100}},
            ],
        },
    );

    it("emits one row per BE aggregate, joinable on the GloBE aggregate sub_perimeter_tut_id", async () => {
        const tut = tutComputation(body);
        const {beQdmttSubgroups} = await getBeQdmttOut(body as any, tut);
        const globeIds = (await tut.getTUTAggregatesOut())
            .filter(aggregate => aggregate.tax_jurisdiction === "BE")
            .map(aggregate => aggregate.sub_perimeter_tut_id);
        expect(beQdmttSubgroups!.map(row => row.sub_perimeter_tut_id)).toEqual(globeIds);
        expect(beQdmttSubgroups![0].sub_perimeter_tut_id).toBe("MAIN_${BE}");
        expect(Object.keys(beQdmttSubgroups![0])).not.toContain("tax_jurisdiction");
    });

    it("5.2.1.c current_tax_expense = Σ raw entity income_tax (cross-allocations excluded)", async () => {
        expect(eur((await beSubgroup(body)).current_tax_expense)).toBeCloseTo(150);
    });

    it("5.4.a–d sum the art. 19 additions of the subgroup's entities, rows of one entity summed, non-BE rows ignored", async () => {
        const row = await beSubgroup(body);
        expect(eur(row.art19_paragraph_1)).toBeCloseTo(10);
        expect(eur(row.art19_paragraph_3)).toBeCloseTo(20);
        expect(eur(row.art19_paragraph_4)).toBeCloseTo(15);
        expect(eur(row.art19_paragraph_5)).toBeCloseTo(5);
    });

    it("5.4.e = Σ domestic_withholding_tax and 5.2.1.e = 5.4.f = p1 + p3 + p4 + p5 − 5.4.e", async () => {
        const row = await beSubgroup(body);
        expect(eur(row.domestic_withholding_tax)).toBeCloseTo(5);
        expect(eur(row.art19_net_of_withholding)).toBeCloseTo(45);
    });

    it("5.2.1.f = GloBE adjusted_covered_tax − 5.2.1.e and 5.2.1.g = 5.2.1.f ÷ net income", async () => {
        const row = await beSubgroup(body);
        expect(eur(row.domestic_adjusted_covered_tax)).toBeCloseTo(151);
        expect(eur(row.domestic_rate)).toBeCloseTo(0.0755);
    });

    it("5.3.1.a = 15% − rate, 5.3.1.d = Σ additional_domestic_top_up_tax, 5.3.1.e = a × excess profit + d", async () => {
        const row = await beSubgroup(body);
        expect(eur(row.top_up_tax_percentage)).toBeCloseTo(0.0745);
        expect(eur(row.additional_top_up_tax)).toBeCloseTo(10);
        expect(eur(row.qdmtt_amount)).toBeCloseTo(0.0745 * 2000 + 10);
    });

    it("5.3.1.a is floored at 0 when the domestic rate exceeds 15%", async () => {
        const row = await beSubgroup(makeBody({FANIL: {eur: 1000}, income_tax: {eur: 300}}, {FANIL: {eur: 0}}, noArrays));
        expect(eur(row.domestic_rate)).toBeCloseTo(0.3);
        expect(eur(row.top_up_tax_percentage)).toBeCloseTo(0);
        expect(eur(row.qdmtt_amount)).toBeCloseTo(0);
    });

    it("leaves amounts at 0 (repo Σ convention) when the arrays are empty", async () => {
        const row = await beSubgroup(makeBody({FANIL: {eur: 1000}, income_tax: {eur: 100}}, {FANIL: {eur: 0}}, noArrays));
        expect(eur(row.domestic_withholding_tax)).toBe(0);
        expect(eur(row.art19_paragraph_1)).toBe(0);
        expect(eur(row.additional_top_up_tax)).toBe(0);
        expect(eur(row.domestic_adjusted_covered_tax)).toBeCloseTo(100);
    });
});

describe("BE QDMTT section 5 — negative domestic rate", () => {

    // GloBE covered tax = −40 + 50 = 10; the §3 addition of 50 is removed → 5.2.1.f = −40.
    const body = makeBody(
        {FANIL: {eur: 1000}, income_tax: {eur: -40}, cross_allocation_addition: {eur: 50}},
        {FANIL: {eur: 0}},
        {pi2_be_qdmtt_allocations: [{entity_id: "E2", art19_paragraph_3_addition: {eur: 50}}]},
    );

    it("keeps the true negative rate and adds it to 15% (−4% gives 19%, note p.26)", async () => {
        const row = await beSubgroup(body);
        expect(eur(row.domestic_adjusted_covered_tax)).toBeCloseTo(-40);
        expect(eur(row.domestic_rate)).toBeCloseTo(-0.04);
        expect(eur(row.top_up_tax_percentage)).toBeCloseTo(0.19);
        expect(eur(row.additional_top_up_tax)).toBeCloseTo(0);
        expect(eur(row.qdmtt_amount)).toBeCloseTo(190);
    });
});

describe("BE QDMTT section 5 — no net qualifying income", () => {

    // Net loss 1000; GloBE covered tax = −200 + 50 = −150 (no excess negative tax expense
    // generated: −150 + 15% × 1000 = 0). 5.2.1.f = −150 − 50 = −200.
    const lossBody = makeBody(
        {FANIL: {eur: -1000}, income_tax: {eur: -200}, cross_allocation_addition: {eur: 50}},
        {FANIL: {eur: 0}},
        {
            pi2_be_qdmtt_allocations: [{entity_id: "E2", art19_paragraph_1_addition: {eur: 50}}],
            pi2_be_qdmtt_computation: [{entity_id: "E3", additional_domestic_top_up_tax: {eur: 4}}],
        },
    );

    it("net loss: no rate nor percentage, 5.3.1.d = inputs + max(0, −min(0, f) − 15% × loss), 5.3.1.e = 5.3.1.d", async () => {
        const row = await beSubgroup(lossBody);
        expect(eur(row.domestic_adjusted_covered_tax)).toBeCloseTo(-200);
        expect(row.domestic_rate).toBeUndefined();
        expect(row.top_up_tax_percentage).toBeUndefined();
        expect(eur(row.additional_top_up_tax)).toBeCloseTo(4 + (200 - 150));
        expect(eur(row.qdmtt_amount)).toBeCloseTo(54);
    });

    it("net loss with positive domestic covered tax: loss-case term is 0", async () => {
        const row = await beSubgroup(makeBody({FANIL: {eur: -1000}, income_tax: {eur: 30}}, {FANIL: {eur: 0}}, noArrays));
        expect(eur(row.additional_top_up_tax)).toBe(0);
        expect(eur(row.qdmtt_amount)).toBe(0);
    });

    it("zero income: no rate, loss-case term = −min(0, f)", async () => {
        // GloBE covered tax = −20 + 20 = 0; removing the §1 addition gives 5.2.1.f = −20.
        const row = await beSubgroup(makeBody(
            {FANIL: {eur: 0}, income_tax: {eur: -20}, cross_allocation_addition: {eur: 20}},
            {FANIL: {eur: 0}},
            {pi2_be_qdmtt_allocations: [{entity_id: "E2", art19_paragraph_1_addition: {eur: 20}}]},
        ));
        expect(row.domestic_rate).toBeUndefined();
        expect(eur(row.domestic_adjusted_covered_tax)).toBeCloseTo(-20);
        expect(eur(row.additional_top_up_tax)).toBeCloseTo(20);
        expect(eur(row.qdmtt_amount)).toBeCloseTo(20);
    });

    it("zero income: a negative GloBE covered tax is already absorbed by the GloBE excess negative tax expense", async () => {
        const row = await beSubgroup(makeBody({FANIL: {eur: 0}, income_tax: {eur: -20}}, {FANIL: {eur: 0}}, noArrays));
        expect(eur(row.domestic_adjusted_covered_tax)).toBeCloseTo(0);
        expect(eur(row.additional_top_up_tax)).toBeCloseTo(0);
    });
});

describe("BE QDMTT section 5 — multi-currency", () => {

    // EUR: covered 120, art. 19 net 10 → f 110, rate 11% → 4% × 1000 = 40.
    // USD: covered 264, art. 19 net 12 → f 252, rate 21% → 0.
    const body = makeBody(
        {FANIL: {eur: 1000, usd: 1200}, income_tax: {eur: 100, usd: 240}, cross_allocation_addition: {eur: 20, usd: 24}},
        {FANIL: {eur: 0, usd: 0}},
        {pi2_be_qdmtt_allocations: [{entity_id: "E2", art19_paragraph_1_addition: {eur: 20, usd: 24}, domestic_withholding_tax: {eur: 10, usd: 12}}]},
    );

    it("computes every box per currency, like the GloBE etr", async () => {
        const row = await beSubgroup(body);
        expect(sliceKey(row.current_tax_expense, "USD")).toBeCloseTo(240);
        expect(sliceKey(row.art19_net_of_withholding, "EUR")).toBeCloseTo(10);
        expect(sliceKey(row.art19_net_of_withholding, "USD")).toBeCloseTo(12);
        expect(sliceKey(row.domestic_rate, "EUR")).toBeCloseTo(0.11);
        expect(sliceKey(row.domestic_rate, "USD")).toBeCloseTo(0.21);
        expect(sliceKey(row.top_up_tax_percentage, "EUR")).toBeCloseTo(0.04);
        expect(sliceKey(row.top_up_tax_percentage, "USD")).toBeCloseTo(0);
        expect(sliceKey(row.qdmtt_amount, "EUR")).toBeCloseTo(40);
        expect(sliceKey(row.qdmtt_amount, "USD")).toBeCloseTo(0);
    });
});

describe("BE QDMTT section 5 — subgroups and scope", () => {

    // E5: Belgian CE held at 20% under control, a standalone MOCE outside MAIN.
    const twoSubgroupsBody = (beQdmtt: BeQdmttArrays) => {
        const body = makeBody({FANIL: {eur: 1000}, income_tax: {eur: 100}}, {FANIL: {eur: 0}}, beQdmtt);
        return {
            ...body,
            pi2_group_entity_characteristics: [...body.pi2_group_entity_characteristics, {...entity("E5", "BE"), ownership_interest_total: 20}],
            pi2_ownership_interests: [...body.pi2_ownership_interests,
                {owner: "E1", subsidiary_group_entity: "E5", ownership_interest_percent: 20, is_controlling_interest: true}],
            pi2_safe_harbour: [...body.pi2_safe_harbour, noSafeHarbour("E5")],
            pi2_top_up_tax_computation: [...body.pi2_top_up_tax_computation, {entity_id: "E5", FANIL: {eur: 500}, income_tax: {eur: 10}}],
        };
    };

    it("sums the inputs per Belgian subgroup, each over its own entities", async () => {
        const body = twoSubgroupsBody({
            pi2_be_qdmtt_allocations: [
                {entity_id: "E2", art19_paragraph_4_addition: {eur: 8}, domestic_withholding_tax: {eur: 1}},
                {entity_id: "E3", art19_paragraph_4_addition: {eur: 2}},
                {entity_id: "E5", art19_paragraph_4_addition: {eur: 30}, domestic_withholding_tax: {eur: 4}},
            ],
            pi2_be_qdmtt_computation: [
                {entity_id: "E2", additional_domestic_top_up_tax: {eur: 6}},
                {entity_id: "E5", additional_domestic_top_up_tax: {eur: 9}},
                {entity_id: "E5", additional_domestic_top_up_tax: {eur: 1}},
            ],
        });
        const {beQdmttSubgroups} = await getBeQdmttOut(body as any, tutComputation(body));
        const byId = new Map(beQdmttSubgroups!.map(row => [row.sub_perimeter_tut_id, row]));
        expect([...byId.keys()].sort()).toEqual(["MAIN_${BE}", "MOCE_${E5}_${BE}"]);
        const main = byId.get("MAIN_${BE}")!;
        const moce = byId.get("MOCE_${E5}_${BE}")!;
        expect(eur(main.art19_paragraph_4)).toBeCloseTo(10);
        expect(eur(main.domestic_withholding_tax)).toBeCloseTo(1);
        expect(eur(main.additional_top_up_tax)).toBeCloseTo(6);
        expect(eur(moce.art19_paragraph_4)).toBeCloseTo(30);
        expect(eur(moce.domestic_withholding_tax)).toBeCloseTo(4);
        expect(eur(moce.additional_top_up_tax)).toBeCloseTo(10);
    });

    it("ignores silently rows whose entity_id matches no scope entity", async () => {
        const warn = vi.spyOn(console, "warn").mockImplementation(() => undefined);
        const withUnknown = makeBody({FANIL: {eur: 1000}, income_tax: {eur: 100}}, {FANIL: {eur: 0}}, {
            pi2_be_qdmtt_allocations: [{entity_id: "E9", art19_paragraph_1_addition: {eur: 10}, domestic_withholding_tax: {eur: 3}}],
            pi2_be_qdmtt_computation: [{entity_id: "E9", additional_domestic_top_up_tax: {eur: 5}}],
        });
        const reference = makeBody({FANIL: {eur: 1000}, income_tax: {eur: 100}}, {FANIL: {eur: 0}}, noArrays);
        expect(serializeDeep(await beSubgroup(withUnknown))).toEqual(serializeDeep(await beSubgroup(reference)));
        expect(warn).not.toHaveBeenCalled();
        warn.mockRestore();
    });

    it("emits no row when the group has no Belgian aggregate", async () => {
        const body = {...makeBody({FANIL: {eur: 1000}}, {FANIL: {eur: 0}}, noArrays),
            pi2_group_entity_characteristics: [entity("E1", "FR", true), entity("E2", "DE"), entity("E3", "DE")]};
        expect(await new BeQdmtt(beQdmttParser(body as any)!, tutComputation(body)).getSubgroupsOut()).toEqual([]);
    });
});

describe("BE QDMTT section 5 — transitional CbCR safe harbour", () => {

    // E2 and E3 pass the CbCR de minimis test (revenue 4M < 10M, PBT 200k < 1M): the SHR record is tagged GIR1203.
    // Without it: rate 10%, 5.3.1.a = 5%, 5.3.1.e = 5% × 1000 = 50.
    const cbcrDeMinimis = (entity_id: string) =>
        ({entity_id, total_revenue: 2000000, PBT: 100000, simplified_covered_tax: 0, payroll_costs: 0, tangible_assets: 0});
    const body = {
        ...makeBody({FANIL: {eur: 1000}, income_tax: {eur: 100}}, {FANIL: {eur: 0}}, noArrays),
        pi2_safe_harbour: [cbcrDeMinimis("E2"), cbcrDeMinimis("E3")],
    };

    it("5.3.1.e is 0 under GIR1203/GIR1204/GIR1205 (QB052, QB053); boxes 5.3.1.a-d keep their value", async () => {
        const shr = [...(await tutComputation(body).safeHarbour.getSubPerimeterSHRById()).values()]
            .find(record => record.tax_jurisdiction === "BE");
        expect(shr?.safe_harbour).toContain(SafeHarbourGIRType["GIR1203 - Transitional CbCR Safe Harbour – De minimis test"]);
        const row = await beSubgroup(body);
        expect(eur(row.top_up_tax_percentage)).toBeCloseTo(0.05);
        expect(eur(row.qdmtt_amount)).toBe(0);
    });

    it("the reference body without the safe harbour gives a non-zero 5.3.1.e", async () => {
        const row = await beSubgroup(makeBody({FANIL: {eur: 1000}, income_tax: {eur: 100}}, {FANIL: {eur: 0}}, noArrays));
        expect(eur(row.qdmtt_amount)).toBeCloseTo(50);
    });
});

describe("BE QDMTT section 7 — group totals", () => {

    // Section 5 as in the safe harbour reference: 5.3.1.e = 50.
    const bodyWith = (prepayments: object[], increases: object[]) => makeBody(
        {FANIL: {eur: 1000}, income_tax: {eur: 100}}, {FANIL: {eur: 0}},
        {...noArrays, pi2_be_qdmtt_prepayments: prepayments, pi2_be_qdmtt_prepayment_increase: increases} as BeQdmttArrays,
    );

    async function groupTotals(body: object) {
        const {beQdmttGroupTotals} = await getBeQdmttOut(body as any, tutComputation(body));
        expect(beQdmttGroupTotals).toHaveLength(1);
        return beQdmttGroupTotals![0];
    }

    const body = bodyWith(
        [
            {entity_id: "E2", pillar2_prepayment_q1: {eur: 10}, pillar2_prepayment_q2: {eur: 5}, corp_tax_surplus_q3: {eur: 7}},
            {entity_id: "E3", pillar2_prepayment_q1: {eur: 2}},
            {entity_id: "E9", pillar2_prepayment_q1: {eur: 100}},
        ],
        [
            {entity_id: "E2", gross_increase: {eur: 30}, pillar2_prepayment_q1_reduction: {eur: 4}},
            {entity_id: "E2", gross_increase: {eur: 6}},
            {entity_id: "E3", corp_tax_surplus_q3_reduction: {eur: 1}},
        ],
    );

    it("7.1.1 = Σ 5.3.1.e of the Belgian subgroups", async () => {
        expect(eur((await groupTotals(body)).total_qdmtt)).toBeCloseTo(50);
    });

    it("7.2.3-7.2.10 BaseAmount = Σ per quarter of the prepayments, rows of entities outside the scope ignored", async () => {
        const totals = await groupTotals(body);
        expect(eur(totals.pillar2_prepayment_q1)).toBeCloseTo(12);
        expect(eur(totals.pillar2_prepayment_q2)).toBeCloseTo(5);
        expect(eur(totals.pillar2_prepayment_q3)).toBe(0);
        expect(eur(totals.corp_tax_surplus_q3)).toBeCloseTo(7);
        expect(eur(totals.corp_tax_surplus_q1)).toBe(0);
    });

    it("7.2.2 and the CalculatedAmount of 7.2.3-7.2.10 sum every row", async () => {
        const totals = await groupTotals(body);
        expect(eur(totals.gross_increase)).toBeCloseTo(36);
        expect(eur(totals.pillar2_prepayment_q1_reduction)).toBeCloseTo(4);
        expect(eur(totals.corp_tax_surplus_q3_reduction)).toBeCloseTo(1);
    });

    it("7.2.11 = 7.2.2 − Σ reductions; 7.3.1 = 7.1.1 + 7.2.11; 7.3.2 = Σ Pillar 2 prepayments; 7.3.3 = 7.3.1 − 7.3.2", async () => {
        const totals = await groupTotals(body);
        expect(eur(totals.net_increase)).toBeCloseTo(31);
        expect(eur(totals.total_due)).toBeCloseTo(81);
        expect(eur(totals.total_pillar2_prepayments)).toBeCloseTo(17);
        expect(eur(totals.payable_receivable)).toBeCloseTo(64);
    });

    it("7.2.11 is floored at 0 (QB080) and 7.3.3 is negative when the prepayments exceed 7.3.1", async () => {
        const totals = await groupTotals(bodyWith(
            [{entity_id: "E2", pillar2_prepayment_q4: {eur: 80}}],
            [{entity_id: "E2", gross_increase: {eur: 5}, pillar2_prepayment_q4_reduction: {eur: 9}}],
        ));
        expect(eur(totals.net_increase)).toBe(0);
        expect(eur(totals.total_due)).toBeCloseTo(50);
        expect(eur(totals.payable_receivable)).toBeCloseTo(-30);
    });

    it("without prepayment nor increase rows: every sum is 0, so 7.2.11 = 7.3.2 = 0 and 7.3.3 = 7.3.1 = 7.1.1", async () => {
        const totals = await groupTotals(bodyWith([], []));
        expect(eur(totals.gross_increase)).toBe(0);
        expect(eur(totals.pillar2_prepayment_q1)).toBe(0);
        expect(eur(totals.pillar2_prepayment_q1_reduction)).toBe(0);
        expect(eur(totals.net_increase)).toBe(0);
        expect(eur(totals.total_pillar2_prepayments)).toBe(0);
        expect(eur(totals.total_due)).toBeCloseTo(50);
        expect(eur(totals.payable_receivable)).toBeCloseTo(50);
    });

    it("7.1.1 adds up every Belgian subgroup", async () => {
        const base = bodyWith([], []);
        const twoSubgroups = {
            ...base,
            pi2_group_entity_characteristics: [...base.pi2_group_entity_characteristics, {...entity("E5", "BE"), ownership_interest_total: 20}],
            pi2_ownership_interests: [...base.pi2_ownership_interests,
                {owner: "E1", subsidiary_group_entity: "E5", ownership_interest_percent: 20, is_controlling_interest: true}],
            pi2_safe_harbour: [...base.pi2_safe_harbour, noSafeHarbour("E5")],
            pi2_top_up_tax_computation: [...base.pi2_top_up_tax_computation, {entity_id: "E5", FANIL: {eur: 500}, income_tax: {eur: 10}}],
        };
        const {beQdmttSubgroups, beQdmttGroupTotals} = await getBeQdmttOut(twoSubgroups as any, tutComputation(twoSubgroups));
        expect(beQdmttSubgroups).toHaveLength(2);
        expect(eur(beQdmttGroupTotals![0].total_qdmtt))
            .toBeCloseTo(beQdmttSubgroups!.reduce((acc, row) => acc + eur(row.qdmtt_amount), 0));
        expect(eur(beQdmttGroupTotals![0].total_qdmtt)).toBeGreaterThan(50);
    });
});

// FR UPE, two Belgian CEs (low-taxed, QDMTT jurisdiction with auto QDMTT) and a German CE.
const globeBody = {
    year: 2024,
    pi2_group_entity_characteristics: [entity("E1", "FR", true), entity("E2", "BE"), entity("E3", "BE"), entity("E4", "DE")],
    pi2_ownership_interests: ["E2", "E3", "E4"].map(id =>
        ({owner: "E1", subsidiary_group_entity: id, ownership_interest_percent: 100, is_controlling_interest: true})),
    pi2_jurisdiction_elections: [
        {tax_jurisdiction: "FR", has_QIIR_all_jurisdictions: true},
        {tax_jurisdiction: "BE", has_QDMTT: true, auto_QDMTT: true},
        {tax_jurisdiction: "DE"},
    ],
    pi2_safe_harbour: ["E2", "E3", "E4"].map(entity_id =>
        ({entity_id, total_revenue: 20000000, PBT: 20000000, simplified_covered_tax: 0, payroll_costs: 0, tangible_assets: 0})),
    pi2_top_up_tax_computation: [
        {entity_id: "E1", FANIL: {eur: 0}, income_tax: {eur: 0}},
        {entity_id: "E2", FANIL: {eur: 1000, usd: 1100}, income_tax: {eur: 60, usd: 66}, cross_allocation_addition: {eur: 20, usd: 22}, payroll_costs: {eur: 100, usd: 110}},
        {entity_id: "E3", FANIL: {eur: 500, usd: 550}, income_tax: {eur: 40, usd: 44}},
        {entity_id: "E4", FANIL: {eur: 800, usd: 880}, income_tax: {eur: 80, usd: 88}},
    ],
};

const beQdmtt = {
    pi2_be_qdmtt_allocations: [{entity_id: "E2", art19_paragraph_3_addition: {eur: 20, usd: 22}, domestic_withholding_tax: {eur: 2, usd: 2.2}}],
    pi2_be_qdmtt_computation: [{entity_id: "E2", additional_domestic_top_up_tax: {eur: 1, usd: 1.1}}],
};

describe("POST /getAll — Belgian QDMTT trigger", () => {

    let untouched: any, registeredWithoutArrays: any, registeredWithNullArrays: any, withBoth: any,
        withAllocationsOnly: any, withComputationOnly: any, withEmptyArrays: any;

    beforeAll(async () => {
        untouched = await getAll(globeBody, false);
        registeredWithoutArrays = await getAll(globeBody, true);
        registeredWithNullArrays = await getAll({...globeBody, pi2_be_qdmtt_allocations: null, pi2_be_qdmtt_computation: null}, true);
        withBoth = await getAll({...globeBody, ...beQdmtt}, true);
        withAllocationsOnly = await getAll({...globeBody, pi2_be_qdmtt_allocations: beQdmtt.pi2_be_qdmtt_allocations}, true);
        withComputationOnly = await getAll({...globeBody, pi2_be_qdmtt_computation: beQdmtt.pi2_be_qdmtt_computation}, true);
        withEmptyArrays = await getAll({...globeBody, ...noArrays}, true);
    });

    it("without the arrays (absent or null): the response is byte-identical to the untouched pipeline and has no beQdmttSubgroups", () => {
        expect(JSON.stringify(registeredWithoutArrays)).toBe(JSON.stringify(untouched));
        expect(JSON.stringify(registeredWithNullArrays)).toBe(JSON.stringify(untouched));
        expect(registeredWithoutArrays).not.toHaveProperty("beQdmttSubgroups");
        expect(registeredWithoutArrays).not.toHaveProperty("beQdmttGroupTotals");
    });

    it("with both arrays: every GloBE key is deep-equal to the response without them", () => {
        const {beQdmttSubgroups, beQdmttGroupTotals, ...globeKeys} = withBoth;
        expect(beQdmttGroupTotals).toHaveLength(1);
        expect(JSON.stringify(globeKeys)).toBe(JSON.stringify(untouched));
        expect(beQdmttSubgroups).toHaveLength(1);
        expect(beQdmttSubgroups[0].sub_perimeter_tut_id).toBe("MAIN_${BE}");
        expect(untouched.tutAggregates.map((a: any) => a.sub_perimeter_tut_id)).toContain(beQdmttSubgroups[0].sub_perimeter_tut_id);
    });

    it("with either array alone: the Belgian step runs on that array only", () => {
        expect(withAllocationsOnly.beQdmttSubgroups).toHaveLength(1);
        expect(withAllocationsOnly.beQdmttSubgroups[0].art19_paragraph_3).toEqual({EUR: 20, USD: 22});
        expect(withAllocationsOnly.beQdmttSubgroups[0].additional_top_up_tax).toBe(0);
        expect(withComputationOnly.beQdmttSubgroups).toHaveLength(1);
        expect(withComputationOnly.beQdmttSubgroups[0].art19_paragraph_3).toBe(0);
        expect(withComputationOnly.beQdmttSubgroups[0].additional_top_up_tax).toEqual({EUR: 1, USD: 1.1});
    });

    it("with empty arrays: the Belgian step runs and adds beQdmttSubgroups", () => {
        expect(withEmptyArrays.beQdmttSubgroups).toHaveLength(1);
        expect(withEmptyArrays.beQdmttSubgroups[0].domestic_withholding_tax).toBe(0);
    });

    it("serializes the Belgian row as per-currency objects", () => {
        const row = withBoth.beQdmttSubgroups[0];
        expect(row.current_tax_expense).toEqual({EUR: 100, USD: 110});
        expect(row.art19_paragraph_3).toEqual({EUR: 20, USD: 22});
        expect(row.art19_net_of_withholding.EUR).toBeCloseTo(18);
        expect(row.art19_net_of_withholding.USD).toBeCloseTo(19.8);
    });
});
