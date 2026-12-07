import type {Scope} from "../scope/scope.ts";
import {type Entity, type SubPerimeter, SubPerimeterType} from "../scope/scope.interface.ts";
import type {
    BlendedCFCEntry,
    BlendedCFCEntryOut,
    BlendedCFCMatrixOut,
    InputBlendedCFCSource
} from "./blended-cfc.interface.ts";
import {type Money, sum} from "../utils/money.ts";

export class BlendedCFC {

    private _entries: BlendedCFCEntry[];

    constructor(input: InputBlendedCFCSource, private _scope: Scope) {
        this._entries = input.pi2_blended_cfc_entries;
    }

    public async getEntriesOut(): Promise<BlendedCFCEntryOut[]> {
        const entityById = this._entityById();
        const entitySubPerimeter = await this._scope.getSubPerimeters();
        const upeId = this._resolveUpeId();

        const pairKey = (e: BlendedCFCEntry) => `${e.entity_id} ${e.counterparty_entity_id}`;
        const sumByPair = new Map<string, Money>();
        this._entries.forEach(entry => {
            sumByPair.set(pairKey(entry), sum(sumByPair.get(pairKey(entry)), entry.cfc_jur_agg_alloc_tax_ce));
        });
        const seen = new Set<string>();

        const out: BlendedCFCEntryOut[] = [];
        this._entries.forEach(entry => {
            const key = pairKey(entry);
            if (seen.has(key)) {
                return;
            }
            seen.add(key);
            const ceEntity = this._requireEntity(entityById, entry.entity_id, 'entity_id');
            const counterpartyEntity = this._requireEntity(entityById, entry.counterparty_entity_id, 'counterparty_entity_id');
            const ceSubPerimeter = this._requireSubPerimeter(entitySubPerimeter, ceEntity);
            out.push({
                entity_id: entry.entity_id,
                counterparty_entity_id: entry.counterparty_entity_id,
                cfc_jur_agg_alloc_tax_ce: entry.cfc_jur_agg_alloc_tax_ce,
                cfc_counterparty_jur: counterpartyEntity.tax_jurisdiction,
                cfc_sub_group_tin: this._subGroupHeadTIN(ceSubPerimeter, entityById, upeId),
                cfc_jur_agg_alloc_tax: sumByPair.get(key) ?? 0,
            });
        });
        return out;
    }

    public async getMatrixOut(): Promise<BlendedCFCMatrixOut[]> {
        const entityById = this._entityById();
        const entitySubPerimeter = await this._scope.getSubPerimeters();

        const totals = new Map<string, { ce: string, counterparty: string, total: Money }>();
        this._entries.forEach(entry => {
            const ceEntity = this._requireEntity(entityById, entry.entity_id, 'entity_id');
            const counterpartyEntity = this._requireEntity(entityById, entry.counterparty_entity_id, 'counterparty_entity_id');
            const ceTutId = this._tutId(ceEntity, this._requireSubPerimeter(entitySubPerimeter, ceEntity));
            const counterpartyTutId = this._tutId(counterpartyEntity, this._requireSubPerimeter(entitySubPerimeter, counterpartyEntity));
            const key = `${ceTutId} ${counterpartyTutId}`;
            const existing = totals.get(key);
            if (existing) {
                existing.total = sum(existing.total, entry.cfc_jur_agg_alloc_tax_ce);
            } else {
                totals.set(key, { ce: ceTutId, counterparty: counterpartyTutId, total: entry.cfc_jur_agg_alloc_tax_ce });
            }
        });

        return [...totals.values()].map(v => ({
            sub_perimeter_tut_id_ce: v.ce,
            sub_perimeter_tut_id_counterparty: v.counterparty,
            cfc_jur_total: v.total,
        }));
    }

    private _entityById(): Map<string, Entity> {
        return new Map(this._scope.entityList.map(e => [e.entity_id, e]));
    }

    private _requireEntity(entityById: Map<string, Entity>, entityId: string, fieldName: string): Entity {
        const entity = entityById.get(entityId);
        if (!entity) {
            throw new Error(`pi2_blended_cfc_entries.${fieldName} "${entityId}" does not match any entity in pi2_group_entity_characteristics`);
        }
        return entity;
    }

    private _requireSubPerimeter(entitySubPerimeter: Map<Entity, SubPerimeter>, entity: Entity): SubPerimeter {
        const subPerimeter = entitySubPerimeter.get(entity);
        if (!subPerimeter) {
            throw new Error(`pi2_blended_cfc_entries: entity "${entity.entity_id}" is not assigned to any sub-perimeter (excluded, non-group, or unresolved)`);
        }
        return subPerimeter;
    }

    private _resolveUpeId(): string {
        const upe = this._scope.mainUPEs[0];
        if (!upe) {
            throw new Error('pi2_blended_cfc_entries: no main UPE resolved on the scope');
        }
        return upe.entity_id;
    }

    private _tutId(entity: Entity, subPerimeter: SubPerimeter): string {
        return `${subPerimeter.sub_perimeter_id}_\${${entity.tax_jurisdiction}}`;
    }

    // Sub-group head rule mirrors SubPerimeterSHR.sub_perimeter_shr_pe:
    // UPE for MAIN/MOMNE/MOCE, else perimeter_pe.
    private _subGroupHeadTIN(subPerimeter: SubPerimeter, entityById: Map<string, Entity>, upeId: string): string {
        const isMainLike = subPerimeter.sub_perimeter_type === SubPerimeterType.MAIN
            || subPerimeter.sub_perimeter_type === SubPerimeterType.MOMNE
            || subPerimeter.sub_perimeter_type === SubPerimeterType.MOCE;
        const headId = isMainLike ? upeId : subPerimeter.perimeter_pe;
        const head = entityById.get(headId);
        if (!head) {
            throw new Error(`pi2_blended_cfc_entries: sub-group head entity "${headId}" is missing from pi2_group_entity_characteristics`);
        }
        return head.tin ?? '';
    }

}
