# PI2

Pillar 2 (GloBE) computations.

| Project | What it is |
|---|---|
| [`detention-matrix/`](detention-matrix) | C++/CUDA program computing the detention matrix D = diag(M)⁻¹·M·A, with M = (I − A)⁻¹, from the direct-ownership matrix A. Uses the GPU when one is present at run time, otherwise its CPU path. An experimental WebAssembly build (CPU only, up to 1,000 entities) is also available. |
| [`pi2-2024-engine/`](pi2-2024-engine) | TypeScript library for the 2024 rules: GloBE Information Return (GIR) and Belgian QDMTT. Results are frozen: changes that alter them go to a later engine. |
| [`pi2-xml-pipelines/`](pi2-xml-pipelines) | TypeScript library of the Pillar Two XML pipelines (GIR OECD/FR/LI/LU/UK, Belgian QDMTT): generation from the source XML, XSD and Schematron checks, national submissions, audit projection. Runs in Node.js and in the browser. |
| [`submodules/ts-shared/`](submodules/ts-shared) | Shared TS library (rules engine, complex values) used by pi2-2024-engine (git submodule). |
| [`submodules/xml-core/`](submodules/xml-core) | XML engines, pipeline model and audit format used by pi2-xml-pipelines (git submodule). |

## Prerequisites

- Node.js 24 (see `.nvmrc`)
- Docker, to build without installing the native toolchains. Without Docker, the build scripts fall back to local toolchains: CUDA 11.5 and CMake for the native build, Emscripten for the WebAssembly build.

```bash
git clone --recursive <repository>
# or, in an existing clone:
git submodule update --init --recursive
```

Dependencies never run install scripts (`ignore-scripts=true` in each project's `.npmrc`), except in pi2-xml-pipelines, whose own install step prepares xml-core (see below).

## detention-matrix

```bash
cd detention-matrix
npm ci
npm run build:cuda   # dist/cuda/detention-matrix
npm run build:wasm   # dist/wasm/ (experimental)
npm test             # both builds against the reference outputs
```

The native program reads A as CSV on stdin and writes D as CSV on stdout: `dist/cuda/detention-matrix <n>`.

The CUDA build is checked against reference dumps of the production GPU code (`test/reference/`).

## pi2-2024-engine

```bash
cd submodules/ts-shared && npm ci --ignore-scripts && npm run build && cd -
cd pi2-2024-engine
npm ci
npm run build:local   # dist/local: Node, detention matrix from the native program
npm run build:wasm    # dist/wasm: experimental self-contained bundle (Node and browsers)
npm test              # needs detention-matrix/dist/cuda (see above)
npm run test:golden   # freeze gate: every output byte-identical to the frozen reference (a few minutes)
```

```ts
import {computeAll, serializeDeep} from "@algonomia/pi2-2024-engine";

const result = serializeDeep(await computeAll(body));  // body: the pi2_* input tables and the year
```

The `@algonomia/pi2-2024-engine/wasm` entry point exposes the same API, with the detention matrix computed by the WebAssembly build.

## pi2-xml-pipelines

```bash
cd pi2-xml-pipelines
npm install   # also updates submodules/xml-core, builds its dist and compiles the XSLT and Schematron assets
npm test
```

The dists are built with Docker, from `pi2-xml-pipelines`:

```bash
docker build --build-context xml-core=../submodules/xml-core \
    --build-context xml-core-types=../submodules/xml-core/dist/types \
    --target dist-all --output type=local,dest=dist .
```

`dist-browser` and `dist-node` build a single bundle. Details in [pi2-xml-pipelines/README.md](pi2-xml-pipelines/README.md).

## License

[AGPL-3.0-only](LICENSE).
