import * as math from "mathjs";
import type {Matrix} from "mathjs";
import {describe, expect, it} from "vitest";
import {createNativeDetentionSolver} from "../src/detention/native-solver.ts";
import {createWasmDetentionSolver, WASM_DETENTION_MAX_ENTITIES} from "../src/detention/wasm-solver.ts";

// A chain E0 → E1 → … with 60% stakes, plus a 10% cross-holding back to E1 (a cycle to invert).
function chain(n: number): Matrix {
    const a = math.zeros(n, n) as Matrix;
    for (let i = 0; i + 1 < n; i++) {
        a.set([i, i + 1], 0.6);
    }
    if (n > 3) {
        a.set([n - 1, 1], 0.1);
    }
    return a;
}

describe("wasm detention solver (experimental)", () => {
    it("gives the native binary's result", async () => {
        const a = chain(40);
        const [wasm, native] = await Promise.all([createWasmDetentionSolver().solve(a), createNativeDetentionSolver().solve(a)]);
        expect(wasm.toArray()).toEqual(native.toArray());
    });

    it(`refuses groups over ${WASM_DETENTION_MAX_ENTITIES} entities`, async () => {
        await expect(createWasmDetentionSolver().solve(math.zeros(1001, 1001) as Matrix)).rejects.toThrow(
            "The WASM detention-matrix build is experimental and limited to 1,000 entities (this group has 1,001). For larger groups, use the native build in a local environment.");
    });
});
