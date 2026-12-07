#!/bin/sh
# Experimental WebAssembly build (CPU only). Needs Emscripten (the Dockerfile's wasm stage provides it).
# -ffp-contract=off keeps every multiply and add separate, as in the native CPU path.
set -eu
cd "$(dirname "$0")/.."
mkdir -p dist/wasm
em++ -O3 -ffp-contract=off src/wasm.cpp \
    -sMODULARIZE=1 -sEXPORT_ES6=1 -sEXPORT_NAME=createDetentionMatrix \
    -sENVIRONMENT=web,worker,node -sALLOW_MEMORY_GROWTH=1 \
    -sEXPORTED_FUNCTIONS=_detention_csv,_free \
    -sEXPORTED_RUNTIME_METHODS=stringToNewUTF8,UTF8ToString \
    -o dist/wasm/detention-matrix.mjs
