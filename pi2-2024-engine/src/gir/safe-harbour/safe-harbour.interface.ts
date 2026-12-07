import type {SubPerimeterType} from "../scope/scope.interface.ts";
import type {Money} from "../utils/money.ts";

export interface InputSafeHarbourSource {
    pi2_safe_harbour_entries: SafeHarbourEntry[];
}

export interface SafeHarbourEntry {
    entity_id: string;
    total_revenue?: Money;
    PBT?: Money;
    simplified_covered_tax?: Money;
    payroll_costs?: Money;
    tangible_assets?: Money;
}

export interface SafeHarbourOut {
    entity_id: string;
    sub_perimeter_shr_id: string;
}

export enum DeMinimisBasis {
    'GIR2901 - De minimis election'                                              = 'GIR2901 - De minimis election',
    'GIR2902 - Simplified Calculation for Non-material Constituent Entities'     = 'GIR2902 - Simplified Calculation for Non-material Constituent Entities',
}

export const DeMinimisSimplifiedYearKeys = [
    'total_revenues_year_n', 'globe_revenue_year_n', 'net_globe_income_year_n', 'FANIL_year_n',
    'total_revenues_year_n_minus_1', 'globe_revenue_year_n_minus_1', 'net_globe_income_year_n_minus_1', 'FANIL_year_n_minus_1',
    'total_revenues_year_n_minus_2', 'globe_revenue_year_n_minus_2', 'net_globe_income_year_n_minus_2', 'FANIL_year_n_minus_2',
] as const;

export type DeMinimisSimplifiedAmounts = Record<typeof DeMinimisSimplifiedYearKeys[number], Money>;

export enum SafeHarbourGIRType {
    'GIR1201 - De minimis Exclusion'                                = 'GIR1201 - De minimis Exclusion',
    'GIR1202 - QDMTT safe harbour'                                  = 'GIR1202 - QDMTT safe harbour',
    'GIR1203 - Transitional CbCR Safe Harbour – De minimis test'    = 'GIR1203 - Transitional CbCR Safe Harbour – De minimis test',
    'GIR1204 - Transitional CbCR Safe Harbour – ETR test'           = 'GIR1204 - Transitional CbCR Safe Harbour – ETR test',
    'GIR1205 - Transitional CbCR Safe Harbour – Routine profit test'= 'GIR1205 - Transitional CbCR Safe Harbour – Routine profit test',
    'GIR1206 - Transitional UTPR Safe Harbour'                      = 'GIR1206 - Transitional UTPR Safe Harbour'
}

export interface SubPerimeterSHR extends DeMinimisSimplifiedAmounts {
    sub_perimeter_shr_id: string;
    sub_perimeter_shr_pe: string;
    sub_perimeter_type: SubPerimeterType;
    tax_jurisdiction: string;
    is_SHR: boolean;
    is_CBCRDeMinimis: boolean;
    is_CBCRTEI: boolean;
    is_CBCRRoutineProfit: boolean;
    TEI_computed: number;
    payroll_costs_computed: Money;
    tangible_assets_computed: Money;
    SBIE_computed: Money;
    routineX1_rate?: number;
    routineX2_rate?: number;
    TEITest_rate?: number;
    safe_harbour: SafeHarbourGIRType[];
    deminimis_basis?: DeMinimisBasis;
}

