#!/bin/sh
# usage: build-tools/docker-dist.sh browser|node|all|assets
# Builds dist/<target> and dist/types (all: every target) inside Docker (no local toolchain needed), xml-core
# given as named build contexts, so Docker's layer cache only rebuilds what changed. `assets` compiles the
# Schematron rule sets and the stylesheets alone, into src/, from the same cached stages. Falls back to a
# local build when Docker is unavailable or the build fails.
case "$1" in browser|node|all|assets) ;; *) echo "usage: docker-dist.sh browser|node|all|assets" >&2; exit 2 ;; esac
PACKAGE="$(cd "$(dirname "$0")/.." && pwd)"
XML_CORE="$PACKAGE/../submodules/xml-core"

docker_ready() {
    command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1
}

if [ "$1" = assets ]; then
    if docker_ready; then
        DOCKER_BUILDKIT=1 docker build --build-context xml-core="$XML_CORE" \
            --target assets --output type=local,dest="$PACKAGE" "$PACKAGE" && exit 0
        echo "docker build failed, compiling locally" >&2
    else
        echo "docker unavailable, compiling locally" >&2
    fi
    cd "$PACKAGE" && exec npm run build:assets
fi

[ -f "$XML_CORE/dist/types/src/index.d.ts" ] || {
    echo "xml-core has no dist: run 'npm install'" >&2
    exit 1
}
case "$1" in
    all) rm -rf "$PACKAGE/dist/browser" "$PACKAGE/dist/node" "$PACKAGE/dist/types" ;;
    *) rm -rf "$PACKAGE/dist/$1" "$PACKAGE/dist/types" ;;
esac
if docker_ready; then
    DOCKER_BUILDKIT=1 docker build \
        --build-context xml-core="$XML_CORE" \
        --build-context xml-core-types="$XML_CORE/dist/types" \
        --target "dist-$1" --output type=local,dest="$PACKAGE/dist" "$PACKAGE" && exit 0
    echo "docker build failed, building locally" >&2
else
    echo "docker unavailable, building locally" >&2
fi
set -e
cd "$PACKAGE"
npm run build:assets
npm run build:types
case "$1" in
    all) npm run build:_browser && npm run build:_node ;;
    *) npm run "build:_$1" ;;
esac
