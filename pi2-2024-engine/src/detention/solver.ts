import type {Matrix} from "mathjs";

/** Computes the detention matrix D = diag(M)⁻¹·M·A, with M = (I − A)⁻¹, from the adjacency matrix A. */
export interface DetentionMatrixSolver {
    solve(adjacentMatrix: Matrix): Promise<Matrix>;
}

let defaultSolver: DetentionMatrixSolver | undefined;

/** Solver used by every Scope created without an explicit one. Each entry point sets its own. */
export function setDefaultDetentionSolver(solver: DetentionMatrixSolver): void {
    defaultSolver = solver;
}

export function getDefaultDetentionSolver(): DetentionMatrixSolver {
    if (!defaultSolver) {
        throw new Error("No detention-matrix solver configured: import the engine's entry point, or pass detentionSolver.");
    }
    return defaultSolver;
}
