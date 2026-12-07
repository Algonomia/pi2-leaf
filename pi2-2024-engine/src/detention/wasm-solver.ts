import type {Matrix} from "mathjs";
import {detentionCsv, onDetentionMessage} from "@algonomia/detention-matrix/wasm";
import {logger} from "../logger.ts";
import {adjacentMatrixToCsvLines, detentionMatrixFromCsv} from "./csv.ts";
import type {DetentionMatrixSolver} from "./solver.ts";

/** Largest group the experimental wasm build accepts. */
export const WASM_DETENTION_MAX_ENTITIES = 1000;

/**
 * Experimental: the detention-matrix CPU path compiled to WebAssembly (Node and browsers). Same
 * text formats as the native binary, so the same results as its CPU path; never used in production.
 */
export function createWasmDetentionSolver(): DetentionMatrixSolver {
    // Same routing as the native solver's stderr.
    onDetentionMessage(message => logger.info(`detention-matrix: ${message}`));
    return {
        async solve(adjacentMatrix: Matrix): Promise<Matrix> {
            const n = adjacentMatrix.size()[0];
            if (n > WASM_DETENTION_MAX_ENTITIES) {
                throw new Error(`The WASM detention-matrix build is experimental and limited to ${WASM_DETENTION_MAX_ENTITIES.toLocaleString('en-US')} entities (this group has ${n.toLocaleString('en-US')}). For larger groups, use the native build in a local environment.`);
            }
            const csv = [...adjacentMatrixToCsvLines(adjacentMatrix)].join('');
            return detentionMatrixFromCsv(await detentionCsv(csv, n));
        },
    };
}
