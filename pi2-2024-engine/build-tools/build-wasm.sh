#!/bin/sh
# Experimental self-contained bundle (dist/wasm) for browsers and Node: the detention matrix comes
# from the WebAssembly build of detention-matrix (needs ../detention-matrix/dist/wasm).
set -eu
cd "$(dirname "$0")/.."
WASM=../detention-matrix/dist/wasm/detention-matrix.wasm
[ -f "$WASM" ] || { echo "missing $WASM: run 'npm run build:wasm' in detention-matrix" >&2; exit 1; }
rm -rf dist/wasm
# Emscripten's Node-only branch imports node built-ins at run time: keep them external.
npx esbuild src/wasm.ts --bundle --format=esm --platform=browser --target=es2024 \
    --external:module --external:node:* --outfile=dist/wasm/index.js
cp "$WASM" dist/wasm/
npx tsc -p tsconfig.build.json --emitDeclarationOnly --declarationMap false --outDir dist/wasm/types
