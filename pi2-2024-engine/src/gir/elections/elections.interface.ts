// Pluriannual election: active for every year in [electionYear, revocationYear].
export interface PluriannualElection {
    electionYear: number,
    revocationYear?: number,
}

export interface PluriannualElectionOut extends PluriannualElection {
    applies_for_current_year: boolean,
}

// Default duration (years) when revocationYear is omitted.
export enum PluriannualElectionDuration {
    'FIVE_YEARS' = 5,
}
export const FREE_DURATION = Infinity;
