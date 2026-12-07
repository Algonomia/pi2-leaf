// The text exchanged with the detention-matrix programs. These two functions are the former
// Scope._writeAdjacentMatrix / _getDetentionMatrixFromOutputFile, kept operation for operation:
// the frozen results (and error messages) depend on this exact formatting and parsing.
import * as math from "mathjs";
import type {Matrix} from "mathjs";

/** One CSV line per row of A: 0 for zeros, otherwise fixed notation with 14 decimals. */
export function* adjacentMatrixToCsvLines(adjacentMatrix: Matrix): Generator<string> {
    for (let i = 0; i < adjacentMatrix.size()[0]; i++) {
        const row = math.row(adjacentMatrix, i);
        yield (row.toArray() as number[][])[0]
            .map(val => val === 0 ? 0 : math.format(val, {notation: 'fixed', precision: 14}))
            .join(',') + '\n';
    }
}

/**
 * Parses the D text (one line per row, `%20.15f` values) into a matrix as it arrives, line by line,
 * like the former readline loop: the whole text is never held in memory.
 */
export class DetentionMatrixCsvParser {
    private _detentionMatrix: Matrix | undefined;
    private _i = 0;
    private _pending = '';

    push(chunk: string): void {
        const lines = (this._pending + chunk).split('\n');
        this._pending = lines.pop()!;
        lines.forEach(line => this._line(line));
    }

    end(): Matrix {
        if (this._pending !== '') {
            this._line(this._pending);
            this._pending = '';
        }
        return this._detentionMatrix!;
    }

    private _line(line: string): void {
        if (!this._detentionMatrix) {
            this._detentionMatrix = (math.zeros(line.split(',').length) as Matrix)
        }
        line.split(',').forEach((val, j) => {
            this._detentionMatrix!.set([this._i, j], Number(val));
        });
        this._i++;
    }
}

export function detentionMatrixFromCsv(csv: string): Matrix {
    const parser = new DetentionMatrixCsvParser();
    parser.push(csv);
    return parser.end();
}
