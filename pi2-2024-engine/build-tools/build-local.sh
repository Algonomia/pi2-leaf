#!/bin/sh
# Node build (dist/local): the detention matrix comes from the CUDA-compiled binary.
set -eu
cd "$(dirname "$0")/.."
rm -rf dist/local
npx tsc -p tsconfig.build.json
