// Specs import the engine's modules directly, not its entry point: install the solver the Node
// entry point would (the CUDA-compiled binary; CPU path when no GPU is present).
import {setDefaultDetentionSolver} from "../src/detention/solver.ts";
import {createNativeDetentionSolver} from "../src/detention/native-solver.ts";

setDefaultDetentionSolver(createNativeDetentionSolver());
