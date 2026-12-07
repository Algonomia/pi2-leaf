import type {Matrix} from "mathjs";
import countries from "i18n-iso-countries";
import type {Entity} from "../scope/scope.interface.ts";
import {type Money, money} from "./money.ts";
import {logger} from "../../logger.ts";
import {forEachEntry} from "./matrix.ts";

export const reverseMapping = <K, V>(o: Map<K, V>): Map<V, K[]> => {
    const result = new Map<V, K[]>();
    o.forEach((val, key) => {
        if (!result.has(val)) {
            result.set(val, [key]);
        } else {
            result.get(val)!.push(key);
        }
    });
    return result;
}

/** A JSON object of the request body, before validation. */
export type TJsonObject = Record<string, unknown>;

/** Expected type of an input field: a typeof name, an enum object, or Date. */
export type TFieldType = 'string' | 'number' | 'boolean' | Record<string, string | number> | DateConstructor;

export function getValueFromKeyIfTypeCompatibleMandatory<T>(key: string, jsonObject: TJsonObject, type: TFieldType, isArray = false, defaultValue?: T): T {
    // oxlint-disable-next-line no-prototype-builtins -- frozen: Object.hasOwn would change the error raised for a null entry
    if (!jsonObject.hasOwnProperty(key)) {
        if (defaultValue !== undefined) {
            return defaultValue;
        }
        throw new Error('Missing key "' + key + '" in input');
    }
    return getValueFromKeyIfTypeCompatible<T>(key, jsonObject, type, isArray) as T;
}

export function getValueFromKeyIfTypeCompatible<T>(key: string, jsonObject: TJsonObject, type: TFieldType, isArray = false): T|undefined {
    let jsonValue = jsonObject[key];
    if (jsonValue === undefined) {
        return undefined;
    }
    if (isArray) {
        if (!(jsonValue instanceof Array)) {
            jsonValue = [jsonValue];
        }
        return (jsonValue as unknown[]).map(iteration => getValueFromKeyIfTypeCompatible<T>(key, {[key]: iteration}, type)) as T;
    } else if (jsonValue instanceof Array) {
        if (jsonValue.length > 1) {
            throw new Error('Wrong type for key "' + key + '", is an array but should not be.');
        }
        jsonValue = jsonValue[0];
    }
    if (typeof type === 'object') {
        return getEnumValueFromKey<T>(key, jsonValue, type);
    }
    if (typeof type !== 'function') {
        if (typeof jsonValue !== type) {
            try {
                if (type === 'number') {
                    const ret = Number(jsonValue);
                    if (isNaN(ret)) { throw new Error(); }
                    return ret as unknown as T;
                }
                if (type === 'boolean') {
                    const ret = Boolean(JSON.parse(typeof jsonValue === 'string' ? jsonValue.toLowerCase() : jsonValue as string));
                    return ret as unknown as T;
                }
                if (type === 'string') {
                    return String(jsonValue) as unknown as T;
                }
            } catch (e) {
                throw new Error('Wrong type for key "' + key + '", should be: ' + type, { cause: e });
            }
        }
    } else if (!(jsonValue instanceof type)) {
        try {
            if (type === Date) {
                let val = jsonValue;
                if (!isNaN(Number(val))) {
                    val = Number(val);
                }
                const ret = new Date(val as string | number);
                if (isNaN(ret.getTime())) { throw new Error(); }
                return ret as unknown as T;
            }
        } catch (e) {
            throw new Error('Wrong type for key "' + key + '", should be: ' + type, { cause: e });
        }
    }
    return jsonValue as T;
}

// String enums also accept a member name (e.g. 'GIR1001 - Governmental Entity'), as documented in the interface doc.
function getEnumValueFromKey<T>(key: string, jsonValue: any, enumType: {[name: string]: string | number}): T {
    const names = Object.keys(enumType).filter(name => isNaN(Number(name)));
    const values = names.map(name => enumType[name]);
    if (values.every(value => typeof value === 'number')) {
        const ret = Number(jsonValue);
        if (values.includes(ret)) { return <T><unknown>ret; }
    } else if (values.includes(jsonValue) || names.includes(jsonValue)) {
        return <T>jsonValue;
    }
    const allowed = [...new Set(names.flatMap((name): (string | number)[] => typeof enumType[name] === 'number' ? [enumType[name]] : [name, enumType[name]]))];
    throw new Error('Wrong value for key "' + key + '": ' + JSON.stringify(jsonValue) + ' is not one of ' + allowed.map(value => JSON.stringify(value)).join(', '));
}

export function parseNumericFieldsByCodes<P extends string, C extends string>(
    keyPrefix: P,
    codes: readonly C[],
    jsonObject: TJsonObject
): Record<`${P}${C}`, number | undefined> {
    return codes.reduce((acc, code) => {
        const key = `${keyPrefix}${code}` as `${P}${C}`;
        acc[key] = getValueFromKeyIfTypeCompatible<number>(key, jsonObject, 'number');
        return acc;
    }, {} as Record<`${P}${C}`, number | undefined>);
}

// Reads a monetary field as a per-currency Money. Accepts:
//  - a bare number (treated as the EUR amount),
//  - a flat per-currency object { EUR, USD, ... } (keys upper-cased; EUR required),
//  - the engine's IComplexNumber wrapper { value: <number | per-currency object>,
//    dimension?, multiplier?, precision? } (the `value` is unwrapped and handled
//    as above — symmetric with the wrapper-unwrapping done on output).
// Absent/null values return undefined. Zero amounts return the scalar 0: it is a
// present value (so it is distinct from absent, which carries its own treatments
// downstream) yet still broadcasts across currencies rather than collapsing to EUR.
const COMPLEX_NUMBER_WRAPPER_KEYS = ['value', 'dimension', 'multiplier', 'precision'];

export function getMoneyFromKey(key: string, jsonObject: TJsonObject): Money {
    let raw = jsonObject[key];
    if (raw === undefined || raw === null) {
        return undefined;
    }
    // Unwrap an IComplexNumber wrapper { value, dimension?, multiplier?, precision? }.
    if (typeof raw === 'object' && !(raw instanceof Array)
        && 'value' in raw
        && Object.keys(raw).every(k => COMPLEX_NUMBER_WRAPPER_KEYS.includes(k))) {
        raw = raw.value;
        if (raw === undefined || raw === null) {
            return undefined;
        }
    }
    if (typeof raw === 'number') {
        return raw === 0 ? 0 : money({EUR: raw});
    }
    if (typeof raw === 'string') {
        const n = Number(raw);
        if (isNaN(n)) {
            throw new Error('Wrong type for monetary key "' + key + '", should be a number or a per-currency object');
        }
        return n === 0 ? 0 : money({EUR: n});
    }
    if (typeof raw === 'object' && !(raw instanceof Array)) {
        const out: Record<string, number> = {};
        Object.keys(raw).forEach(ccy => {
            const n = Number((raw as TJsonObject)[ccy]);
            if (isNaN(n)) {
                throw new Error('Wrong type for monetary key "' + key + '.' + ccy + '", should be a number');
            }
            out[ccy.toUpperCase()] = n;
        });
        if (!('EUR' in out)) {
            throw new Error('Missing EUR for monetary key "' + key + '"');
        }
        return Object.values(out).every(v => v === 0) ? 0 : money(out);
    }
    throw new Error('Wrong type for monetary key "' + key + '", should be a number or a per-currency object');
}

export function getMoneyFromKeyMandatory(key: string, jsonObject: TJsonObject, defaultValue?: Money): Money {
    // oxlint-disable-next-line no-prototype-builtins -- frozen: Object.hasOwn would change the error raised for a null entry
    if (!jsonObject.hasOwnProperty(key) || jsonObject[key] === undefined || jsonObject[key] === null) {
        if (defaultValue !== undefined) {
            return defaultValue;
        }
        throw new Error('Missing key "' + key + '" in input');
    }
    return getMoneyFromKey(key, jsonObject);
}

export function parseMoneyFieldsByCodes<P extends string, C extends string>(
    keyPrefix: P,
    codes: readonly C[],
    jsonObject: TJsonObject
): Record<`${P}${C}`, Money> {
    return codes.reduce((acc, code) => {
        const key = `${keyPrefix}${code}` as `${P}${C}`;
        acc[key] = getMoneyFromKey(key, jsonObject);
        return acc;
    }, {} as Record<`${P}${C}`, Money>);
}

export function validateISO31661Alpha2(value: string, fieldKey: string): string {
    const upper = value.toUpperCase();
    if (countries.alpha2ToAlpha3(upper) === undefined) {
        logger.warn(`Unknown ISO 3166-1 alpha-2 code for "${fieldKey}": "${value}"`);
    }
    return upper;
}

// Normalizes an ISO 4217 alpha-3 currency code to upper case; warns on a value
// that is not three letters. Absent values pass through as undefined.
export function validateISO4217Alpha3(value: string | undefined, fieldKey: string): string | undefined {
    if (value === undefined) {
        return undefined;
    }
    const upper = value.toUpperCase();
    if (!/^[A-Z]{3}$/.test(upper)) {
        logger.warn(`Unknown ISO 4217 alpha-3 currency code for "${fieldKey}": "${value}"`);
    }
    return upper;
}

export interface OwnershipLike {owner: string, subsidiary_group_entity: string};

export function matrixToOwnershipLikeOut<T extends OwnershipLike>(matrix: Matrix, key: keyof T, ownershipOuts: Map<string, OwnershipLike>, entityList: Entity[], filterValue = 0) {
    forEachEntry(matrix, (value, index) => {
        if (value !== filterValue && entityList[index[0]] && entityList[index[1]]) {
            const k = index[0].toString() + '|' + index[1].toString();
            if (!ownershipOuts.has(k)) {
                ownershipOuts.set(k, {
                    owner: entityList[index[0]].entity_id,
                    subsidiary_group_entity: entityList[index[1]].entity_id
                });
            }
            // the entry exists (set just above); `key` is a field of the caller's richer type T
            (ownershipOuts.get(k) as unknown as T)[key] = value as T[keyof T];
        }
    });
}
