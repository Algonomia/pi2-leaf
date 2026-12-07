import type {Money} from "../utils/money.ts";

export interface NMCEOut {
    entity_id: string,
    nmce_rfy_total_revenue?: Money,
    nmce_rfy_minus_1_total_revenue?: Money,
    nmce_rfy_minus_2_total_revenue?: Money,
    nmce_rfy_aggregate_simplified?: Money,
    average_total_revenue: Money,
}
