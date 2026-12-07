# syntax=docker/dockerfile:1
# Builds dist/cuda (production binary) or dist/wasm (experimental) without a local toolchain:
#   docker build --target dist-cuda --output type=local,dest=dist .
#   docker build --target dist-wasm --output type=local,dest=dist .
# (build-tools/docker-dist.sh wraps these.)

# CUDA 11.5 + CMake defaults reproduce the device code of the binary production runs.
FROM nvidia/cuda:11.5.2-devel-ubuntu20.04 AS cuda
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends cmake \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY CMakeLists.txt ./
COPY build-tools/build-cuda.sh build-tools/check-device-code.sh build-tools/
COPY src/main.cu src/
RUN sh build-tools/build-cuda.sh
# Fails the build if the GPU code (PTX or SASS) differs from production's.
COPY test/reference/production.ptx test/reference/production.sass test/reference/
RUN sh build-tools/check-device-code.sh dist/cuda/detention-matrix

FROM emscripten/emsdk:4.0.10 AS wasm
WORKDIR /src
COPY build-tools/build-wasm.sh build-tools/
COPY src/ src/
RUN sh build-tools/build-wasm.sh

FROM scratch AS dist-cuda
COPY --from=cuda /src/dist/cuda /cuda

FROM scratch AS dist-wasm
COPY --from=wasm /src/dist/wasm /wasm
