import {describe, it, expect} from "vitest";
import {
    evaluateFreeDurationElection,
    evaluatePluriannualElection,
    getRevocationYear,
    isPluriannualElectionActive,
} from "./elections.ts";
import {PluriannualElectionDuration} from "./elections.interface.ts";

const FIVE_YEARS = PluriannualElectionDuration.FIVE_YEARS;

describe("Pluriannual election helpers", function () {

    describe("getRevocationYear", function () {
        it("uses the explicit revocationYear when provided", function () {
            expect(getRevocationYear({electionYear: 2024, revocationYear: 2027}, FIVE_YEARS)).toEqual(2027);
        });

        it("defaults to electionYear + duration when revocationYear is omitted", function () {
            expect(getRevocationYear({electionYear: 2024}, FIVE_YEARS)).toEqual(2029);
        });
    });

    describe("isPluriannualElectionActive — fixed 5-year term", function () {
        const election = {electionYear: 2024}; // implicit revocation 2029

        it("is inactive before the election year", function () {
            expect(isPluriannualElectionActive(election, 2023, FIVE_YEARS)).toBe(false);
        });

        it("is active on the election year (range start)", function () {
            expect(isPluriannualElectionActive(election, 2024, FIVE_YEARS)).toBe(true);
        });

        it("is active within the range", function () {
            expect(isPluriannualElectionActive(election, 2027, FIVE_YEARS)).toBe(true);
        });

        it("is active on the revocation year (range end)", function () {
            expect(isPluriannualElectionActive(election, 2029, FIVE_YEARS)).toBe(true);
        });

        it("is inactive after the revocation year", function () {
            expect(isPluriannualElectionActive(election, 2030, FIVE_YEARS)).toBe(false);
        });

        it("honours an explicit revocationYear over the default duration", function () {
            expect(isPluriannualElectionActive({electionYear: 2024, revocationYear: 2025}, 2027, FIVE_YEARS)).toBe(false);
        });
    });

    describe("free-duration election", function () {
        it("stays active indefinitely when no revocationYear is provided", function () {
            expect(evaluateFreeDurationElection({electionYear: 2024}, 9999).applies_for_current_year).toBe(true);
        });

        it("is still inactive before the election year", function () {
            expect(evaluateFreeDurationElection({electionYear: 2024}, 2023).applies_for_current_year).toBe(false);
        });

        it("respects an explicit revocationYear when set", function () {
            expect(evaluateFreeDurationElection({electionYear: 2024, revocationYear: 2026}, 2027).applies_for_current_year).toBe(false);
        });
    });

    describe("evaluatePluriannualElection", function () {
        it("echoes the input and adds the computed applies_for_current_year flag", function () {
            const out = evaluatePluriannualElection({electionYear: 2024, revocationYear: 2028}, 2025, FIVE_YEARS);
            expect(out).toEqual({electionYear: 2024, revocationYear: 2028, applies_for_current_year: true});
        });
    });

});
