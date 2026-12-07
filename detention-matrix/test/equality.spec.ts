// The native binary (CPU path here: no GPU in CI) and the wasm build must reproduce, byte for byte,
// the output of the binary production runs (test/reference/cases/*/d.csv, generated once from it).
// The GPU path is checked separately at build time: build-tools/check-device-code.sh.
import {spawn} from 'node:child_process';
import {existsSync, readdirSync, readFileSync} from 'node:fs';
import {describe, expect, it} from 'vitest';
import {nativeBinaryPath as builtBinaryPath} from '../native.js';
import {detentionCsv} from '../wasm.js';

// PI2_DETENTION_BINARY tests another build of the binary (the engine's solver reads the same variable).
const nativeBinaryPath = process.env.PI2_DETENTION_BINARY ?? builtBinaryPath;
const casesDir = new URL('./reference/cases/', import.meta.url);
const cases = readdirSync(casesDir).sort().map(name => {
    const a = readFileSync(new URL(`${name}/a.csv`, casesDir), 'utf8');
    return {name, a, d: readFileSync(new URL(`${name}/d.csv`, casesDir), 'utf8'), n: a.split('\n').length - 1};
});

function runNative(a: string, n: number): Promise<{stdout: string, stderr: string, code: number | null}> {
    return new Promise((resolve, reject) => {
        const child = spawn(nativeBinaryPath, [String(n)]);
        let stdout = '';
        let stderr = '';
        child.stdout.setEncoding('utf8').on('data', chunk => stdout += chunk);
        child.stderr.setEncoding('utf8').on('data', chunk => stderr += chunk);
        child.on('error', reject);
        child.on('close', code => resolve({stdout, stderr, code}));
        child.stdin.end(a);
    });
}

describe('native binary', () => {
    it('is built', () => {
        expect(existsSync(nativeBinaryPath), 'run `npm run build:cuda` first').toBe(true);
    });

    it.each(cases)('$name: same output as production', async ({a, d, n}) => {
        const {stdout, stderr, code} = await runNative(a, n);
        expect(code).toBe(0);
        expect(stderr).toContain('Launching CPU Algo');
        expect(stdout).toBe(d);
    });

    it('rejects a missing or invalid size', async () => {
        expect((await runNative('', 0)).code).not.toBe(0);
    });
});

describe('wasm build', () => {
    it.each(cases)('$name: same output as production', async ({a, d, n}) => {
        expect(await detentionCsv(a, n)).toBe(d);
    });
});
