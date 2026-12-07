import type {DetentionMatrixSolver} from "../detention/solver.ts";

export interface EngineOptions {
    /** Computes the detention matrix. Defaults to the solver set by the entry point (native or wasm). */
    detentionSolver?: DetentionMatrixSolver;
}
