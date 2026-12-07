import {describe, it, expect} from "vitest";
import {getElectionRules} from "./jurisdiction-rules.ts";
import {type Election, IDTypeRules} from "./scope.interface.ts";

const election = (over: Partial<Election>): Election => ({tax_jurisdiction: "FR", ...over});

describe("getElectionRules — jurisdiction charging-rule inputs → IDTypeRules", () => {

    it("maps each flag to its GIR code", () => {
        expect(getElectionRules(election({has_QIIR_other_jurisdictions: true}))).toEqual([IDTypeRules.GIR201]);
        expect(getElectionRules(election({has_QIIR_all_jurisdictions: true}))).toEqual([IDTypeRules.GIR202]);
        expect(getElectionRules(election({has_QUTPR: true}))).toEqual([IDTypeRules.GIR203]);
        expect(getElectionRules(election({has_QDMTT: true}))).toEqual([IDTypeRules.GIR204]);
    });

    it("emits every applicable rule when multiple flags are set, in canonical order", () => {
        expect(getElectionRules(election({
            has_QIIR_all_jurisdictions: true,
            has_QUTPR: true,
            has_QDMTT: true,
        }))).toEqual([IDTypeRules.GIR202, IDTypeRules.GIR203, IDTypeRules.GIR204]);
    });

    it("defaults to GIR205 when no charging-rule flag is set", () => {
        expect(getElectionRules(election({}))).toEqual([IDTypeRules.GIR205]);
        expect(getElectionRules(election({has_QDMTT: false, has_QUTPR: false}))).toEqual([IDTypeRules.GIR205]);
    });

    it("defaults to GIR205 for an undefined election", () => {
        expect(getElectionRules(undefined)).toEqual([IDTypeRules.GIR205]);
    });
});
