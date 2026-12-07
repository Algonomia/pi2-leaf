#!/bin/sh
# Production build: CUDA binary that picks the GPU or its CPU path at run time.
# Needs the CUDA 11.5 toolkit and CMake (the Dockerfile's cuda stage provides both).
set -eu
cd "$(dirname "$0")/.."
cmake -B build -S . -DCMAKE_BUILD_TYPE=Release
cmake --build build -- -j"$(nproc)"
mkdir -p dist/cuda
cp build/detention-matrix dist/cuda/detention-matrix
