import type {Scope} from "../scope/scope.ts";
import * as math from "mathjs";
import type {Matrix} from "mathjs";
import {
    ConsolidationMethod,
    type Election, type ElectionOut,
    type Entity,
    type ExclusionReason,
    GroupEntityBaseType,
    IDTypeRules,
    LossCarryBackJurisdictionSumPairs,
    RecaptureJurisdictionSumCodes,
    type SubPerimeter,
    SubPerimeterType,
    TRANSITION_RULES_ART9_DEFAULT_TRANSITION_YEAR,
    TransitionRulesArt9JurisdictionSumCodes,
} from "../scope/scope.interface.ts";
import {getElectionRules} from "../scope/jurisdiction-rules.ts";
import type {TopUpTaxComputation} from "../top-up-tax-computation/top-up-tax-computation.ts";
import {
    type AllocableSharesOutput,
    type ChargingProvisionsOutput,
    POPEIPEType
} from "./charging-provisions.interface.ts";
import {RecJurCodeWhitelist, type SubPerimeterTUT} from "../top-up-tax-computation/top-up-tax-computation.interface.ts";
import {PluriannualElectionDuration} from "../elections/elections.interface.ts";
import {isPluriannualElectionActive} from "../elections/elections.ts";
import {type Money, money, sum, sub, mul, clamp0, gt0, eur, isZero, keysOf, sliceKey} from "../utils/money.ts";
import {forEachEntry} from "../utils/matrix.ts";

export class ChargingProvisions {

    static percentThresholdPOPE = 20;

    readonly _scope: Scope;
    readonly _tutComputation: TopUpTaxComputation;
    readonly _iirDirectMatrix: Matrix;

    private _iirIndirectMatrix?: Promise<Matrix>;
    private _ipes?: Promise<Entity[]>;
    private _popes?: Promise<Entity[]>;
    private _irMatrix?: Promise<Matrix>;
    // Per-currency slices: ratio matrices stay scalar (mathjs); the monetary
    // allocable-share matrices are computed once per currency key and reassembled.
    private _allocableShareMatrix?: Promise<Map<string, Matrix>>;
    private _offsetMatrix?: Promise<Matrix>;
    private _allocableShareOffsetMatrix?: Promise<Map<string, Matrix>>;
    private _entityUTPR?: Promise<Map<Entity, Money>>;
    private _electionUTPR?: Promise<Map<Election, Money>>;
    private _cacheEnsNotInGroupExcludedParents: Map<Entity, Entity[]> = new Map<Entity, Entity[]>();
    private _elligibleIPEs?: Promise<Map<Entity, Entity>>;
    private _elligiblePOPEs?: Promise<Map<Entity, Entity>>;

    constructor(scope: Scope, tutComputation: TopUpTaxComputation) {
        this._scope = scope;
        this._tutComputation = tutComputation;
        this._iirDirectMatrix = this._getIIRDirect();
    }

    // A jurisdiction applies the IIR (resp. UTPR) when its declared charging-rule
    // inputs yield GIR202 (resp. GIR203) — see getElectionRules.

    private _isIIR(election: Election | undefined): boolean {
        return getElectionRules(election).includes(IDTypeRules.GIR202);
    }

    private _isUTPR(election: Election | undefined): boolean {
        return getElectionRules(election).includes(IDTypeRules.GIR203);
    }

    private _isQDMTT(election: Election | undefined): boolean {
        return getElectionRules(election).includes(IDTypeRules.GIR204);
    }

    private _getIIRDirect(): Matrix {
        const entities: Entity[] = this._scope.entityList;
        const iirDirectMatrix = math.zeros(entities.length, entities.length) as Matrix;
        this._scope.entityElection.forEach((election, entity) => {
            if (this._isIIR(election)) {
                iirDirectMatrix.set([entities.indexOf(entity), entities.indexOf(entity)], 1);
            }
        });
        return iirDirectMatrix;
    }

    private async _getIIRIndirect(): Promise<Matrix> {
        return this._iirIndirectMatrix ??= (async () => {
            const entities: Entity[] = this._scope.entityList;
            const controllingInterestMatrix = await this._scope.getControllingInterestMatrix();
            const iirRows = new Set(entities
                .filter((_, i) => this._iirDirectMatrix.get([i, i]) === 1)
                .map(e => entities.indexOf(e)));
            const iirIndirectMatrix = math.zeros(entities.length, entities.length) as Matrix;
            forEachEntry(controllingInterestMatrix, (value, index) => {
                if (value > 0 && iirRows.has(index[0])) {
                    iirIndirectMatrix.set(index, 1);
                }
            });
            return iirIndirectMatrix;
        })();
    }

    private async _getIPEs(): Promise<Entity[]> {
        return this._ipes ??= (async () => {
            const entitySubPerimeter = await this._scope.getSubPerimeters();
            const excludedEntities = await this._scope.getExcludedEntities();
            const detentionMatrix = await this._scope.getDetentionMatrix();
            const constituentEntities = this._scope.entityList.filter(entity => entity.is_group_entity &&
                (entity.consolidation_method !== ConsolidationMethod['Not consolidated'] || entity.is_ns_held_for_sale) &&
                !(excludedEntities.get(entity)?.exclusion));
            const entitiesFiltered = this._scope.entityList.filter(entity => this._isIPEEligible(entity, entitySubPerimeter));
            const ipes = entitiesFiltered.filter(entity => constituentEntities.some(constituentEntity =>
                    detentionMatrix.get([this._scope.entityList.indexOf(entity), this._scope.entityList.indexOf(constituentEntity)]) > 0)
            );
            return ipes;
        })();
    }

    private _isIPEEligible(entity: Entity, entitySubPerimeter: Map<Entity, SubPerimeter>): boolean {
        if (this._scope.mainUPEs.includes(entity)) {
            return false;
        }
        if (entity.group_entity_base_type.includes(GroupEntityBaseType['Permanent Establishment']) ||
            entity.group_entity_base_type.includes(GroupEntityBaseType['Investment Entity'])) {
            return false;
        }
        if (!entity.is_group_entity) {
            return false;
        }
        if (!entity.is_ns_held_for_sale && entity.consolidation_method === ConsolidationMethod['Not consolidated']) {
            return false;
        }
        if (entitySubPerimeter.get(entity)?.sub_perimeter_type === SubPerimeterType.JV) {
            return false;
        }
        return true;
    }

    private async _getPOPEs(): Promise<Entity[]>  {
        return this._popes ??= (async () => {
            const excludedEntities = await this._scope.getExcludedEntities();
            const ipes = await this._getIPEs();
            const detentionMatrix = await this._scope.getDetentionMatrix();
            const popes = ipes.filter(ipe => {
                const ensNotInGroupExcluded = this._getEnsNotInGroupExcludedParents(ipe, excludedEntities);
                const totExclusion = this._computeTotExclusion(ensNotInGroupExcluded, detentionMatrix, ipe);
                return totExclusion > (ChargingProvisions.percentThresholdPOPE / 100);
            });
            return popes;
        })();
    }

    private _getEnsNotInGroupExcludedParents(entity: Entity,
                                             excludedEntities: Map<Entity, {entity: Entity, exclusion: boolean, rate: number, exclusion_reason?: ExclusionReason}>,
                                             branch: Set<Entity> = new Set<Entity>()): Entity[] {
        if (this._cacheEnsNotInGroupExcludedParents.has(entity)) {
            return this._cacheEnsNotInGroupExcludedParents.get(entity) as Entity[];
        }
        if (branch.has(entity)) {
            return [];
        }
        branch.add(entity);
        const parents = this._scope.getDirectParentEntities(entity);
        const excludedParents = parents
            .map(parent => (!parent.is_group_entity || excludedEntities.get(parent)?.exclusion) ? parent : this._getEnsNotInGroupExcludedParents(parent, excludedEntities, branch))
            .flat();
        this._cacheEnsNotInGroupExcludedParents.set(entity, [...new Set(excludedParents)]);
        return this._cacheEnsNotInGroupExcludedParents.get(entity) as Entity[];
    }

    private _computeTotExclusion(ensNotInGroupExcluded: Entity[], detentionMatrix: Matrix, ipe: Entity): number {
        const idxIPE = this._scope.entityList.indexOf(ipe);
        let total = 0;
        for (const b of ensNotInGroupExcluded) {
            const idxB = this._scope.entityList.indexOf(b);
            let exclusionValue = detentionMatrix.get([idxB, idxIPE]);
            for (const x of ensNotInGroupExcluded) {
                if (x === b || x === ipe) {
                    continue;
                }
                const idxX = this._scope.entityList.indexOf(x)!;
                exclusionValue -= detentionMatrix.get([idxB, idxX]) * detentionMatrix.get([idxX, idxIPE]);
            }
            total += exclusionValue;
        }
        return total;
    }

    private async _getInclusionRatio(): Promise<Matrix> {
        return this._irMatrix ??= (async () => {
            const detentionMatrix = math.clone(await this._scope.getDetentionMatrix());
            detentionMatrix.resize([this._scope.entityList.length, this._scope.entityList.length], 0);
            const irMatrix = math.zeros(this._scope.entityList.length, this._scope.entityList.length) as Matrix;
            // TODO: flow through. The intended rule keeps an entry only when the child's GloBE income is positive
            // (Math.max(0, eur(<child TUT entry>?.globe_income_or_loss)) > 0); it is not tested yet (to fix with Walid),
            // so every entry is kept. Frozen for the 2024 engine.
            forEachEntry(detentionMatrix, (value, index) => {
                irMatrix.set(index, value);
            });
            return irMatrix;
        })();
    }

    // Per-currency allocable-share matrices: one scalar mathjs matrix per currency
    // key, where cell [i,j] = inclusionRatio[i,j] * tutPositive[j] sliced to that key.
    private async _getAllocableShare(): Promise<Map<string, Matrix>> {
        return this._allocableShareMatrix ??= (async () => {
            const {tutEtrWithSafeHarbour} = await this._tutComputation.getEntitiesTUTAndETR();
            const entityList = this._scope.entityList;
            const tutPositive = entityList.map(entity => tutEtrWithSafeHarbour.get(entity)?.tutPositive);
            const ccys = keysOf(...tutPositive);
            const irMatrix = await this._getInclusionRatio();
            const perCcy = new Map<string, Matrix>();
            ccys.forEach(ccy => {
                const allocableShareMatrix = math.zeros(entityList.length, entityList.length) as Matrix;
                forEachEntry(irMatrix, (value, index) => {
                    if (value !== 0) {
                        allocableShareMatrix.set(index, value * sliceKey(tutPositive[index[1]], ccy));
                    }
                });
                perCcy.set(ccy, allocableShareMatrix);
            });
            return perCcy;
        })();
    }

    private async _getOffsetMatrix(): Promise<Matrix> {
        return this._offsetMatrix ??= (async () => {
            const ipes = await this._getIPEs();
            const popes = await this._getPOPEs();
            const offsetMatrix = math.zeros(this._scope.entityList.length, this._scope.entityList.length) as Matrix;
            const notIRUPEs = this._scope.mainUPEs.filter(upe =>
                this._iirDirectMatrix.get([this._scope.entityList.indexOf(upe), this._scope.entityList.indexOf(upe)]) === 0);
            const eligibleIPEs = await this._getOffsetEligibleIPEs();
            const eligiblePOPEs = await this._getOffsetEligiblePOPEs();
            const nonPopeIPEs = ipes.filter(ipe => !popes.includes(ipe));
            this._scope.entityList.forEach((entity, index) => {
                if (entity.is_group_entity) {
                    // An IPE/POPE only keeps (pays) its allocable share when it actually
                    // applies a qualified IIR. Without this gate, an IPE/POPE in a non-IIR
                    // jurisdiction with no IIR parent above it would be made the responsible
                    // payer instead of letting the top-up tax fall to the UTPR.
                    const appliesIIR = this._iirDirectMatrix.get([index, index]) === 1;
                    if ((this._scope.mainUPEs.includes(entity) && !notIRUPEs.includes(entity)) ||
                        (appliesIIR && nonPopeIPEs.includes(entity) && !eligibleIPEs.has(entity)) ||
                        (appliesIIR && popes.includes(entity) && !eligiblePOPEs.has(entity))) {
                        offsetMatrix.set([index, index], 1);
                    }
                }
            });
            return offsetMatrix;
        })();
    }

    private async _getOffsetEligibleIPEs(): Promise<Map<Entity, Entity>> {
        return this._elligibleIPEs ??= (async () => {
            const ipes = await this._getIPEs();
            const popes = await this._getPOPEs();
            const nonPopeIPEs = ipes.filter(ipe => !popes.includes(ipe));
            const mainUPEs = this._scope.mainUPEs;
            const iirDirectMatrix = this._getIIRDirect();
            if (mainUPEs.some(upe => iirDirectMatrix.get([this._scope.entityList.indexOf(upe), this._scope.entityList.indexOf(upe)]) === 1)) {
                return new Map(nonPopeIPEs.map(ipe => [ipe, mainUPEs[0]]));
            } else {
                const iirIndirectMatrix = await this._getIIRIndirect();
                const eligibleIPEs = nonPopeIPEs.filter(ipe => {
                    const sumIndirectIIR = this._scope.entityList.reduce((a, b) =>
                        a + iirIndirectMatrix.get([this._scope.entityList.indexOf(b), this._scope.entityList.indexOf(ipe)]), 0);
                    return sumIndirectIIR > 0;
                });
                return new Map<Entity, Entity>(eligibleIPEs.map(ipe => {
                    const responsibleAncestor = [...this._scope.getAllOwners(ipe)].find(ancestor =>
                        nonPopeIPEs.includes(ancestor) && !eligibleIPEs.includes(ancestor)
                    );
                    return [ipe, responsibleAncestor ?? mainUPEs[0]];
                }));
            }
        })();
    }

    private async _getOffsetEligiblePOPEs(): Promise<Map<Entity, Entity>> {
        return this._elligiblePOPEs ??= (async () => {
            const popes = await this._getPOPEs();
            const mainUPEs = this._scope.mainUPEs;
            const iirDirectMatrix = this._getIIRDirect();
            const detentionMatrix = await this._scope.getDetentionMatrix();
            const eligiblePOPEs = popes.filter(pope =>
                popes.some(otherPOPE =>
                    otherPOPE !== pope &&
                    detentionMatrix.get([this._scope.entityList.indexOf(otherPOPE), this._scope.entityList.indexOf(pope)]) === 1 &&
                    iirDirectMatrix.get([this._scope.entityList.indexOf(otherPOPE), this._scope.entityList.indexOf(otherPOPE)]) === 1
                )
            );
            return new Map<Entity, Entity>(eligiblePOPEs.map(pope => {
                const responsibleAncestor = [...this._scope.getAllOwners(pope)].find(ancestor =>
                    popes.includes(ancestor) && !eligiblePOPEs.includes(ancestor)
                );
                return [pope, responsibleAncestor ?? mainUPEs[0]];
            }));
        })();
    }

    // Reassemble a per-currency scalar getter into a multi-currency Money.
    private _moneyFromKeys(ccys: string[], valueFor: (ccy: string) => number): Money {
        const obj: Record<string, number> = {};
        ccys.forEach(ccy => obj[ccy] = valueFor(ccy));
        return money(obj);
    }

    private async _getAllShareWithOffset(): Promise<Map<Entity, Money>> {
        const ret = new Map<Entity, Money>();
        const byCcy = await this._getAllShareWithOffsetMatrix();
        const ccys = [...byCcy.keys()];
        const uniqueVector = math.transpose(math.ones(this._scope.entityList.length));
        // Per-currency row sums (top-up tax payable per owner) reassembled into Money.
        const rowSumsByCcy = new Map<string, number[]>();
        byCcy.forEach((matrix, ccy) => {
            const arr: number[] = [];
            // 1-D result: mathjs passes the index as [i], and arr[[i]] is arr[i] (array keys are stringified).
            math.multiply(matrix, uniqueVector).forEach((value: number, index: number[]) => arr[index as unknown as number] = value);
            rowSumsByCcy.set(ccy, arr);
        });
        this._scope.entityList.forEach((entity, index) =>
            ret.set(entity, this._moneyFromKeys(ccys, ccy => rowSumsByCcy.get(ccy)?.[index] ?? 0)));
        return ret;
    }

    private async _getAllShareWithOffsetMatrix(): Promise<Map<string, Matrix>> {
        return this._allocableShareOffsetMatrix ??= (async () => {
            const offsetMatrix = await this._getOffsetMatrix();
            const detentionMatrix = math.clone(await this._scope.getDetentionMatrix());
            detentionMatrix.resize([offsetMatrix.size()[0], offsetMatrix.size()[1]], 0);
            const allocableShareByCcy = await this._getAllocableShare();
            const n = this._scope.entityList.length;

            // offsetMatrix is diagonal — column-scale (I-D) instead of O(n³) multiply
            const offsetDiag = this._scope.entityList.map((_, i) => offsetMatrix.get([i, i]));
            const activeOffsetCols = offsetDiag.map((v, i) => v === 1 ? i : -1).filter(i => i >= 0);

            // Run the (I-D)·allocableShare linear algebra once per currency key.
            const perCcy = new Map<string, Matrix>();
            allocableShareByCcy.forEach((allocableShareMatrix, ccy) => {
                // allocableShareMatrix is sparse — only compute columns with non-zero entries
                const activeTUTCols = this._scope.entityList.map((_, j) =>
                    activeOffsetCols.some(k => allocableShareMatrix.get([k, j]) !== 0) ? j : -1
                ).filter(j => j >= 0);

                const allocableShareWOffsetMatrix = math.zeros(n, n) as Matrix;
                for (const j of activeTUTCols) {
                    // Only a payer (offset-active) entity can carry an IIR allocable share:
                    // restricting the rows to payers keeps the Art 2.3 offset of a payer by its
                    // payer-descendants, while preventing a non-payer parent above a payer from
                    // receiving a spurious negative offset that would otherwise leak into the
                    // UTPR column-sum and double-count the top-up tax.
                    for (const i of activeOffsetCols) {
                        let val = 0;
                        for (const k of activeOffsetCols) {
                            const iMinusDik = (i === k ? 1 : 0) - detentionMatrix.get([i, k]);
                            val += iMinusDik * allocableShareMatrix.get([k, j]);
                        }
                        if (val !== 0) {allocableShareWOffsetMatrix.set([i, j], val);}
                    }
                }
                perCcy.set(ccy, allocableShareWOffsetMatrix);
            });
            return perCcy;
        })();
    }

    private async _getUTPRTotal(): Promise<Money> {
        return sum(...[...(await this._getUTPRForEntities()).values()]);
    }

    private async _getUTPRForEntities(): Promise<Map<Entity, Money>> {
        return this._entityUTPR ??= (async () => {
            const ret = new Map<Entity, Money>();
            const {tutEtrWithSafeHarbour} = await this._tutComputation.getEntitiesTUTAndETR();
            const byCcy = await this._getAllShareWithOffsetMatrix();
            const ccys = [...byCcy.keys()];
            this._scope.entityList.forEach((entity, index) => {
                const tut = tutEtrWithSafeHarbour.get(entity);
                // number: mathjs runs with its default number configuration
                const sumAllocable = this._moneyFromKeys(ccys, ccy => math.sum(math.column(byCcy.get(ccy)!, index)) as number);
                ret.set(entity, clamp0(sub(sum(tut?.tutPositive, tut?.tutNegative), sumAllocable)));
            });
            return ret;
        })();
    }

    private async _getUTPRForJurisdictions(): Promise<Map<Election, Money>> {
        return this._electionUTPR ??= (async () => {
            const totalUTPR = await this._getUTPRTotal();
            const elections = this._scope.elections;
            const electionUTPRY = this._getElectionsUTPRY(elections);
            const sumFTEUTPR = this._getSumFTEUTPR(elections, electionUTPRY);
            const sumTangibleAssetsUTPR = this._getSumTangibleAssetsUTPR(elections, electionUTPRY);
            const cardinalElectionsUTPR = elections.filter(election => this._isUTPR(election) && electionUTPRY.get(election) === 1).length;
            return new Map(elections.map(election => ([election,
                mul(this._getElectionCoefUTPR(election, electionUTPRY.get(election) ?? 0, sumFTEUTPR, sumTangibleAssetsUTPR, cardinalElectionsUTPR), totalUTPR)
            ])));
        })();
    }

    private _getElectionsUTPRY(elections: Election[]): Map<Election, 0|1> {
        if (elections.every(election => !election.has_last_year_UTPR)) {
            return new Map<Election, 0|1>(elections.map(election => ([election, 1])));
        } else {
            return new Map<Election, 0|1>(elections.map(election => ([election, election.has_last_year_UTPR ? 1 : 0])));
        }
    }

    private _getSumFTEUTPR(elections: Election[], utprys: Map<Election, 0|1>): number {
        return elections.reduce((a, b) => {
            return a + ((utprys.get(b) ?? 0) * (this._isUTPR(b) ? 1 : 0) * (b.fte ?? 0));
        }, 0);
    }

    private _getSumTangibleAssetsUTPR(elections: Election[], utprys: Map<Election, 0|1>): number {
        return elections.reduce((a, b) => {
            return a + ((utprys.get(b) ?? 0) * (this._isUTPR(b) ? 1 : 0) * eur(b.tangible_assets_UTPR));
        }, 0);
    }

    private _getElectionCoefUTPR(election: Election, utpry: 0|1, sumFTEUTPR: number, sumTangibleAssetsUTPR: number, cardinalElectionsUTPR: number): number {
        if (sumFTEUTPR === 0 && sumTangibleAssetsUTPR === 0) {
            if (cardinalElectionsUTPR === 0) {
                return 0;
            }
            return utpry * (this._isUTPR(election) ? 1 : 0) / cardinalElectionsUTPR;
        }
        const weight: number = 1 / (((sumFTEUTPR !== 0) ? 1 : 0) + ((sumTangibleAssetsUTPR !== 0) ? 1 : 0));
        let coef = 0;
        if (sumFTEUTPR !== 0) {
            coef += weight * utpry * (this._isUTPR(election) ? 1 : 0) * (election.fte ?? 0) / sumFTEUTPR;
        }
        if (sumTangibleAssetsUTPR !== 0) {
            coef += weight * utpry * (this._isUTPR(election) ? 1 : 0) * eur(election.tangible_assets_UTPR) / sumTangibleAssetsUTPR;
        }
        return coef;
    }

    public async getAllocableSharesOut(): Promise<AllocableSharesOutput[]> {
        const irMatrix = await this._getInclusionRatio();
        const allocableShareByCcy = await this._getAllocableShare();
        const allShareWithOffsetByCcy = await this._getAllShareWithOffsetMatrix();
        const ccys = [...allShareWithOffsetByCcy.keys()];
        const entityList = this._scope.entityList;
        const result: AllocableSharesOutput[] = [];
        // One row per [owner, subsidiary] link with a positive payable allocable share.
        forEachEntry(irMatrix, (inclusionRatio, index) => {
            const allocableShare = this._moneyFromKeys(ccys, ccy => allShareWithOffsetByCcy.get(ccy)!.get(index));
            if (!gt0(allocableShare)) {
                return;
            }
            const owner = entityList[index[0]];
            const subsidiary = entityList[index[1]];
            if (!owner || !subsidiary) {
                return;
            }
            const topUpTaxShare = this._moneyFromKeys(ccys, ccy => allocableShareByCcy.get(ccy)!.get(index));
            const globeIncome = clamp0(this._tutComputation.getTUTEntriesForEntity(subsidiary)?.globe_income);
            result.push({
                owner: owner.entity_id,
                subsidiary_group_entity: subsidiary.entity_id,
                allocable_share: allocableShare,
                parent_entity_tin: owner.tin,
                parent_entity_res_country_code: owner.tax_jurisdiction,
                inclusion_ratio: inclusionRatio,
                top_up_tax_share: topUpTaxShare,
                iir_offset: sub(topUpTaxShare, allocableShare),
                other_ownership_allocation: clamp0(mul(1 - inclusionRatio, globeIncome)),
            });
        });
        return result;
    }

    public async getChargingProvisionsOut(): Promise<ChargingProvisionsOutput[]> {
        const ipes = await this._getIPEs();
        const popes = await this._getPOPEs();
        const offsetExcluded = await this._getOffsetMatrix();
        const allShare = await this._getAllocableShare();
        const allShareCcys = [...allShare.keys()];
        const allSharePayable = await this._getAllShareWithOffset();
        const utprContribution = await this._getUTPRForEntities();
        const elligiblePOPEs = await this._getOffsetEligiblePOPEs();
        const elligibleIPEs = await this._getOffsetEligibleIPEs();
        const {tutEtrWithSafeHarbour} = await this._tutComputation.getEntitiesTUTAndETR();
        // TopUpTaxAmount is a jurisdiction total (sum of the sub-perimeters' TUT), repeated on
        // each LTCE in that jurisdiction. Entity TUT partitions the sub-perimeter TUT, so the
        // by-jurisdiction sum of (tutPositive + tutNegative) yields the same total.
        const jurisdictionTopUpTax = new Map<string, Money>();
        this._scope.entityList.forEach(entity => {
            const tut = tutEtrWithSafeHarbour.get(entity);
            if (tut) {
                const amount = sum(tut.tutPositive, tut.tutNegative);
                jurisdictionTopUpTax.set(entity.tax_jurisdiction, sum(jurisdictionTopUpTax.get(entity.tax_jurisdiction), amount));
            }
        });
        return this._scope.entityList.map((entity, index) => ({
            entity_id: entity.entity_id,
            is_iir_direct: Boolean(this._iirDirectMatrix.get([index, index])),
            is_pe: Boolean(ipes.includes(entity)),
            is_pope: Boolean(popes.includes(entity)),
            is_ipe: Boolean(ipes.includes(entity) && !popes.includes(entity)),
            offset_excluded: Boolean(offsetExcluded.get([index, index])),
            allocable_share: this._moneyFromKeys(allShareCcys, ccy => allShare.get(ccy)!.get([index, index])),
            top_up_tax_to_pay: allSharePayable.get(entity) ?? 0,
            utpr_contribution: utprContribution.get(entity) ?? 0,
            exclusion_from_iir: popes.includes(entity) ? (elligiblePOPEs.has(entity) ? 'Art2.1.5' : undefined) : (ipes.includes(entity) ? (elligibleIPEs.has(entity) ? 'Art2.1.3' : undefined) : undefined),
            pope_ipe: popes.includes(entity) ? POPEIPEType["GIR901 - POPE"] : (ipes.includes(entity) ? POPEIPEType["GIR902 - Intermediate Parent Entity"] : undefined),
            entity_id_from_exception_parent: popes.includes(entity) ? elligiblePOPEs.get(entity)?.entity_id : (ipes.includes(entity) ? elligibleIPEs.get(entity)?.entity_id : undefined),
            is_ltce: gt0(tutEtrWithSafeHarbour.get(entity)?.tutPositive),
            top_up_tax_amount: jurisdictionTopUpTax.get(entity.tax_jurisdiction) ?? 0,
            ltce_tin: entity.tin,
            ltce_net_globe_income: clamp0(this._tutComputation.getTUTEntriesForEntity(entity)?.globe_income),
            ltce_top_up_tax: tutEtrWithSafeHarbour.get(entity)?.tutPositive ?? 0
        }));
    }

    public async getElectionsOut(): Promise<ElectionOut[]> {
        const electionUTPR = await this._getUTPRForJurisdictions();
        const year = this._tutComputation.year;
        const fiveYears = PluriannualElectionDuration.FIVE_YEARS;
        return this._scope.elections.map((election) => ({
            ...election,
            utpr: electionUTPR.get(election),
            'Art3.2.2': election['Art3.2.2'] && isPluriannualElectionActive(election['Art3.2.2'], year, fiveYears),
            'Art3.2.5': election['Art3.2.5'] && isPluriannualElectionActive(election['Art3.2.5'], year, fiveYears),
            'Art3.2.8': election['Art3.2.8'] && isPluriannualElectionActive(election['Art3.2.8'], year, fiveYears),
            'Art3.2.1.c': election['Art3.2.1.c'] && isPluriannualElectionActive(election['Art3.2.1.c'], year, fiveYears),
            'NoDefTaxAllocation': election['NoDefTaxAllocation'] && isPluriannualElectionActive(election['NoDefTaxAllocation'], year, fiveYears),
            rules: getElectionRules(election),
            ...this._buildRecaptureBlock(election),
            ...this._buildLossCarryBackBlock(election),
        }));
    }

    private _buildLossCarryBackBlock(election: Election): Partial<ElectionOut> {
        const entitiesInJur = this._scope.entityList.filter(e => e.tax_jurisdiction === election.tax_jurisdiction);
        const block: Partial<ElectionOut> = {};
        for (const {ce, total} of LossCarryBackJurisdictionSumPairs) {
            const jurTotal = sum(...entitiesInJur.map(entity => entity[`loss_carry_back_${ce}`]));
            if (!isZero(jurTotal)) {
                block[`loss_carry_back_${total}`] = jurTotal;
            }
        }
        return block;
    }

    private _buildRecaptureBlock(election: Election): Partial<ElectionOut> {
        const entitiesInJur = this._scope.entityList.filter(e => e.tax_jurisdiction === election.tax_jurisdiction);
        const block: Partial<ElectionOut> = {};
        for (const code of RecaptureJurisdictionSumCodes) {
            block[`recapture_${code}`] = sum(...entitiesInJur.map(entity => entity[`recapture_${code}_ce`]));
        }
        return block;
    }

    private _buildTransitionRulesArt9Block(entities: Entity[], transitionYearInput: number | undefined, year: number): Partial<SubPerimeterTUT> {
        const transitionYear = transitionYearInput ?? TRANSITION_RULES_ART9_DEFAULT_TRANSITION_YEAR;
        const block: Partial<SubPerimeterTUT> = {transition_rules_art9_transition_year: transitionYear};
        if (year > transitionYear) {
            return block;
        }
        for (const code of TransitionRulesArt9JurisdictionSumCodes) {
            block[`transition_rules_art9_${code}`] = sum(...entities.map(entity => entity[`transition_rules_art9_${code}_ce`]));
        }
        const recast = block.transition_rules_art9_deferred_tax_asset_recast ?? 0;
        const start = block.transition_rules_art9_deferred_tax_asset_start ?? 0;
        const excluded = block.transition_rules_art9_deferred_tax_asset_excluded ?? 0;
        block.transition_rules_art9_deferred_tax_assets_total = sub(gt0(recast) ? recast : start, excluded);
        return block;
    }

    public async getSubPerimeterTUTOut(): Promise<SubPerimeterTUT[]> {
        const scope = this._tutComputation.scope;
        const safeHarbour = this._tutComputation.safeHarbour;
        const [subPerimeterJurisdictionEntities, shrById, safeHarbourOuts] = await Promise.all([
            scope.getSubPerimeterJurisdictionEntities(),
            safeHarbour.getSubPerimeterSHRById(),
            safeHarbour.getSafeHarbourOut()
        ]);
        const shrIdByEntityId = new Map(safeHarbourOuts.map(s => [s.entity_id, s.sub_perimeter_shr_id]));
        const ipes = await this._getIPEs();
        const popes = await this._getPOPEs();
        const upesIPEsPOPEs = [...new Set<Entity>([...scope.mainUPEs, ...ipes, ...popes])];
        const iirIndirectMatrix = await this._getIIRIndirect();
        const utprPerEntity = await this._getUTPRForEntities();
        const electionUTPR = await this._getUTPRForJurisdictions();
        const utprJurisdictions = new Set<string>();
        electionUTPR.forEach((utpr, election) => {
            if (!isZero(utpr)) {
                utprJurisdictions.add(election.tax_jurisdiction);
            }
        });
        const qdmttJurisdictions = new Set<string>(
            scope.elections.filter(election => this._isQDMTT(election)).map(election => election.tax_jurisdiction)
        );
        const filingCEJurisdiction = scope.getFilingCE()?.tax_jurisdiction;
        const entityList = scope.entityList;
        const year = this._tutComputation.year;
        const transitionYearInputByJurisdiction = new Map<string, number | undefined>(
            scope.elections.map(election => [election.tax_jurisdiction, election.transition_rules_art9_transition_year_input])
        );
        const ret: SubPerimeterTUT[] = [];
        subPerimeterJurisdictionEntities.forEach((jurisdictionEntities, subPerimeter) => {
            jurisdictionEntities.forEach((entities, jurisdiction) => {
                const id = `${subPerimeter.sub_perimeter_id}_\${${jurisdiction}}`;
                const sub_perimeter_shr_id = entities
                    .map(entity => shrIdByEntityId.get(entity.entity_id))
                    .find(shrId => shrId) ?? '';
                const jurWithTaxingRights = this._getJurWithTaxingRightsForSubPerimeter(
                    entities, entityList, upesIPEsPOPEs, iirIndirectMatrix, utprPerEntity, utprJurisdictions,
                    jurisdiction, qdmttJurisdictions
                );
                ret.push({
                    sub_perimeter_tut_id: id,
                    sub_perimeter_tut_type: subPerimeter.sub_perimeter_type,
                    sub_perimeter_jur: jurisdiction,
                    perimeter_pe: subPerimeter.perimeter_pe,
                    typeof_sub_group: subPerimeter.typeof_sub_group,
                    etr_typeof_sub_group: this._tutComputation.getEtrTypeofSubGroup(subPerimeter, jurisdiction, shrById),
                    sub_perimeter_shr_id,
                    jur_with_taxing_rights: [...jurWithTaxingRights],
                    rec_jur_code: this._buildRecJurCode(jurisdiction, jurWithTaxingRights, filingCEJurisdiction),
                    ...this._buildTransitionRulesArt9Block(entities, transitionYearInputByJurisdiction.get(jurisdiction), year),
                });
            });
        });
        return ret;
    }

    private _getJurWithTaxingRightsForSubPerimeter(
        entities: Entity[],
        entityList: Entity[],
        upesIPEsPOPEs: Entity[],
        iirIndirectMatrix: Matrix,
        utprPerEntity: Map<Entity, Money>,
        utprJurisdictions: ReadonlySet<string>,
        jurisdiction: string,
        qdmttJurisdictions: ReadonlySet<string>
    ): Set<string> {
        const ret = new Set<string>();
        const entityIndices = entities
            .map(e => entityList.indexOf(e))
            .filter(i => i >= 0);
        upesIPEsPOPEs.forEach(parent => {
            const parentIdx = entityList.indexOf(parent);
            if (parentIdx < 0) {
                return;
            }
            const hasIIRIndirect = entityIndices.some(entityIdx =>
                iirIndirectMatrix.get([parentIdx, entityIdx]) === 1
            );
            if (hasIIRIndirect) {
                ret.add(parent.tax_jurisdiction);
            }
        });
        if (entities.some(e => gt0(utprPerEntity.get(e)))) {
            utprJurisdictions.forEach(j => ret.add(j));
        }
        if (qdmttJurisdictions.has(jurisdiction)) {
            ret.add(jurisdiction);
        }
        return ret;
    }

    private _buildRecJurCode(subPerimeterJurisdiction: string,
                             jurWithTaxingRights: ReadonlySet<string>,
                             filingCEJurisdiction: string | undefined): string[] {
        const candidates = new Set<string>([subPerimeterJurisdiction, ...jurWithTaxingRights]);
        if (filingCEJurisdiction !== undefined) {
            candidates.delete(filingCEJurisdiction);
        }
        return [...candidates].filter(jur => RecJurCodeWhitelist.has(jur.toUpperCase()));
    }

}
