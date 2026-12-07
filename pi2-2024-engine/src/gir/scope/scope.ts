import {
    ConsolidationMethod,
    type Election,
    type Entity,
    type EntityOut,
    ExclusionReason,
    ExclusionReason152,
    GroupEntityBaseType,
    IDGlobeStatus,
    type InputScopeSource,
    KOReason,
    type Ownership, type OwnershipOut,
    OwnershipType,
    SpecialActivity,
    type SubPerimeter,
    SubPerimeterType,
    TypeofSubGroup
} from "./scope.interface.ts";
import * as math from "mathjs";
import type {Matrix} from "mathjs";
import {ElementaryCircuitsDirected} from "../utils/elementary-circuits-directed.ts";
import {matrixToOwnershipLikeOut, reverseMapping} from "../utils/common.ts";
import {isPluriannualElectionActive} from "../elections/elections.ts";
import {PluriannualElectionDuration} from "../elections/elections.interface.ts";
import {type DetentionMatrixSolver, getDefaultDetentionSolver} from "../../detention/solver.ts";
import {logger} from "../../logger.ts";
import {forEachEntry} from "../utils/matrix.ts";

export class Scope {

    static percentOfShareFor152a = 95;
    static percentOfShareFor152b = 85;

    static momneDetentionLimit = 30;
    static jvDetentionLimit = 50;

    private _entityList: Entity[] = [];
    private _entityListOK: Entity[] = [];
    private readonly _mainUPEs: Entity[] = [];
    readonly _ownershipList: Ownership[] = [];
    readonly _percentNormalized: number = 1;
    private readonly _adjacentMatrix!: Matrix;
    readonly _elections!: Election[];
    private _entityElection!: Map<Entity, Election>;
    private _electionEntity!: Map<Election, Entity[]>;
    private _detentionMatrixSubject?: Promise<Matrix>;
    private _controllingInterestMatrixSubject?: Promise<Matrix>;
    private _entityExclusionDefinition?: Promise<Map<Entity, {entity: Entity, exclusion: boolean, rate: number, exclusion_reason?: ExclusionReason}>>;
    private _entitySubPerimetersSubject?: Promise<Map<Entity, SubPerimeter>>;
    private _subPerimeterJurisdictionEntitiesSubject?: Promise<Map<SubPerimeter, Map<string, Entity[]>>>;

    private _brokenChains!: {entitiesWithNoUPE: Entity[], entitiesInGroupNotInUPE: Entity[], entitiesNotReallyOutOfGroup: Entity[]};
    private _consolidationMethodsFailedEntityList!: Entity[];

    constructor(inputJson: InputScopeSource, percentNormalized = false, private readonly _detentionSolver?: DetentionMatrixSolver) {
        try {
            this._percentNormalized = percentNormalized ? 1 : 100;
            this._entityList = inputJson.pi2_group_entity_characteristics;
            this._ownershipList = inputJson.pi2_ownership_interests;
            this._elections = inputJson.pi2_jurisdiction_elections ?? [];
            this._setEntityElection();
            this._mainUPEs = this._getMainUPEs();
            this._brokenChains = this._getBrokenChains();
            this._consolidationMethodsFailedEntityList = this._getConsolidationMethodFail();
            this._adjacentMatrix = this._getAdjacentMatrix();
            this._entityListOK = this._getOKEntities();
        } catch (e) {
            logger.error(e);
        }
    }

    get adjacentMatrix(): math.Matrix {
        return this._adjacentMatrix;
    }

    get mainUPEs(): Entity[] {
        return this._mainUPEs.concat();
    }

    get entityList(): Entity[] {
        return this._entityList.concat();
    }

    get entityListOK(): Entity[] {
        return this._entityListOK.concat();
    }

    get elections(): Election[] {
        return this._elections.concat();
    }

    private _setEntityElection() {
        this._entityElection = new Map<Entity, Election>();
        this.entityList.forEach(entity => {
            const election = this.elections.find(election => election.tax_jurisdiction === entity.tax_jurisdiction);
            if (election) {
                this._entityElection.set(entity, election);
            }
        });
        this._electionEntity = reverseMapping(this._entityElection);
    }

    get entityElection() {
        return this._entityElection;
    }

    get electionEntity() {
        return this._electionEntity;
    }

    get brokenChains(): { entitiesWithNoUPE: Entity[]; entitiesInGroupNotInUPE: Entity[]; entitiesNotReallyOutOfGroup: Entity[] } {
        return this._brokenChains;
    }

    get consolidationMethodsFailedEntityList(): Entity[] {
        return this._consolidationMethodsFailedEntityList.concat();
    }

    public getNotParentEntities(): Entity[] {
        return this._entityList.filter(entity => !this._ownershipList.some(ownership => ownership.owner === entity.entity_id));
    }

    public getNotChildEntities(): Entity[] {
        return this._entityList.filter(entity => !this._ownershipList.some(ownership => ownership.subsidiary_group_entity === entity.entity_id));
    }

    public numberOfEntities(): number {
        return this._entityList.length;
    }

    public getSubsidiaryOwnerships(entity: Entity): Ownership[] {
        return this._ownershipList.filter(ownership => ownership.owner === entity.entity_id && ownership.subsidiary_group_entity !== entity.entity_id);
    }

    public getDirectSubsidiaryEntities(entity: Entity): Entity[] {
        return this.getSubsidiaryOwnerships(entity)
            .map(ownership => this._entityList.find(parent => ownership.subsidiary_group_entity === parent.entity_id))
            .filter(x => x !== undefined) as Entity[];
    }

    public getDirectParentOwnerships(entity: Entity): Ownership[] {
        return this._ownershipList.filter(ownership => ownership.subsidiary_group_entity === entity.entity_id && ownership.owner !== entity.entity_id);
    }

    public getDirectParentEntities(entity: Entity): Entity[] {
        return this.getDirectParentOwnerships(entity)
            .map(ownership => this._entityList.find(parent => ownership.owner === parent.entity_id))
            .filter(x => x !== undefined) as Entity[];
    }

    public getAllSubsidiaries(entity: Entity, subsidiaries: Set<Entity> = new Set<Entity>()): Set<Entity> {
        const ownershipSubsidiaries = this.getSubsidiaryOwnerships(entity);
        const directSubsidiaries = ownershipSubsidiaries.map(ownership => this._entityList.find(entity => ownership.subsidiary_group_entity === entity.entity_id));
        directSubsidiaries.filter(subsidiary => subsidiary && !subsidiaries.has(subsidiary))
            .forEach(subsidiary => {
                if (subsidiary) {
                    subsidiaries.add(subsidiary);
                    this.getAllSubsidiaries(subsidiary, subsidiaries)
                }
            });
        return subsidiaries;
    }

    public getAllOwners(entity: Entity, owners: Set<Entity> = new Set<Entity>()): Set<Entity> {
        const ownershipOwners = this.getOwnerOwnerships(entity);
        const directOwners = ownershipOwners.map(ownership => this._entityList.find(entity => ownership.owner === entity.entity_id));
        directOwners.filter(owner => owner && !owners.has(owner))
            .forEach(owner => {
                if (owner) {
                    owners.add(owner);
                    this.getAllOwners(owner, owners)
                }
            });
        return owners;
    }

    public getOwnerOwnerships(entity: Entity): Ownership[] {
        return this._ownershipList.filter(ownership => ownership.subsidiary_group_entity === entity.entity_id);
    }

    public getOwnershipPercent(ownership: Ownership): number {
        const subsidiary:Entity|undefined = this._entityList.find(entity => entity.entity_id === ownership.subsidiary_group_entity);
        if (ownership?.ownership_interest_percent) {
            return Number(ownership.ownership_interest_percent) * (100 / this._percentNormalized);
        } else if (ownership?.ownership_interest_number_of_shares && (ownership?.ownership_interest_total || subsidiary?.ownership_interest_total)) {
            return ((ownership.ownership_interest_number_of_shares ?? 0) / (ownership.ownership_interest_total ?? subsidiary!.ownership_interest_total!)) * 100;
        } else {
            return 0;
        }
    }

    public getHeadOwners(entity: Entity): Entity[] {
        return [...this.getAllOwners(entity)].filter(entity => !this._ownershipList.some(ownership => ownership.subsidiary_group_entity === entity.entity_id && entity.is_group_entity));
    }

    public getNotGroupEntities(): Entity[] {
        return this._entityList.filter(entity => !entity.is_group_entity);
    }

    private _getMainUPEs(): Entity[] {
        const mainByAttributes: Entity[] = this._entityList.filter(entity => entity.is_main_upe);
        if (mainByAttributes.length !== 0) {
            return mainByAttributes;
        }
        const mainByNoParent = this._entityList.filter(entity => entity.is_group_entity && ![...this.getAllOwners(entity)].some(owner => owner.is_group_entity && owner !== entity));
        if (mainByNoParent.length !== 0) {
            return mainByNoParent;
        }
        throw new Error('No UPE can be found');
    }

    public getFilingCE(): Entity | undefined {
        const filingCEs = this._entityList.filter(entity => entity.is_filing_ce);
        if (filingCEs.length > 1) {
            throw new Error(`More than one entity has is_filing_ce=true (${filingCEs.length} found)`);
        }
        return filingCEs[0];
    }

    private _getBrokenChains(): {entitiesWithNoUPE: Entity[], entitiesInGroupNotInUPE: Entity[], entitiesNotReallyOutOfGroup: Entity[]} {
        const allSubsidiaries = new Set<Entity>(...this._mainUPEs.map(upe => this.getAllSubsidiaries(upe)).flat(1));
        const entitiesWithNoUPE = this._entityList.filter(entity => !this._mainUPEs.includes(entity) && !allSubsidiaries.has(entity));
        const entitiesInGroupNotInUPE = entitiesWithNoUPE.filter(entity => entity.is_group_entity);
        const entitiesNotReallyOutOfGroup = [...allSubsidiaries].filter(entity => !entity.is_group_entity);
        return {entitiesWithNoUPE, entitiesInGroupNotInUPE, entitiesNotReallyOutOfGroup};
    }

    private _getConsolidationMethodFail(): Entity[] {
        return this._entityList.filter(entity => {
            const parents = this.getDirectParentOwnerships(entity).map(ownership => this._entityList.find(e => e.entity_id === ownership.owner && e.is_group_entity));
            if (parents.length === 0) {
                return false;
            }
            return parents.some(parent => {
                const childConso = this._getConsolidationValue(entity);
                const parentConso = parent ? this._getConsolidationValue(parent) : Infinity;
                return parentConso < childConso;
            });
        })
    }

    private _getConsolidationValue(entity: Entity): number {
        const consolidationValues = {'Equity': 1, 'PCON': 2, 'FULL': 3, 'Not consolidated': 0};
        if (entity.consolidation_method === ConsolidationMethod['Not consolidated'] && entity.is_ns_held_for_sale) {
            return 3;
        }
        return consolidationValues[entity.consolidation_method];
    }

    private _getOKEntities(): Entity[] {
        return this._entityList.filter(entity => this._getEntityKOReasons(entity).length === 0);
    }

    private _getEntityKOReasons(entity: Entity): KOReason[] {
        const koReasons = [];
        if (this.consolidationMethodsFailedEntityList.includes(entity)) {
            koReasons.push(KOReason["Consolidation method fail"]);
        }
        if (this.brokenChains.entitiesInGroupNotInUPE.includes(entity)) {
            koReasons.push(KOReason["In group but not in UPE"]);
        }
        if (this.brokenChains.entitiesNotReallyOutOfGroup.includes(entity)) {
            koReasons.push(KOReason["Not really out of group"]);
        }
        return koReasons;
    }

    private _getAdjacentMatrix(): Matrix {
        const adjacentMatrix = this._generateAdjacentMatrix();
        const normalizedMatrix = this._getNormalizedAdjacentMatrix(adjacentMatrix).normalizedMatrix;
        return this._getAdjacentMatrixWithRemovedAutoDetention(normalizedMatrix).correctedMatrix;
    }

    private _generateAdjacentMatrix(): Matrix {
        const adjacentMatrix = math.zeros(this._entityList.length, this._entityList.length) as Matrix;
        this._ownershipList.forEach(ownership => {
            const line = this._entityList.findIndex(entity => entity.entity_id === ownership.owner);
            const col = this._entityList.findIndex(entity => entity.entity_id === ownership.subsidiary_group_entity);
            if (line !== -1 && col !== -1) {
                adjacentMatrix.set([line, col], adjacentMatrix.get([line, col]) + this.getOwnershipPercent(ownership) / 100)
            }
        });
        return adjacentMatrix;
    }

    private _getNormalizedAdjacentMatrix(adjacentMatrix: Matrix): { sumSup1Entities: Set<Entity>; sumInf1Entities: Set<Entity>; normalizedMatrix: Matrix } {
        const normalizedMatrix = math.zeros(adjacentMatrix.size()[0], adjacentMatrix.size()[1]) as Matrix;
        const sumSup1Entities = new Set<Entity>(), sumInf1Entities = new Set<Entity>();
        // Frozen 2024 behaviour (mathjs ≤ 11.5): math.column of a 1×1 matrix returned a number, which
        // math.flatten rejected, so a single-entity scope got no adjacency matrix. Reproduced on purpose
        // since mathjs 11.6 returns a matrix.
        if (adjacentMatrix.size()[0] === 1) {
            throw new TypeError('Unexpected type of argument in function flatten (expected: Array or Matrix, actual: number, index: 0)');
        }
        for (let j = 0; j < adjacentMatrix.size()[1]; j++) {
            const col = math.flatten(math.column(adjacentMatrix, j)).toArray() as number[];
            const sumCol = col.reduce((a, b) => a + b);
            if (sumCol < 1) {
                normalizedMatrix.resize([adjacentMatrix.size()[0] + 1, adjacentMatrix.size()[1] + 1]);
                normalizedMatrix.set([normalizedMatrix.size()[0] - 1, j], 1 - sumCol);
                sumInf1Entities.add(this._entityList[j]);
            } else if (sumCol > 1) {
                sumSup1Entities.add(this._entityList[j]);
            }
            col.forEach((value: number, index: number) => {
                normalizedMatrix.set([index, j], sumCol > 1 ? value/sumCol : value);
            });
        }
        return {normalizedMatrix, sumSup1Entities, sumInf1Entities};
    }

    private _getAdjacentMatrixWithRemovedAutoDetention(adjacentMatrix: Matrix) {
        const correctedMatrix = math.clone(adjacentMatrix);
        const autoDetentionEntities = new Set<Entity>();
        for (let j = 0; j < correctedMatrix.size()[1]; j++) {
            if (correctedMatrix.get([j, j]) !== 0) {
                correctedMatrix.set([j, j], 0);
                const col = math.flatten(math.column(adjacentMatrix, j)).toArray() as number[];
                const sumCol = col.reduce((a, b) => a + b);
                col.forEach((value: number, index: number) => {
                    correctedMatrix.set([index, j], sumCol !== 0 ? value/sumCol : value);
                });
                autoDetentionEntities.add(this._entityList[j]);
            }
        }
        return {correctedMatrix, autoDetentionEntities};
    }

    public getAllElementaryCycles(): Entity[][] {
        const allCycles = ElementaryCircuitsDirected.getCircuits(this._adjacentMatrix);
        return allCycles.map(cycle => cycle.map(entity => this._entityList[entity]));
    }

    private _getAllLinkedCycles(): Entity[][] {
        const linkedCycles: Entity[][] = [];
        const allCycles = this.getAllElementaryCycles();
        for (const allCycle of allCycles) {
            const matchedCycles: Entity[] = [...allCycle];
            const otherCycle = allCycles.filter(cycle => cycle !== allCycle);
            allCycle.forEach(entity => {
                const matched = otherCycle.filter(cycle => cycle.includes(entity));
                matchedCycles.push(...matched.flat());
                matched.forEach(matchedCycle => allCycles.splice(allCycles.indexOf(matchedCycle), 1));
            });
            linkedCycles.push([... new Set(matchedCycles)]);
        }
        return linkedCycles;
    }

    private _getNotChildCycles(): Entity[][] {
        const allCycles = this._getAllLinkedCycles();
        return allCycles.filter(cycle =>
            cycle.every(entity =>
                this.getDirectParentEntities(entity).every(parent => cycle.includes(parent))
            )
        );
    }

    public getDetentionMatrix(): Promise<Matrix> {
        return this._detentionMatrixSubject ??= (async () => {
            logger.info('Detention computation started!');
            const detentionMatrix = await (this._detentionSolver ?? getDefaultDetentionSolver()).solve(this._adjacentMatrix);
            logger.info('Detention computed!');
            return detentionMatrix;
        })();
    }

    public async getDetentionsByUPE() {
        const detentionMatrix = (await this.getDetentionMatrix()).toArray() as number[][];
        return this._mainUPEs.map(mainUPE => ({
            mainUPE,
            detention: detentionMatrix[this._entityList.indexOf(mainUPE)]
                .map((detention, idx) => ({entity: this._entityList[idx]?.entity_id, detention}))
            })
        );
    }

    public getDegreeParentalityMatrix(type: 'min'|'max'): Matrix {
        const degreeParentalityMatrix = math.multiply(math.ones(this._entityList.length, this._entityList.length), -1) as Matrix;
        const startEntities = [...this.getNotChildEntities(), ...this._getNotChildCycles().map(cycle => cycle[0])];
        this._recursiveDegreeParentality(degreeParentalityMatrix, startEntities.map(e => [e]), type);
        return degreeParentalityMatrix;
    }

    private _recursiveDegreeParentality(degreeParentalityMatrix: Matrix, branches: Entity[][], type: 'min'|'max') {
        const nextBranches: Entity[][] = [];
        branches.forEach(branch => {
            const cursor = branch.at(-1);
            if (cursor) {
                const children = this.getDirectSubsidiaryEntities(cursor);
                children.forEach(child => {
                    let toAdd = false;
                    branch.forEach((parent, i) => {
                        if (child === parent) {
                            return;
                        }
                        const level = branch.length - i;
                        const value = degreeParentalityMatrix.get([this._entityList.indexOf(parent), this._entityList.indexOf(child)]);
                        if (value === -1 || (type === 'min' && value > level) || (type === 'max' && value < level)) {
                            const finalBranch = branch.concat([child]).slice(i);
                            if (finalBranch.length === new Set(finalBranch).size) {
                                toAdd = true;
                                degreeParentalityMatrix.set([this._entityList.indexOf(parent), this._entityList.indexOf(child)], level);
                            }
                        }
                    });
                    if (toAdd && branch.filter(p => p === child).length < 2) {
                        nextBranches.push(branch.concat([child]));
                    }
                })
            }
        });
        if (nextBranches.length > 0) {
            this._recursiveDegreeParentality(degreeParentalityMatrix, nextBranches, type);
        }
    }

    public async getControllingInterestMatrix(): Promise<Matrix> {
        return this._controllingInterestMatrixSubject ??= (async () => {
            const detentionMatrix = await this.getDetentionMatrix();
            const detentionMatrixSelfOwned = math.add(await this.getDetentionMatrix(), math.identity(detentionMatrix.size())) as math.Matrix;
            const adjacentMatrix = this._adjacentMatrix;
            const controllingInterestMatrix = math.zeros(adjacentMatrix.size()[0], adjacentMatrix.size()[1]) as Matrix;
            const upesIndexes = this._mainUPEs.map(upe => this._entityList.indexOf(upe));
            forEachEntry(controllingInterestMatrix, (value, index) => {
                const directDetention = detentionMatrix.get(index);
                const maxUPEDetention = Math.max(...upesIndexes.map(k =>
                    detentionMatrixSelfOwned.get([k, index[1]]) - detentionMatrixSelfOwned.get([k, index[0]]) * detentionMatrixSelfOwned.get(index)
                ));
                controllingInterestMatrix.set(index, directDetention - maxUPEDetention > 0 ? 1 : 0);
            });
            return controllingInterestMatrix;
        })();
    }
    // TODO : check consistency with UPE

    public async getExcludedEntities(): Promise<Map<Entity, {entity: Entity, exclusion: boolean, rate: number, exclusion_reason?: ExclusionReason}>> {
        return this._entityExclusionDefinition ??= (async () => {
            const detentionMatrix = await this.getDetentionMatrix();
            const entityExclusionMap = this._getExclusion151ForEntity(this.entityList);
            const eligible152Entities = this._getEntities152Eligible();
            const eligible152EntitiesHeadOwners = eligible152Entities.map(entity => this.getHeadOwners(entity)).flat(1);
            return this._getExclusion152ForEntity(eligible152EntitiesHeadOwners, detentionMatrix, entityExclusionMap);
        })();
    }

    private _getExclusion151ForEntity(entities: Entity[]) :
        Map<Entity, {entity: Entity, exclusion: boolean; rate: number; exclusion_reason?: ExclusionReason}> {
        const entityExclusionMap = new Map<Entity, {entity: Entity, exclusion: boolean, rate: number, exclusion_reason?: ExclusionReason}>();
        entities.forEach(entity => {
            if (this._isEntity151Excluded(entity)) {
                entityExclusionMap.set(entity, {
                    exclusion: true,
                    rate: 1,
                    entity,
                    exclusion_reason: ExclusionReason["1.5.1"]
                });
                return false;
            }
        });
        return entityExclusionMap;
    }

    // TODO : handle detention cycles
    private _getExclusion152ForEntity(entities: Entity[],
                                   detentionMatrix: Matrix,
                                   entityExclusionMap: Map<Entity, {entity: Entity, exclusion: boolean, rate: number, exclusion_reason?: ExclusionReason}> =
                                       new Map<Entity, {entity: Entity, exclusion: boolean, rate: number, exclusion_reason?: ExclusionReason}>()) :
        Map<Entity, {entity: Entity, exclusion: boolean; rate: number; exclusion_reason?: ExclusionReason}> {
        const remainingEntities = entities.filter(entity => {
            if (entityExclusionMap.has(entity)) {
                return false;
            }
            if (!this._isEntity152Eligible(entity)) {
                entityExclusionMap.set(entity, {exclusion: false, rate: 0, entity});
                return false;
            }
            const directParents = this.getDirectParentEntities(entity);
            if (directParents.every(parent => entityExclusionMap.has(parent))) {
                const sumDirectExclusion = [...entityExclusionMap.values()]
                    .filter(exclusion => directParents.includes(exclusion.entity) && exclusion.exclusion)
                    .map(exclusion => exclusion.rate * detentionMatrix.get([this._entityList.indexOf(exclusion.entity), this._entityList.indexOf(entity)]))
                    .reduce((a, b) => a + b, 0);
                const correctionWithIncludedOwnedByDirectParent = [...entityExclusionMap.values()]
                    .filter(exclusion => directParents.includes(exclusion.entity) && !exclusion.exclusion)
                    .map(exclusion =>
                        directParents.map(parent => (entityExclusionMap.get(parent)?.rate ?? 0) *
                            detentionMatrix.get([this._entityList.indexOf(parent), this._entityList.indexOf(exclusion.entity)]))
                            .reduce((a, b) => a + b, 0)
                    )
                    .reduce((a, b) => a + b, 0);
                const rate = sumDirectExclusion - correctionWithIncludedOwnedByDirectParent;
                const exclusion = this._isEntity152Excluded(entity, rate * 100);
                entityExclusionMap.set(entity, {exclusion: exclusion.exclusion, rate, entity, exclusion_reason: exclusion.exclusion_reason});
                return false;
            }
            return true;
        });
        const childrenEntities = entities
            .filter(entity => !remainingEntities.includes(entity) && !entityExclusionMap.has(entity))
            .map(entity => this.getDirectSubsidiaryEntities(entity)).flat();
        if (remainingEntities.length > 0 || childrenEntities.length > 0) {
            this._getExclusion152ForEntity(remainingEntities.concat(childrenEntities), detentionMatrix, entityExclusionMap);
        }
        return entityExclusionMap;
    }

    private _getEntities152Eligible(): Entity[] {
        return this.entityList.filter(entity => this._isEntity152Eligible(entity));
    }

    private _isEntity152Eligible(entity: Entity): boolean {
        return Boolean(entity["152ai_criterium"] || entity["152aii_criterium"] || entity["152b_criterium"]);
    }

    private _isEntity151Excluded(entity: Entity): boolean {
        return entity["151_special_activity"] !== undefined && entity["151_special_activity"] !== SpecialActivity.None;
    }

    private _isEntity152Excluded(entity: Entity, detention: number): {exclusion: boolean, exclusion_reason?: ExclusionReason} {
        if (entity["152ai_criterium"] === true && this._isEntity152aExcluded(detention)) {
            return {exclusion: true, exclusion_reason: ExclusionReason["1.5.2.(a).i"]}
        }
        if (entity["152aii_criterium"] === true && this._isEntity152aExcluded(detention)) {
            return {exclusion: true, exclusion_reason: ExclusionReason["1.5.2.(a).ii"]}
        }
        if (entity["152b_criterium"] === true && this._isEntity152bExcluded(detention)) {
            return {exclusion: true, exclusion_reason: ExclusionReason["1.5.2.(a).ii"]}
        }
        return {exclusion: false};
    }

    private _isEntity152aExcluded(detention: number): boolean {
        return detention >= Scope.percentOfShareFor152a;
    }

    private _isEntity152bExcluded(detention: number): boolean {
        return detention >= Scope.percentOfShareFor152b;
    }

    public async getSubPerimeters(): Promise<Map<Entity, SubPerimeter>> {
        return this._entitySubPerimetersSubject ??= (async () => {
            const mainPerimeter: SubPerimeter = {
                sub_perimeter_id: 'MAIN',
                sub_perimeter_type: SubPerimeterType.MAIN,
                perimeter_pe: this._getMainUPEs().at(0)!.entity_id,
                typeof_sub_group: TypeofSubGroup["GIR1101 - Constituent Entities"]
            }
            const excludedEntities = await this.getExcludedEntities();
            const includedEntities: Entity[] = this._entityList.filter(entity => entity.is_group_entity &&
                (!excludedEntities.has(entity) || !excludedEntities.get(entity)?.exclusion));
            const mapMOMNE = await this._getMOMNE(includedEntities);
            const mapJV = await this._getJV(includedEntities);
            const mapAll = new Map([...mapMOMNE.entries(), ...mapJV.entries()]);
            includedEntities.forEach(includedEntity => {
                if (!mapAll.has(includedEntity) && !this._isNonAffectedJV(includedEntity, mapJV)) {
                    mapAll.set(includedEntity, mainPerimeter);
                }
            });
            const mapIVE = this._getIVESubPerimeters(mapAll);
            mapIVE.forEach((subPerimeter, entity) => mapAll.set(entity, subPerimeter));
            return mapAll;
        })();
    }

    private _isNonAffectedJV(entity: Entity, mapEntitySubPerimeter: Map<Entity, SubPerimeter>): boolean {
        return entity.consolidation_method === ConsolidationMethod.Equity && !mapEntitySubPerimeter.has(entity);
    }

    public async getSubPerimeterJurisdictionEntities(): Promise<Map<SubPerimeter, Map<string, Entity[]>>> {
        return this._subPerimeterJurisdictionEntitiesSubject ??= (async () => {
            const ret = new Map<SubPerimeter, Map<string, Entity[]>>();
            const entitySubPerimeters = await this.getSubPerimeters();
            entitySubPerimeters.forEach((subPerimeter, entity) => {
                if (!ret.has(subPerimeter)) {
                    ret.set(subPerimeter, new Map<string, Entity[]>());
                }
                if (!ret.get(subPerimeter)?.has(entity.tax_jurisdiction)) {
                    ret.get(subPerimeter)?.set(entity.tax_jurisdiction, []);
                }
                ret.get(subPerimeter)?.get(entity.tax_jurisdiction)?.push(entity);
            });
            return ret;
        })();
    }

    private async _getMOMNE(entities: Entity[]): Promise<Map<Entity, SubPerimeter>> {
        const detentionMatrix = await this.getDetentionMatrix();
        const controllingInterestsMatrix = await this.getControllingInterestMatrix();
        const pendingMainMOMNETreatment = entities.filter(entity => this._isMOMNEEligible(entity, this._mainUPEs, detentionMatrix));
        const momneHeads = this._getHeads(pendingMainMOMNETreatment, controllingInterestsMatrix);
        return this._getSubPerimeters(momneHeads, pendingMainMOMNETreatment, controllingInterestsMatrix, this._generateAndAffectSubPerimeterMOMNE);
    }

    private async _getJV(entities: Entity[]): Promise<Map<Entity, SubPerimeter>> {
        const detentionMatrix = await this.getDetentionMatrix();
        const controllingInterestsMatrix = await this.getControllingInterestMatrix();
        const pendingMainJVTreatment = entities.filter(entity => this._isJVEligible(entity, this._mainUPEs, detentionMatrix));
        const jvHeads = this._getHeads(pendingMainJVTreatment, controllingInterestsMatrix);
        return this._getSubPerimeters(jvHeads, pendingMainJVTreatment, controllingInterestsMatrix, this._generateAndAffectSubPerimeterJV);
    }

    private _getSubPerimeters(heads: Entity[], pendingTreatment: Entity[], controllingInterestsMatrix: Matrix, generateAndAffectFunction: (affectedMap: Map<Entity, SubPerimeter>, head: Entity, controlledEntities: Entity[]) => void): Map<Entity, SubPerimeter> {
        const ret = new Map<Entity, SubPerimeter>();
        heads.forEach(head => {
            const headInd = this._entityList.indexOf(head);
            const others = pendingTreatment.filter(otherCandidate => otherCandidate !== head);
            const controlledEntities = others.filter(other => controllingInterestsMatrix.get([headInd, this._entityList.indexOf(other)]) === 1);
            generateAndAffectFunction(ret, head, controlledEntities);
        });
        return ret;
    }

    private _generateAndAffectSubPerimeterMOMNE(affectedMap: Map<Entity, SubPerimeter>, head: Entity, controlledEntities: Entity[]) {
        let subPerimeter: SubPerimeter;
        if (controlledEntities.length > 0) {
            subPerimeter = {sub_perimeter_id: 'MOMNE_${' + (head.group_entity_name ?? head.entity_id) + '}', sub_perimeter_type: SubPerimeterType.MOMNE, perimeter_pe: head.entity_id, typeof_sub_group: TypeofSubGroup['GIR1102 - Minority-Owned Subgroup']};
            controlledEntities.forEach(controlledEntity => affectedMap.set(controlledEntity, subPerimeter));
        } else {
            subPerimeter = {sub_perimeter_id: 'MOCE_${' + (head.group_entity_name ?? head.entity_id) + '}', sub_perimeter_type: SubPerimeterType.MOCE, perimeter_pe: head.entity_id, typeof_sub_group: TypeofSubGroup['GIR1103 - Standalone MOCEs']};
        }
        affectedMap.set(head, subPerimeter);
    }

    private _generateAndAffectSubPerimeterJV(affectedMap: Map<Entity, SubPerimeter>, head: Entity, controlledEntities: Entity[]) {
        const subPerimeter = {sub_perimeter_id: 'JV_${' + (head.group_entity_name ?? head.entity_id) + '}', sub_perimeter_type: SubPerimeterType.JV, perimeter_pe: head.entity_id, typeof_sub_group: TypeofSubGroup['GIR1105 - JV Group']};
        controlledEntities.forEach(controlledEntity => affectedMap.set(controlledEntity, subPerimeter));
        affectedMap.set(head, subPerimeter);
    }

    private _isMOMNEEligible(entity: Entity, mainUPEs: Entity[], detentionMatrix: Matrix): boolean {
        if (!mainUPEs.includes(entity) && (entity.consolidation_method === "FULL" || entity.consolidation_method === "PCON")) {
            const entityInd = this._entityList.indexOf(entity);
            const mainUPEsInd = mainUPEs.map(mainUPE => this._entityList.indexOf(mainUPE));
            return mainUPEsInd.every(mainUPEInd => detentionMatrix.get([mainUPEInd, entityInd]) <= (Scope.momneDetentionLimit / 100));
        }
        return false;
    }

    private _getHeads(pendingMainTreatment: Entity[], controllingInterestsMatrix: Matrix): Entity[] {
        return pendingMainTreatment.filter(currentCandidate => {
            const otherCandidates = pendingMainTreatment.filter(otherCandidate => otherCandidate !== currentCandidate);
            const currentCandidateInd = this._entityList.indexOf(currentCandidate);
            const otherCandidatesInd = otherCandidates.map(otherCandidate => this._entityList.indexOf(otherCandidate));
            return otherCandidatesInd.every(otherCandidateInd => controllingInterestsMatrix.get([otherCandidateInd, currentCandidateInd]) === 0);
        });
    }

    private _isJVEligible(entity: Entity, mainUPEs: Entity[], detentionMatrix: Matrix): boolean {
        if (!mainUPEs.includes(entity) && entity.consolidation_method === "Equity") {
            const entityInd = this._entityList.indexOf(entity);
            const mainUPEsInd = mainUPEs.map(mainUPE => this._entityList.indexOf(mainUPE));
            return mainUPEsInd.some(mainUPEInd => detentionMatrix.get([mainUPEInd, entityInd]) >= (Scope.jvDetentionLimit / 100));
        }
        return false;
    }

    private _getIVESubPerimeters(entitySubPerimeterMap: Map<Entity, SubPerimeter>): Map<Entity, SubPerimeter> {
        const ret = new Map<Entity, SubPerimeter>();
        const subPerimeterEntityMap: Map<SubPerimeter, Entity[]> = reverseMapping(entitySubPerimeterMap);
        subPerimeterEntityMap.forEach((entities, subPerimeter) => {
            let subPerimeterIVE: SubPerimeter;
            entities.forEach(entity => {
                if (entity.group_entity_base_type.includes(GroupEntityBaseType['Investment Entity'])) {
                    if (!subPerimeterIVE) {
                        subPerimeterIVE = Object.assign({}, subPerimeter);
                        subPerimeterIVE.sub_perimeter_id += '_IVE';
                        subPerimeterIVE.sub_perimeter_type = SubPerimeterType.IVJUR;
                        subPerimeterIVE.typeof_sub_group = TypeofSubGroup['GIR1104 - Investment Entities'];
                    }
                    ret.set(entity, subPerimeterIVE);
                }
            });
        });
        return ret;
    }

    private _getMainEntityIds(): Set<string> {
        const peEntityIds = new Set(
            this._entityList
                .filter(e => e.group_entity_base_type.includes(GroupEntityBaseType['Permanent Establishment']))
                .map(e => e.entity_id)
        );
        return new Set(
            this._ownershipList
                .filter(o => peEntityIds.has(o.subsidiary_group_entity))
                .map(o => o.owner)
        );
    }

    private _getIDGlobeStatus(entity: Entity, subPerimeter: SubPerimeter | undefined, mainEntityIds: Set<string>): IDGlobeStatus[] {
        // Mutually-exclusive membership states: an entity in one of these is not cumulatively classified further.
        if (!entity.is_group_entity) {return [IDGlobeStatus['GIR318 - Non-Group member']];}
        if (entity.is_excluded_entity) {return [IDGlobeStatus['GIR316 - Excluded Entity']];}
        if (entity.is_nmce) {return [IDGlobeStatus['GIR315 - Non-Material Constituent Entity']];}
        // Cumulative classifications: a group entity can hold several base-type statuses plus its sub-perimeter status.
        const statuses: IDGlobeStatus[] = [];
        if (entity.group_entity_base_type.includes(GroupEntityBaseType['Permanent Establishment'])) {statuses.push(IDGlobeStatus['GIR305 - Permanent Establishment']);}
        if (mainEntityIds.has(entity.entity_id)) {statuses.push(IDGlobeStatus['GIR306 - Main Entity']);}
        if (entity.group_entity_base_type.includes(GroupEntityBaseType['Flow-Through Entity - Tax Transparent'])) {statuses.push(IDGlobeStatus['GIR302 - Flow-Through Entity - Tax Transparent']);}
        if (entity.group_entity_base_type.includes(GroupEntityBaseType['Flow-Through Entity - Reverse Hybrid'])) {statuses.push(IDGlobeStatus['GIR303 - Flow-Through Entity - Reverse Hybrid']);}
        if (entity.group_entity_base_type.includes(GroupEntityBaseType['Hybrid Entity'])) {statuses.push(IDGlobeStatus['GIR304 - Hybrid Entity']);}
        switch (subPerimeter?.sub_perimeter_type) {
            case SubPerimeterType.IVJUR:
                statuses.push(IDGlobeStatus['GIR310 - Investment Entity']);
                break;
            case SubPerimeterType.MOCE:
                statuses.push(IDGlobeStatus['GIR309 - Minority-Owned Constituent Entity']);
                break;
            case SubPerimeterType.MOMNE:
                statuses.push(entity.entity_id === subPerimeter.perimeter_pe
                    ? IDGlobeStatus['GIR307 - Minority-Owned Parent Entity']
                    : IDGlobeStatus['GIR308 - Minority-Owned Subsidiary']);
                break;
            case SubPerimeterType.JV:
                statuses.push(entity.entity_id === subPerimeter.perimeter_pe
                    ? IDGlobeStatus['GIR313 - JV']
                    : IDGlobeStatus['GIR314 - JV Subsidiary']);
                break;
            case SubPerimeterType.MAIN:
                statuses.push(IDGlobeStatus['GIR301 - Constituent Entity']);
                break;
        }
        return statuses;
    }

    private _getExcludedEntityStatus(entity: Entity, exclusion_reason: ExclusionReason | undefined): SpecialActivity | ExclusionReason152 | undefined {
        if (this._isEntity152Eligible(entity)) {
            if (exclusion_reason === ExclusionReason['1.5.2.(a).i'] || exclusion_reason === ExclusionReason['1.5.2.(a).ii']) {
                return ExclusionReason152['GIR1007 - Entity owned by Excluded Entities under Article 1.5.2(a)'];
            }
            if (exclusion_reason === ExclusionReason['1.5.2.(b)']) {
                return ExclusionReason152['GIR1008 - Entity owned by Excluded Entities under Article 1.5.2(b)'];
            }
            return undefined;
        }
        if (entity['151_special_activity'] !== SpecialActivity.None) {
            return entity['151_special_activity'];
        }
        return undefined;
    }

    private _getOwnershipType(entity: Entity, idGlobeStatus: IDGlobeStatus[], subPerimeter: SubPerimeter | undefined): OwnershipType | undefined {
        if (entity.is_main_upe) {
            return OwnershipType['GIR801 - UPE'];
        }
        if (subPerimeter?.sub_perimeter_type === SubPerimeterType.MAIN) {
            return OwnershipType['GIR802 - Constituent Entities'];
        }
        if (idGlobeStatus.includes(IDGlobeStatus['GIR313 - JV'])) {
            return OwnershipType['GIR803 - JVs'];
        }
        if (idGlobeStatus.includes(IDGlobeStatus['GIR314 - JV Subsidiary'])) {
            return OwnershipType['GIR804 - JV Subsidiaries'];
        }
        if (idGlobeStatus.includes(IDGlobeStatus['GIR316 - Excluded Entity'])) {
            return OwnershipType['GIR805 - Excluded Entities (aggregate)'];
        }
        if (idGlobeStatus.includes(IDGlobeStatus['GIR318 - Non-Group member'])) {
            return OwnershipType['GIR806 - Non-Group Members (aggregate)'];
        }
        return undefined;
    }

    public async getEntitiesOut(year: number): Promise<EntityOut[]> {
        const entityExclusion = await this.getExcludedEntities();
        const entitySubPerimeter = await this.getSubPerimeters();
        const detentionMatrix = await this.getDetentionMatrix();
        const mainUPEs = this._getMainUPEs();
        const mainEntityIds = this._getMainEntityIds();
        const fiveYears = PluriannualElectionDuration.FIVE_YEARS;
        return this._entityList.map((entity, index) => {
            const exclusion_reason = entityExclusion.get(entity)?.exclusion_reason ?? undefined;
            const subPerimeter = entitySubPerimeter.get(entity);
            const id_globe_status = this._getIDGlobeStatus(entity, subPerimeter, mainEntityIds);
            return {
                ...entity,
                exclusion_reason,
                sub_perimeter_tut_id: subPerimeter ? `${subPerimeter.sub_perimeter_id}_\${${entity.tax_jurisdiction}}` : undefined,
                detention_by_upe: mainUPEs.reduce((a, b) => a + detentionMatrix.get([this._entityList.indexOf(b), index]), 0),
                ko_reason: this._getEntityKOReasons(entity),
                id_globe_status,
                excluded_entity: this._getExcludedEntityStatus(entity, exclusion_reason),
                ownership_type: this._getOwnershipType(entity, id_globe_status, subPerimeter),
                'Art1.5.3': entity['Art1.5.3'] && isPluriannualElectionActive(entity['Art1.5.3'], year, fiveYears),
                'Art3.2.1b': entity['Art3.2.1b'] && isPluriannualElectionActive(entity['Art3.2.1b'], year, fiveYears),
                'Art3.2.1c': entity['Art3.2.1c'] && isPluriannualElectionActive(entity['Art3.2.1c'], year, fiveYears),
                'Art4.4.7': entity['Art4.4.7'] && isPluriannualElectionActive(entity['Art4.4.7'], year, fiveYears),
            };
        });
    }

    public async getOwnershipOut(): Promise<OwnershipOut[]> {
        const ownershipOuts = new Map<string, OwnershipOut>();
        const detentionMatrix = await this.getDetentionMatrix();
        matrixToOwnershipLikeOut<OwnershipOut>(detentionMatrix, 'indirect_ownership_percent', ownershipOuts, this.entityList);
        const controllingInterestsMatrix = await this.getControllingInterestMatrix();
        matrixToOwnershipLikeOut<OwnershipOut>(controllingInterestsMatrix, 'controlling_interest', ownershipOuts, this.entityList);
        const degreeParentalityMatrixMin = this.getDegreeParentalityMatrix('min');
        matrixToOwnershipLikeOut<OwnershipOut>(degreeParentalityMatrixMin, 'degree_parentality_min', ownershipOuts, this.entityList, -1);
        const degreeParentalityMatrixMax = await this.getDegreeParentalityMatrix('max');
        matrixToOwnershipLikeOut<OwnershipOut>(degreeParentalityMatrixMax, 'degree_parentality_max', ownershipOuts, this.entityList, -1);
        return [...ownershipOuts.values()];
    }

}
