/* Adapter around @algonomia/ts-shared: per-currency ops with undefined→0
 * coalescing, EUR scalar-collapse for boolean tests, and JSON IO helpers. */

import {
    Add,
    Subtract,
    Multiply,
    Divide,
    Sum,
    Min,
    Max,
    Opposite,
    ComplexNumberUtils,
    type TNumber,
    type IComplexNumber,
    type TNumberOnlyJson,
} from '@algonomia/ts-shared';

export type {TNumber, IComplexNumber, TNumberOnlyJson};

// A number, an IComplexNumber { value: { EUR, USD, ... } }, or undefined.
export type Money = TNumber;

// --- Value-producing arithmetic (per-currency) ------------------------------

// Coalesce absent operands to 0 (a plain 0 broadcasts across keys); the raw
// engine returns NaN/undefined otherwise.
const c = (x: Money): number | IComplexNumber => x ?? 0;

interface Op {operate(...numbers: Money[]): Money}
const binary = (op: Op) => (a: Money, b: Money): Money => op.operate(c(a), c(b));
const variadic = (op: Op) => (...xs: Money[]): Money => op.operate(...xs.map(c));

export const add = binary(Add);
export const sub = binary(Subtract);
export const div = binary(Divide);
export const mul = variadic(Multiply);
export const sum = variadic(Sum);
export const min = variadic(Min);
export const max = variadic(Max);
export const opp = (x: Money): Money => Opposite.operate(c(x));
export const clamp0 = (x: Money): Money => Max.operate(0, c(x));
export const negClamp0 = (x: Money): Money => Max.operate(0, Opposite.operate(c(x)));

export function money(value: TNumberOnlyJson | number | undefined | null): Money {
    if (value === undefined || value === null) {
        return undefined;
    }
    if (typeof value === 'number') {
        return value;
    }
    return {value};
}

function isCurrencyMap(v: unknown): v is TNumberOnlyJson {
    return typeof v === 'object' && v !== null && !Array.isArray(v)
        && Object.values(v).every(n => typeof n === 'number');
}

const COMPLEX_NUMBER_KEYS = ['value', 'dimension', 'multiplier', 'precision'];

function isComplexNumberWrapper(x: Record<string, unknown>): boolean {
    return 'value' in x
        && (typeof x.value === 'number' || isCurrencyMap(x.value))
        && Object.keys(x).every(k => COMPLEX_NUMBER_KEYS.includes(k));
}

// Unwrap every engine IComplexNumber wrapper to its { EUR, ... } value for JSON output.
export function serializeDeep(x: unknown): unknown {
    if (x === undefined || x === null || typeof x !== 'object') {
        return x;
    }
    if (Array.isArray(x)) {
        return x.map(serializeDeep);
    }
    const record = x as Record<string, unknown>;
    if (isComplexNumberWrapper(record)) {
        return record.value;
    }
    const out: Record<string, unknown> = {};
    Object.keys(record).forEach(k => out[k] = serializeDeep(record[k]));
    return out;
}

// --- Scalar collapse: boolean / threshold tests ONLY ------------------------

export const eur = (x: Money): number => sliceKey(x, 'EUR');
export const gt0 = (x: Money): boolean => eur(x) > 0;
export const ge0 = (x: Money): boolean => eur(x) >= 0;
export const lt = (x: Money, threshold: number): boolean => eur(x) < threshold;
export const eq0 = (x: Money): boolean => eur(x) === 0;

// True when every currency key is zero (or the value is absent).
export function isZero(x: Money): boolean {
    if (x === undefined || x === null) {
        return true;
    }
    return ComplexNumberUtils.isZero(typeof x === 'number' ? x : x.value);
}

// --- Per-currency slicing (mathjs matrix work) ------------------------------

// Union of currency keys across the values, defaulting to ['EUR'].
export function keysOf(...xs: Money[]): string[] {
    const keys = new Set<string>();
    for (const x of xs) {
        if (x === undefined || x === null || typeof x === 'number') {
            continue;
        }
        const v = x.value;
        if (typeof v !== 'number' && v !== undefined && v !== null) {
            Object.keys(v).forEach(k => keys.add(k));
        }
    }
    if (keys.size === 0) {
        keys.add('EUR');
    }
    return [...keys];
}

export function sliceKey(x: Money, ccy: string): number {
    if (x === undefined || x === null) {
        return 0;
    }
    if (typeof x === 'number') {
        return x;
    }
    const v = x.value;
    if (typeof v === 'number') {
        return v;
    }
    return v?.[ccy] ?? 0;
}
