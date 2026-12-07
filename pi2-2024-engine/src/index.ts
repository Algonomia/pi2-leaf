// Node entry point: the detention matrix is computed by the CUDA-compiled binary
// (@algonomia/detention-matrix), which uses the GPU when one is present, otherwise its CPU path.
import {setDefaultDetentionSolver} from "./detention/solver.ts";
import {createNativeDetentionSolver} from "./detention/native-solver.ts";

setDefaultDetentionSolver(createNativeDetentionSolver());

export * from "./api/index.ts";
export {serializeDeep} from "./gir/utils/money.ts";
export {setLogger, type Logger} from "./logger.ts";
export {type DetentionMatrixSolver, setDefaultDetentionSolver} from "./detention/solver.ts";
export {createNativeDetentionSolver, type NativeDetentionSolverOptions} from "./detention/native-solver.ts";
