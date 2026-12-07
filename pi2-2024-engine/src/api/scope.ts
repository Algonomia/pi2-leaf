import {Scope} from "../gir/scope/scope.ts";
import {scopeParser} from "../gir/parsers/scope-parser.ts";
import type {EngineOptions} from "./options.ts";
import type {ScopeInput} from "./input.ts";

export function buildScope(body: ScopeInput, options: EngineOptions = {}): Scope {
    return new Scope(scopeParser(body), false, options.detentionSolver);
}

export function computeBrokenChains(body: ScopeInput, options: EngineOptions = {}) {
    return buildScope(body, options).brokenChains;
}

export function computeConsolidationMethodsFailedEntities(body: ScopeInput, options: EngineOptions = {}) {
    return buildScope(body, options).consolidationMethodsFailedEntityList;
}

export function computeDetentionMatrix(body: ScopeInput, options: EngineOptions = {}) {
    return buildScope(body, options).getDetentionMatrix();
}

export function computeDetentionsByUPE(body: ScopeInput, options: EngineOptions = {}) {
    return buildScope(body, options).getDetentionsByUPE();
}

export function computeAllElementaryCycles(body: ScopeInput, options: EngineOptions = {}) {
    return buildScope(body, options).getAllElementaryCycles();
}

export function computeMaxDegreeParentalityMatrix(body: ScopeInput, options: EngineOptions = {}) {
    return buildScope(body, options).getDegreeParentalityMatrix('max');
}

export async function computeOwnerships(body: ScopeInput, options: EngineOptions = {}) {
    return {ownerships: await buildScope(body, options).getOwnershipOut()};
}

export function computeExcludedEntities(body: ScopeInput, options: EngineOptions = {}) {
    return buildScope(body, options).getExcludedEntities();
}
