import type {Matrix} from "mathjs";

/**
 * Matrix.forEach with the index typed as it is at run time: the [row, column] pair (mathjs 11 types
 * it as a number). `skipZeros` is passed through to mathjs unchanged.
 */
export function forEachEntry(matrix: Matrix, callback: (value: number, index: [number, number]) => void, skipZeros?: boolean): void {
    const forEach = matrix.forEach as unknown as (this: Matrix, callback: (value: number, index: [number, number]) => void, skipZeros?: boolean) => void;
    if (skipZeros === undefined) {
        forEach.call(matrix, callback);
    } else {
        forEach.call(matrix, callback, skipZeros);
    }
}
