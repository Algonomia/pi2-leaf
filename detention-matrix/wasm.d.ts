/**
 * Detention matrix of the n×n matrix given as CSV text, returned as CSV text, with the same
 * formats as the native binary. Experimental: CPU only, runs in Node and browsers.
 */
export declare function detentionCsv(csv: string, n: number): Promise<string>;

/** Receives the progress messages the native binary writes to stderr ("Launching CPU Algo", ...). Silent by default. */
export declare function onDetentionMessage(handler: (message: string) => void): void;
