import {describe, it, expect} from "vitest";
import {
    sub, mul, div, sum, min, max, clamp0, negClamp0,
    eur, gt0, ge0, lt, eq0, isZero, money, keysOf, sliceKey, type Money,
} from "./money.ts";
import {getMoneyFromKey, getMoneyFromKeyMandatory, parseMoneyFieldsByCodes} from "./common.ts";

// Assert a Money's per-currency content without coupling to the engine's
// wrapper shape (dimension/multiplier/precision fields).
function expectKeys(x: Money, expected: Record<string, number>) {
    Object.keys(expected).forEach(ccy => expect(sliceKey(x, ccy)).toBeCloseTo(expected[ccy]));
}

describe("money adapter", () => {

    describe("per-currency arithmetic", () => {
        it("sums matching keys element-wise", () => {
            expectKeys(sum(money({EUR: 100, USD: 120}), money({EUR: 50, USD: 30})), {EUR: 150, USD: 150});
        });

        it("drops non-common keys (intersection semantics)", () => {
            const r = sum(money({EUR: 100, USD: 120}), money({EUR: 50, GBP: 30}));
            expect(sliceKey(r, "EUR")).toBe(150);
            expect(sliceKey(r, "USD")).toBe(0); // dropped
            expect(sliceKey(r, "GBP")).toBe(0); // dropped
        });

        it("broadcasts a plain-number scalar across every key", () => {
            expectKeys(mul(money({EUR: 100, USD: 120}), 2), {EUR: 200, USD: 240});
        });

        it("subtracts per key", () => {
            expectKeys(sub(money({EUR: 100, USD: 120}), money({EUR: 40, USD: 20})), {EUR: 60, USD: 100});
        });

        it("ignores undefined operands in sum", () => {
            expectKeys(sum(money({EUR: 10}), undefined), {EUR: 10});
        });

        it("min/max operate per key", () => {
            expectKeys(min(money({EUR: 5, USD: 9}), money({EUR: 8, USD: 3})), {EUR: 5, USD: 3});
            expectKeys(max(money({EUR: 5, USD: 9}), money({EUR: 8, USD: 3})), {EUR: 8, USD: 9});
        });
    });

    describe("clamp helpers", () => {
        it("clamp0 floors each key at zero", () => {
            expectKeys(clamp0(money({EUR: -5, USD: 10})), {EUR: 0, USD: 10});
        });
        it("negClamp0 floors -x at zero per key", () => {
            expectKeys(negClamp0(money({EUR: -5, USD: 10})), {EUR: 5, USD: 0});
        });
    });

    describe("division", () => {
        it("divides per key", () => {
            expectKeys(div(money({EUR: 100, USD: 50}), money({EUR: 2, USD: 5})), {EUR: 50, USD: 10});
        });
        it("yields 0 (not Infinity) for a per-key divide-by-zero", () => {
            const r = div(money({EUR: 100, USD: 50}), money({EUR: 2, USD: 0}));
            expect(sliceKey(r, "EUR")).toBe(50);
            expect(sliceKey(r, "USD")).toBe(0);
        });
    });

    describe("eur scalar collapse", () => {
        it("reads the EUR figure of an object", () => expect(eur(money({EUR: 7, USD: 9}))).toBe(7));
        it("reads a bare number", () => expect(eur(42)).toBe(42));
        it("is 0 for undefined", () => expect(eur(undefined)).toBe(0));
        it("is 0 when EUR is missing", () => expect(eur(money({USD: 9}))).toBe(0));
        it("comparison helpers operate on EUR", () => {
            expect(gt0(money({EUR: 1, USD: -5}))).toBe(true);
            expect(gt0(money({EUR: -1, USD: 5}))).toBe(false);
            expect(ge0(money({EUR: 0}))).toBe(true);
            expect(lt(money({EUR: 9_000_000}), 10_000_000)).toBe(true);
            expect(eq0(money({EUR: 0, USD: 5}))).toBe(true);
        });
    });

    describe("isZero (all keys)", () => {
        it("true when all keys zero / undefined", () => {
            expect(isZero(money({EUR: 0, USD: 0}))).toBe(true);
            expect(isZero(undefined)).toBe(true);
            expect(isZero(0)).toBe(true);
        });
        it("false when any key non-zero", () => expect(isZero(money({EUR: 0, USD: 5}))).toBe(false));
    });

    describe("money constructor", () => {
        it("passes through numbers and undefined", () => {
            expect(money(5)).toBe(5);
            expect(money(undefined)).toBeUndefined();
        });
    });

    describe("keysOf / sliceKey", () => {
        it("keysOf unions keys, defaults to EUR", () => {
            expect(keysOf(money({EUR: 1, USD: 2}), money({EUR: 1, GBP: 3})).sort()).toEqual(["EUR", "GBP", "USD"]);
            expect(keysOf(5, undefined)).toEqual(["EUR"]);
        });
        it("sliceKey reads a key, broadcasts plain numbers, 0 when absent", () => {
            expect(sliceKey(money({EUR: 1, USD: 2}), "USD")).toBe(2);
            expect(sliceKey(5, "USD")).toBe(5);
            expect(sliceKey(undefined, "EUR")).toBe(0);
        });
    });

    describe("parser helpers (common.ts)", () => {
        it("reads a per-currency object, upper-casing keys", () => {
            expectKeys(getMoneyFromKey("x", {x: {eur: 100, usd: 120}}), {EUR: 100, USD: 120});
        });
        it("wraps a bare number as { EUR: n }", () => {
            expect(eur(getMoneyFromKey("x", {x: 500}))).toBe(500);
        });
        it("returns undefined for an absent key", () => {
            expect(getMoneyFromKey("x", {})).toBeUndefined();
        });
        it("returns the scalar 0 for a zero amount: present (not absent) but still broadcasting, not pinned to EUR", () => {
            expect(getMoneyFromKey("x", {x: 0})).toBe(0);
            expect(getMoneyFromKey("x", {x: "0"})).toBe(0);
            expect(getMoneyFromKey("x", {x: {eur: 0}})).toBe(0);
            expect(getMoneyFromKey("x", {x: {eur: 0, usd: 0}})).toBe(0);
            expect(getMoneyFromKey("x", {x: {value: {eur: 0, usd: 0}}})).toBe(0);
        });
        it("a zero input does not drop other currencies on aggregation", () => {
            // Regression: a `0` adjustment item must not collapse a multi-currency sum to EUR.
            const zero = getMoneyFromKey("adj", {adj: 0});
            expectKeys(sum(money({EUR: 100, USD: 120}), zero), {EUR: 100, USD: 120});
        });
        it("still requires EUR even when the provided amount is zero", () => {
            expect(() => getMoneyFromKey("x", {x: {usd: 0}})).toThrow(/EUR/);
        });
        it("throws when a monetary object lacks EUR", () => {
            expect(() => getMoneyFromKey("x", {x: {usd: 120}})).toThrow(/EUR/);
        });
        it("unwraps an IComplexNumber wrapper with a per-currency value", () => {
            expectKeys(getMoneyFromKey("x", {x: {value: {eur: 100, usd: 120}, dimension: "currency", multiplier: "none"}}), {EUR: 100, USD: 120});
        });
        it("unwraps an IComplexNumber wrapper with a scalar value", () => {
            expect(eur(getMoneyFromKey("x", {x: {value: 500}}))).toBe(500);
        });
        it("still requires EUR inside an unwrapped per-currency value", () => {
            expect(() => getMoneyFromKey("x", {x: {value: {usd: 120}}})).toThrow(/EUR/);
        });
        it("mandatory falls back to a default when absent", () => {
            expect(getMoneyFromKeyMandatory("x", {}, Infinity)).toBe(Infinity);
            expect(() => getMoneyFromKeyMandatory("x", {})).toThrow();
        });
        it("parseMoneyFieldsByCodes maps each code", () => {
            const r = parseMoneyFieldsByCodes("adjustment_item_", ["GIR2001", "GIR2002"] as const, {adjustment_item_GIR2001: {eur: 10}});
            expect(eur(r.adjustment_item_GIR2001)).toBe(10);
            expect(r.adjustment_item_GIR2002).toBeUndefined();
        });
    });
});
