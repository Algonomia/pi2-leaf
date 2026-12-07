// Where the engine's messages go. Defaults to the console; replace it with setLogger().
// Process-wide: the engine has no per-call logging context.
export interface Logger {
    info(message: string): void;
    warn(message: string): void;
    error(error: unknown): void;
}

const consoleLogger: Logger = {
    info: message => console.log(message),
    warn: message => console.warn(message),
    error: error => console.error(error),
};

let current: Logger = consoleLogger;

export const logger: Logger = {
    info: message => current.info(message),
    warn: message => current.warn(message),
    error: error => current.error(error),
};

export function setLogger(replacement: Partial<Logger>): void {
    current = {...consoleLogger, ...replacement};
}
