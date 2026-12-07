# syntax=docker/dockerfile:1
# Builds dist/local (Node) or dist/wasm (experimental bundle) without a local toolchain.
# Build context: the repository root (the engine depends on ../detention-matrix and
# ../submodules/ts-shared). build-tools/docker-dist.sh wraps:
#   npm --prefix submodules/ts-shared run build
#   docker build --build-context ts-shared-dist=submodules/ts-shared/dist \
#       -f pi2-2024-engine/Dockerfile --target dist-local --output type=local,dest=pi2-2024-engine/dist .

# Experimental only: detention-matrix compiled to WebAssembly (its own build script).
FROM emscripten/emsdk:4.0.10 AS detention-wasm
WORKDIR /src/detention-matrix
COPY detention-matrix/build-tools/build-wasm.sh build-tools/
COPY detention-matrix/src/ src/
RUN sh build-tools/build-wasm.sh

FROM node:24-slim AS ts-shared
WORKDIR /src/submodules/ts-shared
COPY submodules/ts-shared/package.json submodules/ts-shared/package-lock.json ./
RUN npm ci --ignore-scripts --no-audit --no-fund
COPY --from=ts-shared-dist . dist/

FROM node:24-slim AS base
WORKDIR /src
COPY --from=ts-shared /src/submodules/ts-shared submodules/ts-shared
COPY detention-matrix/package.json detention-matrix/native.js detention-matrix/native.d.ts detention-matrix/wasm.js detention-matrix/wasm.d.ts detention-matrix/
WORKDIR /src/pi2-2024-engine
COPY pi2-2024-engine/package.json pi2-2024-engine/package-lock.json ./
RUN npm ci --ignore-scripts --no-audit --no-fund
COPY pi2-2024-engine/tsconfig.json pi2-2024-engine/tsconfig.build.json ./
COPY pi2-2024-engine/build-tools/ build-tools/
COPY pi2-2024-engine/src/ src/

FROM base AS build-local
RUN sh build-tools/build-local.sh

FROM base AS build-wasm
COPY --from=detention-wasm /src/detention-matrix/dist/wasm /src/detention-matrix/dist/wasm
RUN sh build-tools/build-wasm.sh

FROM scratch AS dist-local
COPY --from=build-local /src/pi2-2024-engine/dist/local /local

FROM scratch AS dist-wasm
COPY --from=build-wasm /src/pi2-2024-engine/dist/wasm /wasm
