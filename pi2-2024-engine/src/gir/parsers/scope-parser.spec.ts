import {describe, it, expect} from "vitest";
import {scopeParser} from "./scope-parser.ts";

// Minimal scope input: the parser only needs the three top-level arrays.
const baseBody = {
    pi2_group_entity_characteristics: [
        {entity_id: "E1", tax_jurisdiction: "FR", is_group_entity: true, group_entity_base_type: ["Standard legal entity"], consolidation_method: "FULL", "151_special_activity": "None"},
    ],
    pi2_ownership_interests: [],
};

describe("scopeParser — jurisdiction-level election inputs", () => {

    it("parses the QIIR / QUTPR / QDMTT and SBIE/currency jurisdiction inputs", () => {
        const parsed = scopeParser({
            ...baseBody,
            pi2_jurisdiction_elections: [{
                tax_jurisdiction: "FR",
                has_QIIR_other_jurisdictions: true,
                has_QIIR_all_jurisdictions: false,
                has_QUTPR: true,
                has_QDMTT: true,
                auto_QDMTT: false,
                negative_offset_on_SBIE_rates: 2,
                local_currency_iso3: "usd",
                local_currency_election_entry_year: 2025,
            }],
        } as any);

        const fr = parsed.pi2_jurisdiction_elections![0];
        expect(fr.has_QIIR_other_jurisdictions).toBe(true);
        expect(fr.has_QIIR_all_jurisdictions).toBe(false);
        expect(fr.has_QUTPR).toBe(true);
        expect(fr.has_QDMTT).toBe(true);
        expect(fr.auto_QDMTT).toBe(false);
        expect(fr.negative_offset_on_SBIE_rates).toBe(2);
        expect(fr.local_currency_iso3).toBe("USD"); // normalized to upper case
        expect(fr.local_currency_election_entry_year).toBe(2025);
    });

    it("leaves the new inputs undefined when absent", () => {
        const parsed = scopeParser({
            ...baseBody,
            pi2_jurisdiction_elections: [{tax_jurisdiction: "FR"}],
        } as any);

        const fr = parsed.pi2_jurisdiction_elections![0];
        expect(fr.has_QDMTT).toBeUndefined();
        expect(fr.local_currency_iso3).toBeUndefined();
        expect(fr.negative_offset_on_SBIE_rates).toBeUndefined();
        expect(fr.local_currency_election_entry_year).toBeUndefined();
    });

    it("coerces stringified booleans/numbers like the rest of the parser", () => {
        const parsed = scopeParser({
            ...baseBody,
            pi2_jurisdiction_elections: [{
                tax_jurisdiction: "FR",
                has_QDMTT: "true",
                negative_offset_on_SBIE_rates: "3",
                local_currency_election_entry_year: "2026",
            }],
        } as any);

        const fr = parsed.pi2_jurisdiction_elections![0];
        expect(fr.has_QDMTT).toBe(true);
        expect(fr.negative_offset_on_SBIE_rates).toBe(3);
        expect(fr.local_currency_election_entry_year).toBe(2026);
    });
});

describe("scopeParser — enum inputs", () => {
    const parseEntity = (overrides: {[key: string]: any}) => scopeParser({
        ...baseBody,
        pi2_group_entity_characteristics: [{...baseBody.pi2_group_entity_characteristics[0], ...overrides}],
    } as any).pi2_group_entity_characteristics[0];

    it("rejects a 151_special_activity that is not a SpecialActivity member", () => {
        for (const value of ["No", "none", "", null]) {
            expect(() => parseEntity({"151_special_activity": value}))
                .toThrow(`Wrong value for key "151_special_activity": ${JSON.stringify(value)} is not one of "None", "GIR1001 - Governmental Entity", "GIR1001"`);
        }
    });

    it("accepts a SpecialActivity value or name unchanged, and defaults to None when absent", () => {
        expect(parseEntity({"151_special_activity": "GIR1001"})["151_special_activity"]).toBe("GIR1001");
        expect(parseEntity({"151_special_activity": "GIR1001 - Governmental Entity"})["151_special_activity"]).toBe("GIR1001 - Governmental Entity");
        const {"151_special_activity": _, ...entityWithoutSpecialActivity} = baseBody.pi2_group_entity_characteristics[0];
        const parsed = scopeParser({...baseBody, pi2_group_entity_characteristics: [entityWithoutSpecialActivity]} as any);
        expect(parsed.pi2_group_entity_characteristics[0]["151_special_activity"]).toBe("None");
    });

    it("rejects an unknown consolidation_method", () => {
        expect(() => parseEntity({consolidation_method: "Full"})).toThrow('Wrong value for key "consolidation_method": "Full"');
    });

    it("validates each group_entity_base_type entry and names the real key", () => {
        expect(parseEntity({group_entity_base_type: "Permanent Establishment"}).group_entity_base_type).toEqual(["Permanent Establishment"]);
        expect(() => parseEntity({group_entity_base_type: ["Standard legal entity", "Legal Entity"]}))
            .toThrow('Wrong value for key "group_entity_base_type": "Legal Entity"');
    });
});
