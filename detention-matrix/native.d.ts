/**
 * Absolute path of the CUDA binary built into dist/cuda (`npm run build:cuda`).
 * Usage: `detention-matrix <n>`, the n×n matrix A as CSV on stdin, D as CSV on stdout.
 * It uses the GPU when one is present at run time, otherwise its CPU path.
 */
export declare const nativeBinaryPath: string;
