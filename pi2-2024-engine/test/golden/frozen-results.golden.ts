// Freeze gate for pi2-2024-engine: every entry point, on every input in inputs/, must give exactly
// the output the engine gave before it was frozen, byte for byte (errors included).
//   expected/sha256.json  SHA-256 of every output (all inputs)
//   expected/full/        the outputs themselves, for the smaller inputs, so a failure shows a diff
// Outputs are serialized as the HTTP layer sends them. Inputs are spec bodies and seeded synthetic
// groups (30, 150 and 600 entities): no customer data.
// The CPU path is checked here; the GPU path is checked at build time (detention-matrix's device code).
// Run with `npm run test:golden` (a few minutes: the 600-entity group dominates).
import {createHash} from "node:crypto";
import {existsSync, readdirSync, readFileSync} from "node:fs";
import {expect, it} from "vitest";
import {
    computeAll,
    computeAllElementaryCycles,
    computeBrokenChains,
    computeConsolidationMethodsFailedEntities,
    computeDetentionMatrix,
    computeDetentionsByUPE,
    computeExcludedEntities,
    computeMaxDegreeParentalityMatrix,
    computeOwnerships,
    computeTut,
    type Pi2Input,
    serializeDeep,
    setLogger,
} from "../../src/index.ts";

// [output name, entry point, serialized with serializeDeep like its HTTP route]
const ENTRY_POINTS: [string, (body: Pi2Input) => unknown, boolean][] = [
    ['getAll', computeAll, true],
    ['tut-getTut', computeTut, true],
    ['scope-broken', computeBrokenChains, false],
    ['scope-consoFail', computeConsolidationMethodsFailedEntities, false],
    ['scope-detentionMatrix', computeDetentionMatrix, false],
    ['scope-detentionByUPE', computeDetentionsByUPE, false],
    ['scope-allCycles', computeAllElementaryCycles, false],
    ['scope-maxDegreeParentalityMatrix', computeMaxDegreeParentalityMatrix, false],
    ['scope-ownershipOut', computeOwnerships, false],
    ['scope-excludedEntities', computeExcludedEntities, false],
];

const here = new URL('./', import.meta.url);
const fingerprints: Record<string, string> = JSON.parse(readFileSync(new URL('expected/sha256.json', here), 'utf8'));
const inputs = readdirSync(new URL('inputs/', here)).filter(file => file.endsWith('.json')).sort()
    .map(file => file.slice(0, -'.json'.length));

setLogger({info: () => undefined, warn: () => undefined, error: () => undefined});

async function output(compute: (body: Pi2Input) => unknown, body: Pi2Input, serialize: boolean): Promise<string> {
    try {
        const result = await compute(body);
        return JSON.stringify(serialize ? serializeDeep(result) : result);
    } catch (e) {
        return JSON.stringify({error: e instanceof Error ? e.message : String(e)});
    }
}

it('covers every input and entry point', () => {
    expect(Object.keys(fingerprints).sort()).toEqual(inputs.flatMap(input => ENTRY_POINTS.map(([name]) => `${input}/${name}`)).sort());
});

it.each(inputs)('%s', async input => {
    const body: Pi2Input = JSON.parse(readFileSync(new URL(`inputs/${input}.json`, here), 'utf8'));
    for (const [name, compute, serialize] of ENTRY_POINTS) {
        const actual = await output(compute, structuredClone(body), serialize);
        const full = new URL(`expected/full/${input}/${name}.json`, here);
        if (existsSync(full)) {
            expect(actual, `${input} ${name}`).toBe(readFileSync(full, 'utf8'));
        }
        expect(createHash('sha256').update(actual).digest('hex'), `${input} ${name}`).toBe(fingerprints[`${input}/${name}`]);
    }
});
