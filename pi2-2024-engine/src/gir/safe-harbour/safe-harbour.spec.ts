import {describe, it, expect} from "vitest";
import {SafeHarbour} from "./safe-harbour.ts";
import type {Scope} from "../scope/scope.ts";
import {type Election, type Entity, type SubPerimeter, SubPerimeterType, TypeofSubGroup} from "../scope/scope.interface.ts";
import {type DeMinimisSimplifiedAmounts, DeMinimisBasis, SafeHarbourGIRType} from "./safe-harbour.interface.ts";
import {eur} from "../utils/money.ts";

// Minimal fake Scope exposing only the surface SafeHarbour touches: entityList,
// mainUPEs, elections and getSubPerimeterJurisdictionEntities. A single MAIN
// subperimeter holds one jurisdiction ("FR") whose lone entity (E1) passes the
// CbCR de minimis test (revenue < 10M, PBT < 1M).
function makeSafeHarbour(election?: Partial<Election>): {safeHarbour: SafeHarbour, e1: Entity} {
    const e1 = {entity_id: "E1", tax_jurisdiction: "FR"} as unknown as Entity;
    const mainSubPerimeter: SubPerimeter = {
        sub_perimeter_id: "MAIN",
        sub_perimeter_type: SubPerimeterType.MAIN,
        perimeter_pe: "E1",
        typeof_sub_group: TypeofSubGroup["GIR1101 - Constituent Entities"],
    };
    const subPerimeterJurisdictionEntities = new Map<SubPerimeter, Map<string, Entity[]>>([
        [mainSubPerimeter, new Map<string, Entity[]>([["FR", [e1]]])],
    ]);

    const elections: Election[] = election ? [{tax_jurisdiction: "FR", ...election}] : [];
    const scope = {
        entityList: [e1],
        mainUPEs: [e1],
        elections,
        getSubPerimeterJurisdictionEntities: async () => subPerimeterJurisdictionEntities,
    } as unknown as Scope;

    const safeHarbour = new SafeHarbour(
        {pi2_safe_harbour_entries: [{entity_id: "E1", total_revenue: 5_000_000, PBT: 500_000}]},
        scope,
        2024,
    );
    return {safeHarbour, e1};
}

const FR_SHR_ID = "MAIN_${FR}";

describe("SafeHarbour — Article 8.2 CbCR safe-harbour choice (82_safe_harbour_choice)", () => {

    it("applies the CbCR safe harbour when the jurisdiction has no election", async () => {
        const shr = (await makeSafeHarbour().safeHarbour.getSubPerimeterSHRById()).get(FR_SHR_ID)!;
        expect(shr.is_CBCRDeMinimis).toBe(true);
        expect(shr.is_SHR).toBe(true);
        expect(shr.safe_harbour).toContain(SafeHarbourGIRType["GIR1203 - Transitional CbCR Safe Harbour – De minimis test"]);
    });

    it("applies the CbCR safe harbour when the choice is explicitly true", async () => {
        const shr = (await makeSafeHarbour({"82_safe_harbour_choice": true}).safeHarbour.getSubPerimeterSHRById()).get(FR_SHR_ID)!;
        expect(shr.is_SHR).toBe(true);
        expect(shr.safe_harbour).toContain(SafeHarbourGIRType["GIR1203 - Transitional CbCR Safe Harbour – De minimis test"]);
    });

    it("suppresses the CbCR safe harbour when the choice is false, even though the test passes", async () => {
        const shr = (await makeSafeHarbour({"82_safe_harbour_choice": false}).safeHarbour.getSubPerimeterSHRById()).get(FR_SHR_ID)!;
        // The underlying test result is still reported...
        expect(shr.is_CBCRDeMinimis).toBe(true);
        // ...but the safe harbour is not applied for the jurisdiction.
        expect(shr.is_SHR).toBe(false);
        expect(shr.safe_harbour).not.toContain(SafeHarbourGIRType["GIR1203 - Transitional CbCR Safe Harbour – De minimis test"]);
        expect(shr.safe_harbour).toHaveLength(0);
    });
});

describe("SafeHarbour — De minimis Exclusion tag (GIR1201)", () => {

    it("tags the SHR record GIR1201 when its entities are de-minimis-excluded", async () => {
        const {safeHarbour, e1} = makeSafeHarbour();
        safeHarbour.setDeMinimisExcludedProvider(async () => [e1]);
        const shr = (await safeHarbour.getSubPerimeterSHRById()).get(FR_SHR_ID)!;
        expect(shr.safe_harbour).toContain(SafeHarbourGIRType["GIR1201 - De minimis Exclusion"]);
    });

    it("does not tag GIR1201 when no entity is de-minimis-excluded", async () => {
        const {safeHarbour} = makeSafeHarbour();
        safeHarbour.setDeMinimisExcludedProvider(async () => []);
        const shr = (await safeHarbour.getSubPerimeterSHRById()).get(FR_SHR_ID)!;
        expect(shr.safe_harbour).not.toContain(SafeHarbourGIRType["GIR1201 - De minimis Exclusion"]);
    });

    it("does not tag GIR1201 when no provider is registered", async () => {
        const shr = (await makeSafeHarbour().safeHarbour.getSubPerimeterSHRById()).get(FR_SHR_ID)!;
        expect(shr.safe_harbour).not.toContain(SafeHarbourGIRType["GIR1201 - De minimis Exclusion"]);
    });
});

describe("SafeHarbour — de minimis simplified figures aggregated to SHR level", () => {

    const amountsFor = (overrides: Partial<DeMinimisSimplifiedAmounts>): DeMinimisSimplifiedAmounts => ({
        total_revenues_year_n: 0, globe_revenue_year_n: 0, net_globe_income_year_n: 0, FANIL_year_n: 0,
        total_revenues_year_n_minus_1: 0, globe_revenue_year_n_minus_1: 0, net_globe_income_year_n_minus_1: 0, FANIL_year_n_minus_1: 0,
        total_revenues_year_n_minus_2: 0, globe_revenue_year_n_minus_2: 0, net_globe_income_year_n_minus_2: 0, FANIL_year_n_minus_2: 0,
        ...overrides,
    });

    it("sums each per-year figure across the sub-perimeter's entities", async () => {
        const {safeHarbour, e1} = makeSafeHarbour();
        safeHarbour.setDeMinimisSimplifiedProvider(() => new Map([[e1, amountsFor({
            globe_revenue_year_n: 8_000_000,
            net_globe_income_year_n: 700_000,
            globe_revenue_year_n_minus_1: 6_000_000,
        })]]));
        const shr = (await safeHarbour.getSubPerimeterSHRById()).get(FR_SHR_ID)!;
        expect(eur(shr.globe_revenue_year_n)).toBeCloseTo(8_000_000);
        expect(eur(shr.net_globe_income_year_n)).toBeCloseTo(700_000);
        expect(eur(shr.globe_revenue_year_n_minus_1)).toBeCloseTo(6_000_000);
    });

    it("reports the GIR2901 (De minimis election) basis by default", async () => {
        const {safeHarbour, e1} = makeSafeHarbour();
        safeHarbour.setDeMinimisSimplifiedProvider(() => new Map([[e1, amountsFor({})]]));
        const shr = (await safeHarbour.getSubPerimeterSHRById()).get(FR_SHR_ID)!;
        expect(shr.deminimis_basis).toBe(DeMinimisBasis["GIR2901 - De minimis election"]);
    });

    it("reports the GIR2902 (Simplified Calculation for NMCE) basis when every entity is an NMCE", async () => {
        const {safeHarbour, e1} = makeSafeHarbour();
        (e1 as any).is_nmce = true;
        safeHarbour.setDeMinimisSimplifiedProvider(() => new Map([[e1, amountsFor({})]]));
        const shr = (await safeHarbour.getSubPerimeterSHRById()).get(FR_SHR_ID)!;
        expect(shr.deminimis_basis).toBe(
            DeMinimisBasis["GIR2902 - Simplified Calculation for Non-material Constituent Entities"]);
    });

    it("falls back to zero figures when no provider is registered", async () => {
        const shr = (await makeSafeHarbour().safeHarbour.getSubPerimeterSHRById()).get(FR_SHR_ID)!;
        expect(eur(shr.globe_revenue_year_n)).toBe(0);
        // No simplified figures => the de minimis test cannot pass => no basis is reported.
        expect(shr.deminimis_basis).toBeUndefined();
    });

    it("reports no basis when the jurisdiction fails the de minimis test", async () => {
        const {safeHarbour, e1} = makeSafeHarbour();
        safeHarbour.setDeMinimisSimplifiedProvider(() => new Map([[e1, amountsFor({
            globe_revenue_year_n: 30_000_000,
        })]]));
        const shr = (await safeHarbour.getSubPerimeterSHRById()).get(FR_SHR_ID)!;
        expect(shr.deminimis_basis).toBeUndefined();
    });
});
