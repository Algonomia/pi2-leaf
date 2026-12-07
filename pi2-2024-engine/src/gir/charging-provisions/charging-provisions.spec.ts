import {describe, it, expect} from "vitest";
import {Scope} from "../scope/scope.ts";
import {SafeHarbour} from "../safe-harbour/safe-harbour.ts";
import {TopUpTaxComputation} from "../top-up-tax-computation/top-up-tax-computation.ts";
import {ChargingProvisions} from "./charging-provisions.ts";
import {scopeParser} from "../parsers/scope-parser.ts";
import {safeHarbourParser} from "../parsers/safe-harbour-parser.ts";
import {topUpTaxComputationParser} from "../parsers/top-up-tax-computation-parser.ts";
import {sliceKey} from "../utils/money.ts";

// End-to-end async pipeline over a UPE (FR) -> wholly-owned subsidiary (DE) chain.
// E2 has GloBE income {EUR:1000, USD:1200} taxed at {EUR:10%, USD:20%}, so only the
// EUR slice is below the 15% minimum -> per-currency top-up {EUR:50, USD:0}.
// Safe-harbour inputs are set above the de-minimis thresholds (revenue/PBT >> limits,
// zero covered tax/payroll/assets) so NO safe harbour applies and the TUT flows through.
const YEAR = 2024;
const body = {
    year: YEAR,
    pi2_group_entity_characteristics: [
        {entity_id: "E1", tax_jurisdiction: "FR", is_main_upe: true, is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
        {entity_id: "E2", tax_jurisdiction: "DE", is_main_upe: false, is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
    ],
    pi2_ownership_interests: [
        {owner: "E1", subsidiary_group_entity: "E2", ownership_interest_percent: 100, is_controlling_interest: true},
    ],
    // FR (UPE jurisdiction) declares a QIIR applying to all jurisdictions -> GIR202 -> applies the IIR.
    pi2_jurisdiction_elections: [{tax_jurisdiction: "FR", has_QIIR_all_jurisdictions: true}, {tax_jurisdiction: "DE"}],
    pi2_safe_harbour: [
        {entity_id: "E2", total_revenue: 20000000, PBT: 20000000, simplified_covered_tax: 0, payroll_costs: 0, tangible_assets: 0},
    ],
    pi2_top_up_tax_computation: [
        {entity_id: "E1", FANIL: {eur: 0}, income_tax: {eur: 0}},
        {entity_id: "E2", FANIL: {eur: 1000, usd: 1200}, income_tax: {eur: 100, usd: 240}},
    ],
};

function pipeline() {
    const scope = new Scope(scopeParser(body as any));
    const safeHarbour = new SafeHarbour(safeHarbourParser(body as any), scope, YEAR);
    const tut = new TopUpTaxComputation(topUpTaxComputationParser(body as any), scope, safeHarbour, YEAR);
    const chargingProvisions = new ChargingProvisions(scope, tut);
    return {scope, tut, chargingProvisions};
}

describe("Async pipeline — per-currency TUT aggregate, ETR & charging provisions", () => {

    it("computes the jurisdiction aggregate ETR and top-up tax per currency", async () => {
        const aggregates = await pipeline().tut.getTUTAggregatesOut();
        const de = aggregates.find(a => a.tax_jurisdiction === "DE")!;
        expect(de).toBeDefined();
        expect(sliceKey(de.net_globe_income, "EUR")).toBeCloseTo(1000);
        expect(sliceKey(de.net_globe_income, "USD")).toBeCloseTo(1200);
        // ETR is computed per currency: EUR under-taxed (10% < 15%), USD over (20%).
        // The resulting per-currency top-up ({EUR:50, USD:0}) is asserted via the
        // allocable-share / charging-provisions tests below (which drive the full
        // entity-level allocation; tut on the aggregate is populated lazily).
        expect(sliceKey(de.etr, "EUR")).toBeCloseTo(0.10);
        expect(sliceKey(de.etr, "USD")).toBeCloseTo(0.20);
    });

    it("allocates the subsidiary's per-currency top-up tax to the IIR parent", async () => {
        const allocable = await pipeline().chargingProvisions.getAllocableSharesOut();
        const link = allocable.find(a => a.owner === "E1" && a.subsidiary_group_entity === "E2")!;
        expect(link).toBeDefined();
        expect(link.inclusion_ratio).toBeCloseTo(1);
        expect(sliceKey(link.allocable_share, "EUR")).toBeCloseTo(50);
        expect(sliceKey(link.allocable_share, "USD")).toBeCloseTo(0);
        expect(sliceKey(link.top_up_tax_share, "EUR")).toBeCloseTo(50);
        expect(sliceKey(link.iir_offset, "EUR")).toBeCloseTo(0);
    });

    it("reports the parent and LTCE charging provisions per currency", async () => {
        const out = await pipeline().chargingProvisions.getChargingProvisionsOut();
        const e1 = out.find(o => o.entity_id === "E1")!;
        const e2 = out.find(o => o.entity_id === "E2")!;
        // E1 (FR, IIR parent) pays the subsidiary's top-up tax.
        expect(e1.is_iir_direct).toBe(true);
        expect(sliceKey(e1.top_up_tax_to_pay, "EUR")).toBeCloseTo(50);
        expect(sliceKey(e1.top_up_tax_to_pay, "USD")).toBeCloseTo(0);
        expect(e2.is_ltce).toBe(true);
        expect(sliceKey(e2.ltce_net_globe_income, "EUR")).toBeCloseTo(1000);
        expect(sliceKey(e2.ltce_net_globe_income, "USD")).toBeCloseTo(1200);
        expect(sliceKey(e2.ltce_top_up_tax, "EUR")).toBeCloseTo(50);
        expect(sliceKey(e2.ltce_top_up_tax, "USD")).toBeCloseTo(0);
    });
});

// An IPE/POPE only keeps (pays) its allocable share when it actually applies a
// qualified IIR (GIR202). E1 (UPE, FR) -> E2 (IPE, DE) -> E3 (LTCE, IE) with NO
// jurisdiction declaring any QIIR: nobody can take the IIR, so the E3 top-up must
// fall to the UTPR rather than be assigned to E2.
describe("IIR allocation — an IPE in a non-IIR jurisdiction must not pay the IIR", () => {

    const body = {
        year: YEAR,
        pi2_group_entity_characteristics: [
            {entity_id: "E1", tax_jurisdiction: "FR", is_main_upe: true, is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
            {entity_id: "E2", tax_jurisdiction: "DE", is_main_upe: false, is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
            {entity_id: "E3", tax_jurisdiction: "IE", is_main_upe: false, is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
        ],
        pi2_ownership_interests: [
            {owner: "E1", subsidiary_group_entity: "E2", ownership_interest_percent: 100, is_controlling_interest: true},
            {owner: "E2", subsidiary_group_entity: "E3", ownership_interest_percent: 100, is_controlling_interest: true},
        ],
        // No QIIR anywhere (GIR205 for FR/DE/IE).
        pi2_jurisdiction_elections: [{tax_jurisdiction: "FR"}, {tax_jurisdiction: "DE"}, {tax_jurisdiction: "IE"}],
        pi2_safe_harbour: [
            {entity_id: "E3", total_revenue: 20000000, PBT: 20000000, simplified_covered_tax: 0, payroll_costs: 0, tangible_assets: 0},
        ],
        pi2_top_up_tax_computation: [
            {entity_id: "E1", FANIL: {eur: 0}, income_tax: {eur: 0}},
            {entity_id: "E2", FANIL: {eur: 0}, income_tax: {eur: 0}},
            {entity_id: "E3", FANIL: {eur: 1000}, income_tax: {eur: 100}},
        ],
    };

    it("does not allocate the LTCE top-up to the non-IIR IPE; it falls to the UTPR", async () => {
        const scope = new Scope(scopeParser(body as any));
        const safeHarbour = new SafeHarbour(safeHarbourParser(body as any), scope, YEAR);
        const tut = new TopUpTaxComputation(topUpTaxComputationParser(body as any), scope, safeHarbour, YEAR);
        const out = await new ChargingProvisions(scope, tut).getChargingProvisionsOut();
        const e2 = out.find(o => o.entity_id === "E2")!;
        const e3 = out.find(o => o.entity_id === "E3")!;
        // E2 is an intermediate parent but its jurisdiction has no QIIR, so it pays nothing.
        expect(e2.is_ipe).toBe(true);
        expect(e2.offset_excluded).toBe(false);
        expect(sliceKey(e2.top_up_tax_to_pay, "EUR")).toBeCloseTo(0);
        // The whole E3 top-up (50) has no IIR taker and falls to the UTPR.
        expect(sliceKey(e3.ltce_top_up_tax, "EUR")).toBeCloseTo(50);
        expect(sliceKey(e3.utpr_contribution, "EUR")).toBeCloseTo(50);
    });

    it("an IIR-applying IPE under a non-IIR UPE pays the full share with no UTPR leakage", async () => {
        // Same chain, but DE (E2) now declares a QIIR. E2 applies the IIR over E3; the
        // non-IIR UPE (E1) must NOT receive a negative offset, and E3's top-up must be
        // fully covered by E2's IIR (no spurious UTPR double-count).
        const body = {
            year: YEAR,
            pi2_group_entity_characteristics: [
                {entity_id: "E1", tax_jurisdiction: "FR", is_main_upe: true, is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
                {entity_id: "E2", tax_jurisdiction: "DE", is_main_upe: false, is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
                {entity_id: "E3", tax_jurisdiction: "IE", is_main_upe: false, is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
            ],
            pi2_ownership_interests: [
                {owner: "E1", subsidiary_group_entity: "E2", ownership_interest_percent: 100, is_controlling_interest: true},
                {owner: "E2", subsidiary_group_entity: "E3", ownership_interest_percent: 100, is_controlling_interest: true},
            ],
            pi2_jurisdiction_elections: [{tax_jurisdiction: "FR"}, {tax_jurisdiction: "DE", has_QIIR_all_jurisdictions: true}, {tax_jurisdiction: "IE"}],
            pi2_safe_harbour: [
                {entity_id: "E3", total_revenue: 20000000, PBT: 20000000, simplified_covered_tax: 0, payroll_costs: 0, tangible_assets: 0},
            ],
            pi2_top_up_tax_computation: [
                {entity_id: "E1", FANIL: {eur: 0}, income_tax: {eur: 0}},
                {entity_id: "E2", FANIL: {eur: 0}, income_tax: {eur: 0}},
                {entity_id: "E3", FANIL: {eur: 1000}, income_tax: {eur: 100}},
            ],
        };
        const scope = new Scope(scopeParser(body as any));
        const safeHarbour = new SafeHarbour(safeHarbourParser(body as any), scope, YEAR);
        const tut = new TopUpTaxComputation(topUpTaxComputationParser(body as any), scope, safeHarbour, YEAR);
        const out = await new ChargingProvisions(scope, tut).getChargingProvisionsOut();
        const e1 = out.find(o => o.entity_id === "E1")!;
        const e2 = out.find(o => o.entity_id === "E2")!;
        const e3 = out.find(o => o.entity_id === "E3")!;
        expect(e2.offset_excluded).toBe(true);
        expect(sliceKey(e2.top_up_tax_to_pay, "EUR")).toBeCloseTo(50);
        // The non-IIR UPE carries no IIR amount (no spurious negative offset).
        expect(sliceKey(e1.top_up_tax_to_pay, "EUR")).toBeCloseTo(0);
        // E3 is fully covered by E2's IIR, so there is no UTPR.
        expect(sliceKey(e3.utpr_contribution, "EUR")).toBeCloseTo(0);
    });
});

// Domestic Top-up Tax (QDMTT) handling at the sub-perimeter TUT level.
// Same FR(UPE)->DE chain; E2 has EUR globe income 1000 taxed at 10%, so the
// pre-DMTT EUR top-up is 50. FR applies the IIR.
describe("Domestic Top-up Tax (QDMTT) credit at sub-perimeter TUT level", () => {

    const makeBody = (deElection: object, e2Tut: object = {}) => ({
        year: YEAR,
        pi2_group_entity_characteristics: [
            {entity_id: "E1", tax_jurisdiction: "FR", is_main_upe: true, is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
            {entity_id: "E2", tax_jurisdiction: "DE", is_main_upe: false, is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
        ],
        pi2_ownership_interests: [
            {owner: "E1", subsidiary_group_entity: "E2", ownership_interest_percent: 100, is_controlling_interest: true},
        ],
        pi2_jurisdiction_elections: [{tax_jurisdiction: "FR", has_QIIR_all_jurisdictions: true}, {tax_jurisdiction: "DE", ...deElection}],
        pi2_safe_harbour: [
            {entity_id: "E2", total_revenue: 20000000, PBT: 20000000, simplified_covered_tax: 0, payroll_costs: 0, tangible_assets: 0},
        ],
        pi2_top_up_tax_computation: [
            {entity_id: "E1", FANIL: {eur: 0}, income_tax: {eur: 0}},
            {entity_id: "E2", FANIL: {eur: 1000}, income_tax: {eur: 100}, ...e2Tut},
        ],
    });

    function run(body: object) {
        const scope = new Scope(scopeParser(body as any));
        const safeHarbour = new SafeHarbour(safeHarbourParser(body as any), scope, YEAR);
        const tut = new TopUpTaxComputation(topUpTaxComputationParser(body as any), scope, safeHarbour, YEAR);
        const chargingProvisions = new ChargingProvisions(scope, tut);
        return {tut, chargingProvisions};
    }

    async function deAggregate(body: object) {
        const {tut, chargingProvisions} = run(body);
        // getChargingProvisionsOut drives getEntitiesTUTAndETR, which populates the lazy aggregate fields.
        const cp = await chargingProvisions.getChargingProvisionsOut();
        const de = (await tut.getTUTAggregatesOut()).find(a => a.tax_jurisdiction === "DE")!;
        return {de, e1: cp.find(o => o.entity_id === "E1")!};
    }

    it("no QDMTT: domestic_TUT = 0, tut = the pre-DMTT top-up, IIR pays it all", async () => {
        const {de, e1} = await deAggregate(makeBody({}));
        expect(sliceKey(de.tut_etr_positive_before_DMTT, "EUR")).toBeCloseTo(50);
        expect(sliceKey(de.domestic_TUT, "EUR")).toBeCloseTo(0);
        expect(sliceKey(de.tut, "EUR")).toBeCloseTo(50);
        expect(sliceKey(e1.top_up_tax_to_pay, "EUR")).toBeCloseTo(50);
    });

    it("auto QDMTT credits the full top-up: domestic_TUT = pre-DMTT, tut = 0, IIR pays nothing", async () => {
        const {de, e1} = await deAggregate(makeBody({has_QDMTT: true, auto_QDMTT: true}));
        expect(sliceKey(de.tut_etr_positive_before_DMTT, "EUR")).toBeCloseTo(50);
        expect(sliceKey(de.domestic_TUT, "EUR")).toBeCloseTo(50);
        expect(sliceKey(de.tut, "EUR")).toBeCloseTo(0);
        expect(sliceKey(e1.top_up_tax_to_pay, "EUR")).toBeCloseTo(0);
    });

    it("QDMTT without auto: domestic_TUT stays 0", async () => {
        const {de} = await deAggregate(makeBody({has_QDMTT: true, auto_QDMTT: false}));
        expect(sliceKey(de.domestic_TUT, "EUR")).toBeCloseTo(0);
        expect(sliceKey(de.tut, "EUR")).toBeCloseTo(50);
    });

    it("override takes precedence (even without QDMTT flags) and reduces the final TUT", async () => {
        const {de, e1} = await deAggregate(makeBody({}, {domestic_TUT_override: {eur: 20}}));
        expect(sliceKey(de.domestic_TUT, "EUR")).toBeCloseTo(20);
        expect(sliceKey(de.tut, "EUR")).toBeCloseTo(30); // max(0, 50 - 20)
        expect(sliceKey(e1.top_up_tax_to_pay, "EUR")).toBeCloseTo(30);
    });

    it("credits each entity's QDMTT against its own top-up — an override on one entity does not bleed onto a sibling", async () => {
        // Two DE entities, each with a 50 EUR pre-DMTT top-up; only E2 carries a 30 override.
        const body = {
            year: YEAR,
            pi2_group_entity_characteristics: [
                {entity_id: "E1", tax_jurisdiction: "FR", is_main_upe: true, is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
                {entity_id: "E2", tax_jurisdiction: "DE", is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
                {entity_id: "E3", tax_jurisdiction: "DE", is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None", ownership_interest_total: 100, ownership_globe_scope: true},
            ],
            pi2_ownership_interests: [
                {owner: "E1", subsidiary_group_entity: "E2", ownership_interest_percent: 100, is_controlling_interest: true},
                {owner: "E1", subsidiary_group_entity: "E3", ownership_interest_percent: 100, is_controlling_interest: true},
            ],
            pi2_jurisdiction_elections: [{tax_jurisdiction: "FR", has_QIIR_all_jurisdictions: true}, {tax_jurisdiction: "DE"}],
            pi2_safe_harbour: [
                {entity_id: "E2", total_revenue: 20000000, PBT: 20000000, simplified_covered_tax: 0, payroll_costs: 0, tangible_assets: 0},
                {entity_id: "E3", total_revenue: 20000000, PBT: 20000000, simplified_covered_tax: 0, payroll_costs: 0, tangible_assets: 0},
            ],
            pi2_top_up_tax_computation: [
                {entity_id: "E1", FANIL: {eur: 0}, income_tax: {eur: 0}},
                {entity_id: "E2", FANIL: {eur: 1000}, income_tax: {eur: 100}, domestic_TUT_override: {eur: 30}},
                {entity_id: "E3", FANIL: {eur: 1000}, income_tax: {eur: 100}},
            ],
        };
        const {tut, chargingProvisions} = run(body);
        const cp = await chargingProvisions.getChargingProvisionsOut();
        const de = (await tut.getTUTAggregatesOut()).find(a => a.tax_jurisdiction === "DE")!;
        expect(sliceKey(de.tut_etr_positive_before_DMTT, "EUR")).toBeCloseTo(100);
        expect(sliceKey(de.domestic_TUT, "EUR")).toBeCloseTo(30);
        expect(sliceKey(de.tut, "EUR")).toBeCloseTo(70); // (50 - 30) + 50
        // E2's override only reduces E2; E3 is untouched.
        expect(sliceKey(cp.find(o => o.entity_id === "E2")!.ltce_top_up_tax, "EUR")).toBeCloseTo(20);
        expect(sliceKey(cp.find(o => o.entity_id === "E3")!.ltce_top_up_tax, "EUR")).toBeCloseTo(50);
    });

    it("rejects a QDMTT jurisdiction whose local_currency_iso3 is missing from an entity", () => {
        // DE declares a QDMTT in JPY but E2 only carries EUR amounts.
        expect(() => run(makeBody({has_QDMTT: true, local_currency_iso3: "JPY"}))).toThrow(/JPY/);
    });

    it("accepts a QDMTT jurisdiction whose entities carry the local_currency_iso3", () => {
        // E2 carries EUR + USD; the declared local currency USD is present.
        const body = makeBody({has_QDMTT: true, auto_QDMTT: true, local_currency_iso3: "USD"}, {FANIL: {eur: 1000, usd: 1000}, income_tax: {eur: 100, usd: 100}});
        expect(() => run(body)).not.toThrow();
    });
});
