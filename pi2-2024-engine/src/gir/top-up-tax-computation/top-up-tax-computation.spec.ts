import {describe, it, expect} from "vitest";
import scopeJson from "../../../test/fixtures/scope.json" with {type: "json"};
import {Scope} from "../scope/scope.ts";
import {SafeHarbour, isDeMinimisCompatible} from "../safe-harbour/safe-harbour.ts";
import {TopUpTaxComputation} from "./top-up-tax-computation.ts";
import {topUpTaxComputationParser} from "../parsers/top-up-tax-computation-parser.ts";
import {sliceKey} from "../utils/money.ts";

// Entry-level per-currency computation (runs in the constructor): JSON input ->
// parser -> setTUTEntriesOutputFromEntries -> getTUTEntriesForEntity. Uses the
// shared scope.json fixture (E1 = UPE) so the Scope fully resolves.
function tutEntryFor(entry: Record<string, any>) {
    const scope = new Scope(scopeJson as any);
    const safeHarbour = new SafeHarbour({pi2_safe_harbour_entries: []}, scope, 2024);
    const input = topUpTaxComputationParser({pi2_top_up_tax_computation: [{entity_id: "E1", ...entry}]});
    const tut = new TopUpTaxComputation(input, scope, safeHarbour, 2024);
    const e1 = scope.entityList.find(e => e.entity_id === "E1")!;
    const out = tut.getTUTEntriesForEntity(e1);
    expect(out).toBeDefined();
    return out!;
}

describe("TopUpTaxComputation — Art5.5 de minimis multi-year average", () => {

    it("is compatible when the average Globe Revenue < 10M and Net Globe Income < 1M (3 years)", () => {
        // Revenue avg = (12M + 9M + 6M)/3 = 9M < 10M; income avg = (1.2M + 0.9M + 0.6M)/3 = 0.9M < 1M.
        expect(isDeMinimisCompatible([{
            globe_revenue_year_n: 12_000_000,
            globe_revenue_year_n_minus_1: 9_000_000,
            globe_revenue_year_n_minus_2: 6_000_000,
            net_globe_income_year_n: 1_200_000,
            net_globe_income_year_n_minus_1: 900_000,
            net_globe_income_year_n_minus_2: 600_000,
        }])).toBe(true);
    });

    it("is not compatible when the average Globe Revenue reaches 10M", () => {
        // One year defined: revenue avg = 30M/1 = 30M (not < 10M).
        expect(isDeMinimisCompatible([{
            globe_revenue_year_n: 30_000_000,
            net_globe_income_year_n: 500_000,
        }])).toBe(false);
    });

    it("is not compatible when the average Net Globe Income reaches 1M", () => {
        // One year defined: revenue avg = 9M < 10M; income avg = 1M (not < 1M).
        expect(isDeMinimisCompatible([{
            globe_revenue_year_n: 9_000_000,
            net_globe_income_year_n: 1_000_000,
        }])).toBe(false);
    });

    it("divides by the number of years that carry a defined input, not always 3", () => {
        // Two years defined: revenue (12M + 6M)/2 = 9M < 10M; income (1.2M + 0.6M)/2 = 0.9M < 1M.
        expect(isDeMinimisCompatible([{
            globe_revenue_year_n: 12_000_000,
            globe_revenue_year_n_minus_1: 6_000_000,
            net_globe_income_year_n: 1_200_000,
            net_globe_income_year_n_minus_1: 600_000,
        }])).toBe(true);
        // One year defined: the value IS the average (12M), not 12M/3 = 4M.
        expect(isDeMinimisCompatible([{
            globe_revenue_year_n: 12_000_000,
            net_globe_income_year_n: 500_000,
        }])).toBe(false);
    });

    it("sums the per-year fields across all jurisdiction entities before averaging", () => {
        // Two entities, Year N only (1 defined year): revenue = 4M + 3M = 7M < 10M; income = 0.3M + 0.2M = 0.5M < 1M.
        expect(isDeMinimisCompatible([
            {globe_revenue_year_n: 4_000_000, net_globe_income_year_n: 300_000},
            {globe_revenue_year_n: 3_000_000, net_globe_income_year_n: 200_000},
        ])).toBe(true);
    });

    it("is not de minimis when no year carries a defined input", () => {
        expect(isDeMinimisCompatible([{}])).toBe(false);
        expect(isDeMinimisCompatible([])).toBe(false);
    });

    it("excludes a jurisdiction with a net loss when revenue is below the threshold", () => {
        // Net Globe Income loss passes the income test; low revenue passes the revenue test.
        expect(isDeMinimisCompatible([{
            globe_revenue_year_n: 6_000_000,
            net_globe_income_year_n: -5_000_000,
        }])).toBe(true);
    });
});

describe("TopUpTaxComputation — per-currency entry computation", () => {

    it("adds FANIL adjustments and income tax per currency", () => {
        const out = tutEntryFor({
            FANIL: {eur: 1000, usd: 1200},
            main_entity_PE_and_FTE_addition: {eur: 100, usd: 120},
            main_entity_PE_and_FTE_reduction: {eur: -50, usd: -60},
            income_tax: {eur: 150, usd: 180},
            cross_allocation_addition: {eur: 10, usd: 12},
        });
        expect(sliceKey(out.FANIL_adjustments_main_entity_PE_and_FTE, "EUR")).toBeCloseTo(50);
        expect(sliceKey(out.FANIL_adjustments_main_entity_PE_and_FTE, "USD")).toBeCloseTo(60);
        expect(sliceKey(out.adjusted_FANIL, "EUR")).toBeCloseTo(1050);
        expect(sliceKey(out.adjusted_FANIL, "USD")).toBeCloseTo(1260);
        expect(sliceKey(out.globe_income, "EUR")).toBeCloseTo(1050);
        expect(sliceKey(out.globe_income, "USD")).toBeCloseTo(1260);
        expect(sliceKey(out.globe_loss, "EUR")).toBe(0);
        expect(sliceKey(out.adjusted_income_tax, "EUR")).toBeCloseTo(160);
        expect(sliceKey(out.adjusted_income_tax, "USD")).toBeCloseTo(192);
    });

    it("splits income vs loss for each currency key independently", () => {
        // EUR is a loss, USD is income — clamp0/negClamp0 must act per key.
        const out = tutEntryFor({FANIL: {eur: -500, usd: 800}});
        expect(sliceKey(out.globe_income, "EUR")).toBe(0);
        expect(sliceKey(out.globe_income, "USD")).toBeCloseTo(800);
        expect(sliceKey(out.globe_loss, "EUR")).toBeCloseTo(500);
        expect(sliceKey(out.globe_loss, "USD")).toBe(0);
    });

    it("folds GloBE adjustment items into globe_income_or_loss per currency", () => {
        const out = tutEntryFor({
            FANIL: {eur: 1000, usd: 1000},
            adjustment_item_GIR2001: {eur: 200, usd: 100},
            adjustment_item_GIR2002: {eur: -50, usd: -25},
        });
        expect(sliceKey(out.globe_income_or_loss, "EUR")).toBeCloseTo(1150); // 1000 + 200 - 50
        expect(sliceKey(out.globe_income_or_loss, "USD")).toBeCloseTo(1075); // 1000 + 100 - 25
    });

    it("folds GIR24xx items into adjusted_covered_tax per currency", () => {
        const out = tutEntryFor({
            income_tax: {eur: 150, usd: 180},
            cross_allocation_addition: {eur: 10, usd: 12},
            current_tax_adjustment_GIR2401: {eur: 20, usd: 30},
            current_tax_adjustment_GIR2417: {eur: -5, usd: -8},
        });
        // adjusted_income_tax (160 / 192) + GIR24xx (20 - 5 / 30 - 8)
        expect(sliceKey(out.adjusted_covered_tax, "EUR")).toBeCloseTo(175);
        expect(sliceKey(out.adjusted_covered_tax, "USD")).toBeCloseTo(214);
    });

    it("computes deferred_tax_adjustment_total from expense, GIR25xx and recasts", () => {
        const out = tutEntryFor({
            deferred_tax_expense: {eur: 100, usd: 200},
            deferred_adjusted_tax_GIR2501: {eur: 30, usd: 40},
            deferred_adjusted_tax_GIR2516: {eur: -10, usd: -20},
            recast_higher: {eur: 5, usd: 6},
            recast_lower: {eur: -3, usd: -4},
        });
        // 100 + 30 - 10 + 5 - 3 / 200 + 40 - 20 + 6 - 4
        expect(sliceKey(out.deferred_tax_adjustment_total, "EUR")).toBeCloseTo(122);
        expect(sliceKey(out.deferred_tax_adjustment_total, "USD")).toBeCloseTo(222);
    });

    it("accepts a bare number (EUR) and the IComplexNumber wrapper shape", () => {
        const bare = tutEntryFor({FANIL: 750});
        expect(sliceKey(bare.adjusted_FANIL, "EUR")).toBeCloseTo(750);

        const wrapped = tutEntryFor({FANIL: {value: {eur: 300, usd: 400}, dimension: "currency"}});
        expect(sliceKey(wrapped.adjusted_FANIL, "EUR")).toBeCloseTo(300);
        expect(sliceKey(wrapped.adjusted_FANIL, "USD")).toBeCloseTo(400);
    });
});
