#!/bin/sh
# usage: check-device-code.sh <binary>
# Compares the binary's GPU code (PTX and SASS) with the dumps of the binary production runs
# (test/reference/production.{ptx,sass}). Needs cuobjdump (CUDA toolkit). The GPU path can't be
# run without a GPU; identical device code is how it is proven unchanged.
set -eu
BINARY="$(realpath "$1")"
cd "$(dirname "$0")/.."
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
(cd "$WORK" && cuobjdump -all -xptx all "$BINARY" >/dev/null && cat ./*.ptx > ptx)
cuobjdump -sass "$BINARY" | grep -v '^\s*Fatbin\|^\s*=\|^\s*arch\|^\s*code\|^\s*host\|^\s*identifier' > "$WORK/sass"
if cmp -s test/reference/production.ptx "$WORK/ptx" && cmp -s test/reference/production.sass "$WORK/sass"; then
    echo "device code identical to production"
else
    echo "device code differs from production (test/reference/production.{ptx,sass})" >&2
    exit 1
fi
