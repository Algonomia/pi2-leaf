#!/bin/sh
# usage: docker-dist.sh cuda|wasm
# Builds dist/<target> inside Docker (no local toolchain needed); falls back to a local build.
case "$1" in cuda|wasm) ;; *) echo "usage: docker-dist.sh cuda|wasm" >&2; exit 2 ;; esac
cd "$(dirname "$0")/.."
if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    rm -rf "dist/$1"
    DOCKER_BUILDKIT=1 docker build --target "dist-$1" --output type=local,dest=dist . && exit 0
    echo "docker build failed, building locally" >&2
else
    echo "docker unavailable, building locally" >&2
fi
sh "build-tools/build-$1.sh"
