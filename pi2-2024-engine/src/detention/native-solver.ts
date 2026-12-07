import {spawn} from "node:child_process";
import {once} from "node:events";
import type {Matrix} from "mathjs";
import {nativeBinaryPath} from "@algonomia/detention-matrix/native";
import {logger} from "../logger.ts";
import {adjacentMatrixToCsvLines, DetentionMatrixCsvParser} from "./csv.ts";
import type {DetentionMatrixSolver} from "./solver.ts";

export interface NativeDetentionSolverOptions {
    /** Defaults to $PI2_DETENTION_BINARY, then to the binary built in @algonomia/detention-matrix. */
    binaryPath?: string;
}

/**
 * Runs the CUDA-compiled detention-matrix binary: A on stdin, D on stdout, no files. The binary uses
 * the GPU when one is present at run time, otherwise its CPU path; it reports which on stderr, which
 * goes to the logger.
 */
export function createNativeDetentionSolver(options: NativeDetentionSolverOptions = {}): DetentionMatrixSolver {
    const binaryPath = options.binaryPath ?? process.env.PI2_DETENTION_BINARY ?? nativeBinaryPath;
    return {
        async solve(adjacentMatrix: Matrix): Promise<Matrix> {
            // First access to A, as in the former file-based code: a missing A fails with the same error.
            const n = adjacentMatrix.size()[0];
            const child = spawn(binaryPath, [String(n)], {stdio: ['pipe', 'pipe', 'pipe']});
            const parser = new DetentionMatrixCsvParser();
            const stderr: string[] = [];
            child.stdout.setEncoding('utf8').on('data', chunk => parser.push(chunk));
            child.stderr.setEncoding('utf8').on('data', chunk => stderr.push(chunk));
            // A write error (the binary exiting early) surfaces through the exit code below.
            child.stdin.on('error', () => {
                // nothing to do here: the exit code below reports the failure
            });
            const exited = new Promise<number | null>((resolve, reject) => {
                child.on('error', reject);
                child.on('close', resolve);
            });
            try {
                // Stream A row by row, waiting when the pipe is full: no copy of the whole text in memory.
                for (const line of adjacentMatrixToCsvLines(adjacentMatrix)) {
                    if (!child.stdin.write(line)) {
                        await once(child.stdin, 'drain');
                    }
                }
                child.stdin.end();
            } catch (e) {
                child.kill();
                throw e;
            }
            const code = await exited;
            const messages = stderr.join('').trim();
            if (code !== 0) {
                throw new Error(`detention-matrix exited with code ${code}: ${messages}`);
            }
            messages.split('\n').filter(Boolean).forEach(message => logger.info(`detention-matrix: ${message}`));
            return parser.end();
        },
    };
}
