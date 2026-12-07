import createDetentionMatrix from './dist/wasm/detention-matrix.mjs';

let instance;
let messageHandler = () => {};

/** Receives the progress messages the native binary writes to stderr ("Launching CPU Algo", ...). Silent by default. */
export function onDetentionMessage(handler) {
    messageHandler = handler;
}

/** Same text contract as the native binary: A as CSV in, D as CSV out. CPU only, experimental. */
export async function detentionCsv(csv, n) {
    const module = await (instance ??= createDetentionMatrix({
        print: message => messageHandler(message),
        printErr: message => messageHandler(message),
    }));
    const input = module.stringToNewUTF8(csv);
    try {
        const output = module._detention_csv(input, n);
        if (output === 0) {
            throw new Error('detention-matrix (wasm) failed');
        }
        try {
            return module.UTF8ToString(output);
        } finally {
            module._free(output);
        }
    } finally {
        module._free(input);
    }
}
