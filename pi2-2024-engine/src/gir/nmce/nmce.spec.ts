import {describe, it, expect} from "vitest";
import {scopeParser} from "../parsers/scope-parser.ts";
import {Scope} from "../scope/scope.ts";
import {NMCE} from "./nmce.ts";
import {sliceKey} from "../utils/money.ts";

// End-to-end: multi-currency JSON input -> parser -> Scope -> NMCE per-currency output.
function nmceEntity(nmceFields: Record<string, any>) {
    return {
        entity_id: "E1",
        tax_jurisdiction: "FR",
        is_group_entity: true,
        group_entity_base_type: ["Standard legal entity"],
        consolidation_method: "FULL",
        "151_special_activity": "None",
        is_nmce: true,
        ...nmceFields,
    };
}

function nmceOutFor(nmceFields: Record<string, any>) {
    const scope = new Scope(scopeParser({
        // A second (non-NMCE) entity keeps the scope above one entity: single-entity scopes hit the
        // frozen 2024 mathjs flatten error in Scope._getNormalizedAdjacentMatrix (logged, not thrown).
        pi2_group_entity_characteristics: [nmceEntity(nmceFields), {...nmceEntity({}), entity_id: "E2", is_nmce: false}],
        pi2_ownership_interests: [],
    }));
    const out = new NMCE(scope).getNMCEOut();
    expect(out.length).toBe(1);
    return out[0];
}

describe("NMCE multi-currency average", () => {

    it("averages each currency key independently", () => {
        const out = nmceOutFor({
            nmce_rfy_total_revenue: {eur: 300, usd: 900},
            nmce_rfy_minus_1_total_revenue: {eur: 300, usd: 600},
            nmce_rfy_minus_2_total_revenue: {eur: 300, usd: 300},
        });
        expect(sliceKey(out.average_total_revenue, "EUR")).toBeCloseTo(300); // (300+300+300)/3
        expect(sliceKey(out.average_total_revenue, "USD")).toBeCloseTo(600); // (900+600+300)/3
    });

    it("accepts a bare number as the EUR amount", () => {
        const out = nmceOutFor({
            nmce_rfy_total_revenue: 600,
            nmce_rfy_minus_1_total_revenue: 300,
            nmce_rfy_minus_2_total_revenue: 0,
        });
        expect(sliceKey(out.average_total_revenue, "EUR")).toBeCloseTo(300); // (600+300+0)/3
    });

    it("drops a currency missing from any year (intersection); EUR always survives", () => {
        const out = nmceOutFor({
            nmce_rfy_total_revenue: {eur: 300, usd: 900},
            nmce_rfy_minus_1_total_revenue: {eur: 300, usd: 600},
            nmce_rfy_minus_2_total_revenue: {eur: 300}, // no USD this year
        });
        expect(sliceKey(out.average_total_revenue, "EUR")).toBeCloseTo(300);
        expect(sliceKey(out.average_total_revenue, "USD")).toBe(0); // dropped by intersection
    });
});
