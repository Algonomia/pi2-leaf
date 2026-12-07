import type {Scope} from "../gir/scope/scope.ts";
import {SafeHarbour} from "../gir/safe-harbour/safe-harbour.ts";
import {TopUpTaxComputation} from "../gir/top-up-tax-computation/top-up-tax-computation.ts";
import {ChargingProvisions} from "../gir/charging-provisions/charging-provisions.ts";
import {NMCE} from "../gir/nmce/nmce.ts";
import {BlendedCFC} from "../gir/blended-cfc/blended-cfc.ts";
import {safeHarbourParser} from "../gir/parsers/safe-harbour-parser.ts";
import {topUpTaxComputationParser} from "../gir/parsers/top-up-tax-computation-parser.ts";
import {blendedCFCParser} from "../gir/parsers/blended-cfc-parser.ts";
import {buildScope} from "./scope.ts";
import type {EngineOptions} from "./options.ts";
import type {GirInput} from "./input.ts";

// GloBE Information Return: standalone, unaware of any domestic top-up tax.

interface GirContext {
    year: number;
    scope: Scope;
    safeHarbour: SafeHarbour;
    tutComputation: TopUpTaxComputation;
    chargingProvisions: ChargingProvisions;
}

export interface GirComputation {
    tutComputation: TopUpTaxComputation;
    out: Awaited<ReturnType<typeof getGirOut>>;
}

function buildGirContext(body: GirInput, options: EngineOptions): GirContext {
    const scope = buildScope(body, options);
    const year = parseInt(body.year as string);
    const safeHarbour = new SafeHarbour(safeHarbourParser(body), scope, year);
    const tutComputation = new TopUpTaxComputation(topUpTaxComputationParser(body), scope, safeHarbour, year);
    const chargingProvisions = new ChargingProvisions(scope, tutComputation);
    return {year, scope, safeHarbour, tutComputation, chargingProvisions};
}

async function getTutOut({year, scope, tutComputation, chargingProvisions}: GirContext) {
    const brokenChains = scope.brokenChains;
    return {
        subPerimetersTUT: await chargingProvisions.getSubPerimeterTUTOut(),
        entities: await scope.getEntitiesOut(year),
        tut: await tutComputation.getTUTOut(),
        entitiesWithNoUPE: brokenChains.entitiesWithNoUPE,
        entitiesInGroupNotInUPE: brokenChains.entitiesInGroupNotInUPE,
        entitiesNotReallyOutOfGroup: brokenChains.entitiesNotReallyOutOfGroup,
        consolidationMethodsFailedEntity: scope.consolidationMethodsFailedEntityList,
    };
}

async function getGirOut(body: GirInput, context: GirContext) {
    const {scope, safeHarbour, tutComputation, chargingProvisions} = context;
    const nmce = new NMCE(scope);
    const blendedCFC = new BlendedCFC(blendedCFCParser(body), scope);
    const brokenChains = scope.brokenChains;
    return {
        subPerimetersTUT: await chargingProvisions.getSubPerimeterTUTOut(),
        entities: await scope.getEntitiesOut(context.year),
        tut: await tutComputation.getTUTOut(),
        tutAggregates: await tutComputation.getTUTAggregatesOut(),
        elections: await chargingProvisions.getElectionsOut(),
        chargingProvisions: await chargingProvisions.getChargingProvisionsOut(),
        allocableShares: await chargingProvisions.getAllocableSharesOut(),
        ownerships: await scope.getOwnershipOut(),
        entitiesWithNoUPE: brokenChains.entitiesWithNoUPE,
        entitiesInGroupNotInUPE: brokenChains.entitiesInGroupNotInUPE,
        entitiesNotReallyOutOfGroup: brokenChains.entitiesNotReallyOutOfGroup,
        consolidationMethodsFailedEntity: scope.consolidationMethodsFailedEntityList,
        safeHarbour: await safeHarbour.getSafeHarbourOut(),
        subPerimetersSHR: await safeHarbour.getSubPerimeterSHROut(),
        nmces: nmce.getNMCEOut(),
        blended_cfc_entries: await blendedCFC.getEntriesOut(),
        blended_cfc_matrix: await blendedCFC.getMatrixOut(),
    };
}

export function computeTut(body: GirInput, options: EngineOptions = {}) {
    return getTutOut(buildGirContext(body, options));
}

export async function computeGir(body: GirInput, options: EngineOptions = {}): Promise<GirComputation> {
    const context = buildGirContext(body, options);
    return {tutComputation: context.tutComputation, out: await getGirOut(body, context)};
}
