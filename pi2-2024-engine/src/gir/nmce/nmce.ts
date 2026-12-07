import type {NMCEOut} from "./nmce.interface.ts";
import type {Scope} from "../scope/scope.ts";
import {div, sum} from "../utils/money.ts";

export class NMCE {

    constructor(private _scope: Scope) {}

    public getNMCEOut(): NMCEOut[] {
        return this._scope.entityList
            .filter(entity => entity.is_nmce === true)
            .map(entity => ({
                entity_id: entity.entity_id,
                nmce_rfy_total_revenue: entity.nmce_rfy_total_revenue,
                nmce_rfy_minus_1_total_revenue: entity.nmce_rfy_minus_1_total_revenue,
                nmce_rfy_minus_2_total_revenue: entity.nmce_rfy_minus_2_total_revenue,
                nmce_rfy_aggregate_simplified: entity.nmce_rfy_aggregate_simplified,
                average_total_revenue: div(
                    sum(
                        entity.nmce_rfy_total_revenue,
                        entity.nmce_rfy_minus_1_total_revenue,
                        entity.nmce_rfy_minus_2_total_revenue,
                    ),
                    3,
                ),
            }));
    }

}
