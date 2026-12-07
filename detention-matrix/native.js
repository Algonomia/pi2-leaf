import {fileURLToPath} from 'node:url';

/** Absolute path of the CUDA binary built into dist/cuda (`npm run build:cuda`). */
export const nativeBinaryPath = fileURLToPath(new URL('./dist/cuda/detention-matrix', import.meta.url));
