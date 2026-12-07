import {type Entity, type SubPerimeter, SubPerimeterType} from "../scope/scope.interface.ts";
import type {Scope} from "../scope/scope.ts";
import {
    type DeMinimisSimplifiedAmounts,
    DeMinimisBasis,
    DeMinimisSimplifiedYearKeys,
    type InputSafeHarbourSource,
    type SafeHarbourEntry,
    SafeHarbourGIRType,
    type SafeHarbourOut,
    type SubPerimeterSHR
} from "./safe-harbour.interface.ts";
import {type Money, sum, mul, div, eur, eq0, gt0, lt} from "../utils/money.ts";

export const DE_MINIMIS_REVENUE_MAX = 10000000;
export const DE_MINIMIS_NET_INCOME_MAX = 1000000;

type DeMinimisYearFigures = Partial<Record<typeof DeMinimisSimplifiedYearKeys[number], Money>>;

function deMinimisYearAverage(
    records: (DeMinimisYearFigures | undefined)[],
    yearKeys: readonly (typeof DeMinimisSimplifiedYearKeys[number])[],
): Money {
    const definedYears = yearKeys.filter(key =>
        records.some(record => record?.[key] !== undefined && record?.[key] !== null));
    if (definedYears.length === 0) {
        return Infinity;
    }
    return div(sum(...definedYears.flatMap(key => records.map(record => record?.[key]))), definedYears.length);
}

export function isDeMinimisCompatible(records: (DeMinimisYearFigures | undefined)[]): boolean {
    const avgGlobeRevenue = deMinimisYearAverage(records,
        ['globe_revenue_year_n', 'globe_revenue_year_n_minus_1', 'globe_revenue_year_n_minus_2']);
    const avgNetGlobeIncome = deMinimisYearAverage(records,
        ['net_globe_income_year_n', 'net_globe_income_year_n_minus_1', 'net_globe_income_year_n_minus_2']);
    return lt(avgGlobeRevenue, DE_MINIMIS_REVENUE_MAX) && lt(avgNetGlobeIncome, DE_MINIMIS_NET_INCOME_MAX);
}

export class SafeHarbour {

    private static _CBCRSafeHarbourTotalRevenueThreshold = 10000000;
    private static _CBCRSafeHarbourTPBTThreshold = 1000000;
    private static _CBCRSafeHarbourTEITestThreshold = new Map<number, number>()
        .set(2023, 0.15)
        .set(2024, 0.15)
        .set(2025, 0.16)
        .set(2026, 0.17)
    ;
    public static CBCRSafeHarbourRoutineX1Threshold = new Map<number, number>()
        .set(2022, 0.1)
        .set(2023, 0.1)
        .set(2024, 0.098)
        .set(2025, 0.096)
        .set(2026, 0.094)
    ;
    public static CBCRSafeHarbourRoutineX2Threshold = new Map<number, number>()
        .set(2022, 0.08)
        .set(2023, 0.08)
        .set(2024, 0.078)
        .set(2025, 0.076)
        .set(2026, 0.074)
    ;

    public static getSBIERoutineRates(year: number, negativeOffsetOnSBIERates = 0): {routineX1_rate: number, routineX2_rate: number} {
        const rateYear = year - negativeOffsetOnSBIERates;
        const routineX1_rate = SafeHarbour.CBCRSafeHarbourRoutineX1Threshold.get(rateYear);
        const routineX2_rate = SafeHarbour.CBCRSafeHarbourRoutineX2Threshold.get(rateYear);
        if (routineX1_rate === undefined || routineX2_rate === undefined) {
            throw new Error('No Routine test threshold for year: "' + rateYear + '"');
        }
        return {routineX1_rate, routineX2_rate};
    }

    private _safeHarbourEntries: SafeHarbourEntry[];
    private _entitySafeHarbourEntry = new Map<Entity, SafeHarbourEntry>();

    private _CBCRDeMinimisSafeHarbour!: Map<string, number>;
    private _CBCRTEITestSafeHarbour!: Map<string, number>;
    private _CBCRTEIComputed!: Map<string, number>;
    private _CBCRRoutineProfitTestSafeHarbour!: Map<string, number>;
    private _CBCRSBIEComputed!: Map<string, Money>;
    private _CBCRPayrollCostsComputed!: Map<string, Money>;
    private _CBCRTangibleAssetsComputed!: Map<string, Money>;
    private _entityPerimeterSHRId!: Map<Entity, string>;
    private _entityPerimeterSHRPe!: Map<Entity, string>;

    private _UTPRSafeHarbour!: Entity[];

    private _safeHarbourSubperimeterJurisdictionEntities!: Map<SubPerimeter, Map<string, Entity[]>>;
    private _safeHarbourSubperimeterPE = new Map<SubPerimeter, string>();

    // Lazy provider registered by TopUpTaxComputation (which owns the de minimis decision) to tag GIR1201.
    private _deMinimisExcludedProvider?: () => Promise<Entity[]>;
    private _deMinimisSimplifiedProvider?: () => Map<Entity, DeMinimisSimplifiedAmounts>;

    constructor(inputJson: InputSafeHarbourSource, private _scope: Scope, private _year: number) {
        this._safeHarbourEntries = inputJson.pi2_safe_harbour_entries;
        this._safeHarbourEntries?.forEach(safeHarbourEntry => {
            const entity = this._scope.entityList.find(entity => entity.entity_id === safeHarbourEntry.entity_id)
            if (entity) {
                this._entitySafeHarbourEntry.set(entity, safeHarbourEntry);
            }
        })
        this._setUTPRTest();
    }

    private async _setCBCRSafeHarbour() {
        await Promise.all([
            this._setCBCRDeMinimis(),
            this._setCBCRTEIComputed(),
            this._setCBCRPayrollCostsComputed(),
            this._setCBCRTangibleAssetsComputed(),
            this._setCBCRSBIEComputed(),
            this._setPerimeterSHRIds()
        ]);
        this._setCBCRTEITest();
        await this._setCBCRRoutineProfitTest();
    }

    private async _getCBCREntitiesGroup() {
        if (!this._safeHarbourSubperimeterJurisdictionEntities) {
            const groupMap = new Map<SubPerimeter, Map<string, Entity[]>>();
            const addToGroupMap = (subPerimeter: SubPerimeter, jurisdictionEntities: Map<string, Entity[]>, pe: string) => {
                if (!groupMap.has(subPerimeter)) {
                    groupMap.set(subPerimeter, new Map<string, Entity[]>());
                    this._safeHarbourSubperimeterPE.set(subPerimeter, pe);
                }
                jurisdictionEntities.forEach((entities, jurisdiction) => {
                    if (!(groupMap.get(subPerimeter) as Map<string, Entity[]>).has(jurisdiction)) {
                        (groupMap.get(subPerimeter) as Map<string, Entity[]>).set(jurisdiction, []);
                    }
                    groupMap.get(subPerimeter)?.get(jurisdiction)?.push(...entities)
                });
            }
            const subPerimeterJurisdictionEntities = await this._scope.getSubPerimeterJurisdictionEntities();
            const mainSubperimeter = [...subPerimeterJurisdictionEntities.keys()].find(s => s.sub_perimeter_type === SubPerimeterType.MAIN)
            subPerimeterJurisdictionEntities.forEach((jurisdictionEntities, subPerimeter: SubPerimeter) => {
                if (subPerimeter.sub_perimeter_type === SubPerimeterType.JV || subPerimeter.sub_perimeter_type === SubPerimeterType.IVJUR) {
                    addToGroupMap(subPerimeter, jurisdictionEntities, subPerimeter.perimeter_pe);
                } else if (mainSubperimeter) {
                    addToGroupMap(mainSubperimeter, jurisdictionEntities, this._scope.mainUPEs[0]?.entity_id ?? '');
                }
            });
            this._safeHarbourSubperimeterJurisdictionEntities = groupMap;
        }
        return [...this._safeHarbourSubperimeterJurisdictionEntities.entries()].map(([subPerimeter, val]) =>
            [...val.entries()].map(([jurisdiction, entities]) => {
                const election = this._scope.elections.find(e => e.tax_jurisdiction === jurisdiction);
                return {subPerimeter, jurisdiction, entities, election, perimeter_SHR_id: `${subPerimeter.sub_perimeter_id}_\${${jurisdiction}}`, perimeter_SHR_pe: this._safeHarbourSubperimeterPE.get(subPerimeter) ?? ''};
            })
        ).flat(1);
    }

    private async _setCBCRDeMinimis() {
        this._CBCRDeMinimisSafeHarbour = new Map<string, number>();
        (await this._getCBCREntitiesGroup()).forEach(group => {
            const totalRevenueDiff = this._thresholdRelativeDiff(this._totalForKey(group.entities, 'total_revenue'), SafeHarbour._CBCRSafeHarbourTotalRevenueThreshold);
            if (totalRevenueDiff <= 0) {
                return;
            }
            const PBTDiff = this._thresholdRelativeDiff(this._totalForKey(group.entities, 'PBT'), SafeHarbour._CBCRSafeHarbourTPBTThreshold);
            if (PBTDiff <= 0) {
                return;
            }
            const relativeDiff = totalRevenueDiff/2 + PBTDiff/2;
            this._CBCRDeMinimisSafeHarbour.set(group.perimeter_SHR_id, relativeDiff);
        });
    }

    private _setCBCRTEITest() {
        this._CBCRTEITestSafeHarbour = new Map<string, number>();
        if (!SafeHarbour._CBCRSafeHarbourTEITestThreshold.has(this._year)) {
            throw new Error('No TEI test threshold for year: "' + this._year);
        }
        const threshold = SafeHarbour._CBCRSafeHarbourTEITestThreshold.get(this._year) as number;
        this._CBCRTEIComputed.forEach((tei, perimeterSHRId) => {
            const relativeDiff = this._thresholdRelativeDiff(tei, threshold);
            if (relativeDiff < 0) {
                this._CBCRTEITestSafeHarbour.set(perimeterSHRId, relativeDiff);
            }
        });
    }

    private async _setCBCRTEIComputed() {
        this._CBCRTEIComputed = new Map<string, number>();
        (await this._getCBCREntitiesGroup()).forEach(group => {
            const totalPBT = this._totalForKey(group.entities, 'PBT');
            if (eq0(totalPBT)) {
                return;
            }
            const tei = eur(div(this._totalForKey(group.entities, 'simplified_covered_tax'), totalPBT));
            this._CBCRTEIComputed.set(group.perimeter_SHR_id, tei);
        });
    }

    private async _setCBCRRoutineProfitTest() {
        this._CBCRRoutineProfitTestSafeHarbour = new Map<string, number>();
        (await this._getCBCREntitiesGroup()).forEach(group => {
            const totalPBT = this._totalForKey(group.entities, 'PBT');
            if (!gt0(totalPBT)) {
                this._CBCRRoutineProfitTestSafeHarbour.set(group.perimeter_SHR_id, Infinity);
                return;
            }
            const SBIE = this._CBCRSBIEComputed.get(group.perimeter_SHR_id) ?? 0;
            if (gt0(SBIE)) {
                const relativeDiff = this._thresholdRelativeDiff(totalPBT, eur(SBIE));
                if (relativeDiff >= 0) {
                    this._CBCRRoutineProfitTestSafeHarbour.set(group.perimeter_SHR_id, relativeDiff);
                }
            }
        });
    }

    private async _setCBCRSBIEComputed() {
        this._CBCRSBIEComputed = new Map<string, number>();
        (await this._getCBCREntitiesGroup()).forEach(group => {
            const {routineX1_rate, routineX2_rate} = SafeHarbour.getSBIERoutineRates(this._year, group.election?.negative_offset_on_SBIE_rates);
            const SBIE = sum(
                mul(routineX1_rate, this._totalForKey(group.entities, 'payroll_costs')),
                mul(routineX2_rate, this._totalForKey(group.entities, 'tangible_assets')),
            );
            this._CBCRSBIEComputed.set(group.perimeter_SHR_id, SBIE);
        });
    }

    private async _setCBCRPayrollCostsComputed() {
        this._CBCRPayrollCostsComputed = new Map<string, number>();
        (await this._getCBCREntitiesGroup()).forEach(group => {
            const payroll_costs = this._totalForKey(group.entities, 'payroll_costs');
            this._CBCRPayrollCostsComputed.set(group.perimeter_SHR_id, payroll_costs);
        });
    }

    private async _setCBCRTangibleAssetsComputed() {
        this._CBCRTangibleAssetsComputed = new Map<string, number>();
        (await this._getCBCREntitiesGroup()).forEach(group => {
            const tangible_assets = this._totalForKey(group.entities, 'tangible_assets');
            this._CBCRTangibleAssetsComputed.set(group.perimeter_SHR_id, tangible_assets);
        });
    }

    private async _setPerimeterSHRIds() {
        this._entityPerimeterSHRId = new Map<Entity, string>();
        this._entityPerimeterSHRPe = new Map<Entity, string>();
        (await this._getCBCREntitiesGroup()).forEach(group => {
            group.entities.forEach(entity => {
                this._entityPerimeterSHRId.set(entity, group.perimeter_SHR_id);
                this._entityPerimeterSHRPe.set(entity, group.perimeter_SHR_pe);
            });
        });
    }

    private _thresholdRelativeDiff(value: Money, threshold: number): number {
        return (threshold - eur(value)) / threshold;
    }

    private _totalForKey(entities: Entity[], key: Exclude<keyof SafeHarbourEntry, 'entity_id'>): Money {
        return sum(...entities.map(b => this._entitySafeHarbourEntry.get(b)?.[key]));
    }

    // TODO: tag UTPR Safe Harbour
    private _setUTPRTest() {
        this._UTPRSafeHarbour = [];
    }

    public async getSafeHarbourOut(): Promise<SafeHarbourOut[]> {
        await this._setCBCRSafeHarbour();
        return this._scope.entityList.map(entity => {
            return {
                entity_id: entity.entity_id,
                sub_perimeter_shr_id: this._entityPerimeterSHRId.get(entity) ?? ''
            };
        })
    }

    public setDeMinimisExcludedProvider(provider: () => Promise<Entity[]>): void {
        this._deMinimisExcludedProvider = provider;
    }

    public setDeMinimisSimplifiedProvider(provider: () => Map<Entity, DeMinimisSimplifiedAmounts>): void {
        this._deMinimisSimplifiedProvider = provider;
    }

    private _buildDeMinimisSimplified(entities: Entity[]): {basis: DeMinimisBasis | undefined, amounts: DeMinimisSimplifiedAmounts} {
        const amountsByEntity = this._deMinimisSimplifiedProvider?.() ?? new Map<Entity, DeMinimisSimplifiedAmounts>();
        const amounts = DeMinimisSimplifiedYearKeys.reduce((acc, key) => {
            acc[key] = sum(...entities.map(entity => amountsByEntity.get(entity)?.[key]));
            return acc;
        }, {} as DeMinimisSimplifiedAmounts);
        if (!isDeMinimisCompatible(entities.map(entity => amountsByEntity.get(entity)))) {
            return {basis: undefined, amounts};
        }
        // TODO: verify GIR2902 application rule
        const basis = entities.length > 0 && entities.every(entity => entity.is_nmce === true)
            ? DeMinimisBasis['GIR2902 - Simplified Calculation for Non-material Constituent Entities']
            : DeMinimisBasis['GIR2901 - De minimis election'];
        return {basis, amounts};
    }

    public async getSubPerimeterSHROut(): Promise<SubPerimeterSHR[]> {
        await this._setCBCRSafeHarbour();
        const deMinimisExcluded = this._deMinimisExcludedProvider ? await this._deMinimisExcludedProvider() : [];

        return (await this._getCBCREntitiesGroup()).map(group => {
            const is_deMinimisExcluded = group.entities.some(entity => deMinimisExcluded.includes(entity));
            const {routineX1_rate, routineX2_rate} = SafeHarbour.getSBIERoutineRates(this._year, group.election?.negative_offset_on_SBIE_rates);
            const is_CBCRDeMinimis = this._CBCRDeMinimisSafeHarbour.has(group.perimeter_SHR_id);
            const is_CBCRTEI = this._CBCRTEITestSafeHarbour.has(group.perimeter_SHR_id);
            const is_CBCRRoutineProfit = this._CBCRRoutineProfitTestSafeHarbour.has(group.perimeter_SHR_id);
            const deMinimisSimplified = this._buildDeMinimisSimplified(group.entities);

            // Art 8.2 CbCR safe harbour is an annual per-jurisdiction election; opting out skips it even if the tests pass.
            const cbcrSafeHarbourElected = group.election?.['82_safe_harbour_choice'] !== false;

            const is_SHR = cbcrSafeHarbourElected
                && (group.subPerimeter.sub_perimeter_type === SubPerimeterType.MAIN || group.subPerimeter.sub_perimeter_type === SubPerimeterType.JV)
                && (is_CBCRDeMinimis || is_CBCRTEI || is_CBCRRoutineProfit);

            return {
                sub_perimeter_shr_id: group.perimeter_SHR_id,
                sub_perimeter_shr_pe: group.perimeter_SHR_pe,
                sub_perimeter_type: group.subPerimeter.sub_perimeter_type,
                tax_jurisdiction: group.jurisdiction,
                is_SHR,
                is_CBCRDeMinimis,
                is_CBCRTEI,
                is_CBCRRoutineProfit,
                TEI_computed: this._CBCRTEIComputed.get(group.perimeter_SHR_id) ?? 0,
                SBIE_computed: this._CBCRSBIEComputed.get(group.perimeter_SHR_id) ?? 0,
                payroll_costs_computed: this._CBCRPayrollCostsComputed.get(group.perimeter_SHR_id) ?? 0,
                tangible_assets_computed: this._CBCRTangibleAssetsComputed.get(group.perimeter_SHR_id) ?? 0,
                routineX1_rate,
                routineX2_rate,
                TEITest_rate: SafeHarbour._CBCRSafeHarbourTEITestThreshold.get(this._year),
                safe_harbour: this._getPerimeterSafeHarbourGIR(group.perimeter_SHR_id, group.entities, group.election?.safe_harbour_QDMTT === true, cbcrSafeHarbourElected, is_deMinimisExcluded),
                deminimis_basis: deMinimisSimplified.basis,
                ...deMinimisSimplified.amounts
            };
        });
    }

    // Returns every applicable safe-harbour tag. The CbCR tests (GIR1203/04/05)
    // contribute their single best (largest relative margin); the QDMTT (GIR1202)
    // and UTPR (GIR1206) safe harbours are added on top when they apply.
    private _getPerimeterSafeHarbourGIR(perimeterSHRId: string, entities: Entity[], hasQDMTTElection: boolean, cbcrSafeHarbourElected: boolean, isDeMinimisExcluded: boolean): SafeHarbourGIRType[] {
        const tags: SafeHarbourGIRType[] = [];
        if (isDeMinimisExcluded) {
            tags.push(SafeHarbourGIRType['GIR1201 - De minimis Exclusion']);
        }
        const candidates: { type: SafeHarbourGIRType, diff: number | undefined }[] = [
            {type: SafeHarbourGIRType['GIR1203 - Transitional CbCR Safe Harbour – De minimis test'], diff: this._CBCRDeMinimisSafeHarbour.get(perimeterSHRId)},
            {type: SafeHarbourGIRType['GIR1204 - Transitional CbCR Safe Harbour – ETR test'], diff: this._CBCRTEITestSafeHarbour.get(perimeterSHRId)},
            {type: SafeHarbourGIRType['GIR1205 - Transitional CbCR Safe Harbour – Routine profit test'], diff: this._CBCRRoutineProfitTestSafeHarbour.get(perimeterSHRId)}
        ];
        let best: SafeHarbourGIRType | undefined = undefined;
        let diffMax = -Infinity;
        candidates.forEach(c => {
            if (c.diff !== undefined && c.diff > diffMax) {
                best = c.type;
                diffMax = c.diff;
            }
        });
        if (best && cbcrSafeHarbourElected) {
            tags.push(best);
        }
        if (hasQDMTTElection) {
            tags.push(SafeHarbourGIRType['GIR1202 - QDMTT safe harbour']);
        }
        if (entities.some(e => this._UTPRSafeHarbour.includes(e))) {
            tags.push(SafeHarbourGIRType['GIR1206 - Transitional UTPR Safe Harbour']);
        }
        return tags;
    }

    public async getSubPerimeterSHRById(): Promise<Map<string, SubPerimeterSHR>> {
        const shrRecords = await this.getSubPerimeterSHROut();
        return new Map(shrRecords.map(r => [r.sub_perimeter_shr_id, r]));
    }

}
