// Experimental entry point (Node and browsers): the detention matrix is computed by the
// WebAssembly build of detention-matrix (CPU only, groups of up to 1,000 entities).
// Production uses the Node entry point (index.ts) and its CUDA-compiled binary.
import {setDefaultDetentionSolver} from "./detention/solver.ts";
import {createWasmDetentionSolver} from "./detention/wasm-solver.ts";

setDefaultDetentionSolver(createWasmDetentionSolver());

export * from "./api/index.ts";
export {serializeDeep} from "./gir/utils/money.ts";
export {setLogger, type Logger} from "./logger.ts";
export {type DetentionMatrixSolver, setDefaultDetentionSolver} from "./detention/solver.ts";
export {createWasmDetentionSolver, WASM_DETENTION_MAX_ENTITIES} from "./detention/wasm-solver.ts";
