cmake_minimum_required(VERSION 3.10)
project(DetentionMatrix CUDA)

# Compiler flags are kept as they were for the production build: the device code (PTX/SASS)
# must stay byte-identical to the binary production has been running (see test/).
set(CMAKE_CUDA_STANDARD 14)
set(CMAKE_CUDA_FLAGS "${CMAKE_CUDA_FLAGS} -Xcompiler -fopenmp")

add_executable(detention-matrix src/main.cu)

set_target_properties(detention-matrix PROPERTIES
        CUDA_SEPARABLE_COMPILATION ON)

target_link_libraries(detention-matrix rt dl gomp cublas)
