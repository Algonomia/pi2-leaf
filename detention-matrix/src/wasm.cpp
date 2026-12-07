// WebAssembly entry point (experimental, CPU only).
// Compiles the same main.cu as plain C++: without nvcc, __CUDACC__ is undefined, so the GPU code
// is left out and run() always takes the CPU path. The text formats are the native binary's.
#define _GNU_SOURCE 1
#define DETENTION_MATRIX_NO_MAIN 1
#include "main.cu"

#include <emscripten/emscripten.h>

extern "C" {

// Returns the detention matrix of the n×n matrix given as CSV text, as CSV text, or NULL on
// failure. The caller frees the result with free().
EMSCRIPTEN_KEEPALIVE
char *detention_csv(const char *csv, int n)
{
    FILE *in = fmemopen(const_cast<char *>(csv), strlen(csv), "r");
    if (!in) {
        return NULL;
    }
    char *result = NULL;
    size_t size = 0;
    FILE *out = open_memstream(&result, &size);
    if (!out) {
        fclose(in);
        return NULL;
    }
    int status = run(in, out, n);  // run() closes `in`, as the native path closes stdin
    fclose(out);
    if (status != EXIT_SUCCESS) {
        free(result);
        return NULL;
    }
    return result;
}

}
