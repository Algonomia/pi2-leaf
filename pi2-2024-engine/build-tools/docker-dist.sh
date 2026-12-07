#!/bin/sh
# usage: docker-dist.sh local|wasm
# Builds dist/<target> inside Docker (no local toolchain needed); falls back to a local build.
case "$1" in local|wasm) ;; *) echo "usage: docker-dist.sh local|wasm" >&2; exit 2 ;; esac
ENGINE="$(cd "$(dirname "$0")/.." && pwd)"
if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    rm -rf "$ENGINE/dist/$1"
    # The build context is the repository root: the engine depends on ../detention-matrix and
    # ../submodules/ts-shared.
    # ts-shared builds its dist with its own Docker build; this build takes it as a build context.
    npm --prefix "$ENGINE/../submodules/ts-shared" run build \
        && DOCKER_BUILDKIT=1 docker build -f "$ENGINE/Dockerfile" --target "dist-$1" \
        --build-context ts-shared-dist="$ENGINE/../submodules/ts-shared/dist" \
        --output type=local,dest="$ENGINE/dist" "$ENGINE/.." && exit 0
    echo "docker build failed, building locally" >&2
else
    echo "docker unavailable, building locally" >&2
fi
sh "$ENGINE/build-tools/build-$1.sh"
