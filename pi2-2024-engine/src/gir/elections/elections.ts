import {FREE_DURATION, type PluriannualElection, type PluriannualElectionOut} from "./elections.interface.ts";

// Helpers for pluriannual (multi-year) jurisdiction elections.

export function getRevocationYear(election: PluriannualElection, defaultDurationYears: number): number {
    return election.revocationYear ?? election.electionYear + defaultDurationYears;
}

export function isPluriannualElectionActive(
    election: PluriannualElection,
    year: number,
    defaultDurationYears: number,
): boolean {
    return year >= election.electionYear && year <= getRevocationYear(election, defaultDurationYears);
}

// Output form of a pluriannual election, with the computed applies_for_current_year flag.
export function evaluatePluriannualElection(
    election: PluriannualElection,
    year: number,
    defaultDurationYears: number,
): PluriannualElectionOut {
    return {
        ...election,
        applies_for_current_year: isPluriannualElectionActive(election, year, defaultDurationYears),
    };
}

// Free-duration election: revocationYear defaults to +Infinity.
export function evaluateFreeDurationElection(election: PluriannualElection, year: number): PluriannualElectionOut {
    return evaluatePluriannualElection(election, year, FREE_DURATION);
}
