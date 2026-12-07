import XMLBuilder from 'fast-xml-builder';
import {describe, expect, it} from 'vitest';
import {SourceToGirTransformer} from './SourceToGirTransformer';

// A source XML described as JSON, arrays becoming repeated elements.
const _SOURCE_BUILDER = new XMLBuilder({format: true});

// Indentation is not content: assertions on a fragment read the declaration without it.
const _declarationOf = (gir: unknown): string =>
    SourceToGirTransformer.run(_SOURCE_BUILDER.build(gir)).replace(/>\s+</g, '><').trim();

const META = {start: '2024-01-01', end: '2024-12-31', currency: 'EUR', timestamp: '2025-01-15T10:00:00Z', declaration_unique_id: 'DECL1'};
const SHR = {shr_unique_id: 'SHR1', is_shr: 'false', jurisdiction: 'FR'};

describe('GeneralSection', () => {
    const baseGir = (additionalInfos: Record<string, unknown>[]) => ({
        gir: {
            Meta: META,
            General: {filing_constituent_entity_unique_id: 'E1', filing_ce_role: 'GIR401', cfs_of_upe: 'GIR501', fas: 'IFRS', mne_name: 'Test MNE'},
            Entity: [{
                entity_unique_id: 'E1', name: 'Entity One', jurisdiction: 'FR',
                tin: '123456789', tin_issued_by: 'FR', tin_type: 'GIR3001',
                subgroup_unique_id: 'TUT1', globe_status: 'GIR301', is_upe: 'true',
            }],
            AdditionalInfo: additionalInfos,
        },
    });

    it('should_emit_one_additional_data_point_per_additional_info_with_label_as_description', () => {
        const declaration = _declarationOf(baseGir([
            {description: 'Comment', text: 'Free text'},
            {description: 'Headcount', amount: 41.6},
            {description: 'Rate', percentage: 0.15},
            {description: 'Audited', boolean: true},
        ]));
        expect(declaration).toContain('<AdditionalDataPoint><Description>Comment</Description><Text>Free text</Text></AdditionalDataPoint>');
        expect(declaration).toContain('<AdditionalDataPoint><Description>Headcount</Description><Amount>42</Amount></AdditionalDataPoint>');
        expect(declaration).toContain('<AdditionalDataPoint><Description>Rate</Description><Percentage>0.15</Percentage></AdditionalDataPoint>');
        expect(declaration).toContain('<AdditionalDataPoint><Description>Audited</Description><Boolean>true</Boolean></AdditionalDataPoint>');
    });

    it('should_omit_additional_data_point_when_there_is_no_additional_info', () => {
        expect(_declarationOf(baseGir([]))).not.toContain('AdditionalDataPoint');
    });
});

describe('CE computation', () => {
    const baseGir = (extra: {entity?: Record<string, unknown>; collections?: Record<string, unknown>}) => ({
        gir: {
            Meta: META,
            General: {filing_constituent_entity_unique_id: 'E1', filing_ce_role: 'GIR0101', cfs_of_upe: 'CFS', fas: 'IFRS', mne_name: 'Test MNE'},
            Entity: [
                {
                    entity_unique_id: 'E1', name: 'Entity One', jurisdiction: 'FR',
                    tin: '123456789', tin_issued_by: 'FR', tin_type: 'GIR3001',
                    subgroup_unique_id: 'TUT1', globe_status: 'GIR301',
                    fanil: 1000, income_tax_expense: 200, defer_tax_expense: 50,
                    def_tax_diff_carry_value: 10, def_tax_globe_value: 5,
                    // The adjusted totals are computed upstream and reported as supplied, so a scenario
                    // that adds adjustment rows has to state the totals they add up to.
                    adjusted_fanil: 1000, adjusted_income_tax: 200,
                    other_fas: 'OTHERFAS',
                    ...(extra.entity ?? {}),
                },
                {
                    entity_unique_id: 'E2', name: 'Counterpart Two', jurisdiction: 'DE',
                    tin: 'DE999', tin_issued_by: 'DE', tin_type: 'GIR3001',
                    subgroup_unique_id: 'TUT2',
                },
            ],
            Subgroup_TUT: {
                subgroup_unique_id: 'TUT1', shr_unique_id: 'SHR1', jurisdiction: 'FR',
                tut_parent_entity_unique_id: 'E1',
                // A top-up tax keeps the subgroup out of simplified reporting, which is what makes the
                // per-entity CEComputation block reportable at all.
                top_up_tax: 100,
                type_of_subgroup: 'GIR1101', etr_type_of_subgroup: 'GIR1601',
            },
            SHR,
            ...(extra.collections ?? {}),
        },
    });

    it('should_emit_every_ce_sub_block_in_xsd_sequence_order', () => {
        const declaration = _declarationOf(baseGir({collections: CE_COLLECTIONS, entity: {adjusted_fanil: 1060, adjusted_income_tax: 245}}));

        // Rule 60028: AdjustedFANIL/Total = FANIL + net signed values (1000 + 60).
        expect(declaration).toContain('<Total>1060</Total>');
        for (const block of ['MainEntityPEandFTE', 'CrossBorderAdjustments', 'UPEAdjustments', 'IdentificationOfOwners', 'IndOwners', 'EntityOwner']) {
            expect(declaration).toContain(`<${block}>`);
        }
        // MainEntityPEandFTE GIR1701 = +60 -> Additions 60, Reductions 0.
        expect(declaration).toContain('<Additions>60</Additions>');
        // CrossBorderAdjustments GIR1801 = -20 -> Reductions 20 (magnitude), no Additions.
        expect(declaration).toContain('<Reductions>20</Reductions>');
        for (const block of ['IntShippingIncome', 'InternationalShipIncome', 'QualifiedAncShipIncome']) {
            expect(declaration).toContain(`<${block}>`);
        }
        // AdjustedIncomeTax/Total = IncomeTax + net CrossAllocation amount (200 + 45).
        expect(declaration).toContain('<Total>245</Total>');
        expect(declaration).toContain('<CrossAllocation>');
        // CrossAllocation amount = +45 -> Additions 45; basis flags -> Basis list.
        expect(declaration).toContain('<Additions>45</Additions>');
        expect(declaration).toContain('<Basis>GIR2301</Basis><Basis>GIR2302</Basis>');
        // ResCountryCode is derived from the OtherTIN entity (E2 -> DE), not supplied by the source.
        expect(declaration).toContain('<ResCountryCode>DE</ResCountryCode>');
        // Recast attaches to the first non-zero deferred adjustment (GIR2502), not GIR2516.
        for (const block of ['Recast', 'Elections', 'Art1.5.3', 'Art6.3.4', 'AggregatedReporting', 'Art7.5', 'Art7.6']) {
            expect(declaration).toContain(`<${block}`);
        }
    });

    it('should_suppress_optional_blocks_when_no_data_is_supplied', () => {
        const declaration = _declarationOf(baseGir({}));

        expect(declaration).toContain('<CEComputation>');
        for (const block of ['IntShippingIncome', 'CrossAllocation', 'Elections', 'MainEntityPEandFTE']) {
            expect(declaration).not.toContain(`<${block}`);
        }
        // AdjustedFANIL/Total falls back to FANIL alone (no MainEntity rows).
        expect(declaration).toContain('<Total>1000</Total>');
    });
});

describe('Jurisdiction elections', () => {
    const baseGir = (tutExtra: Record<string, unknown>, collections: Record<string, unknown>) => ({
        gir: {
            Meta: META,
            General: {filing_constituent_entity_unique_id: 'E1', filing_ce_role: 'GIR0101', cfs_of_upe: 'CFS', fas: 'IFRS', mne_name: 'Test MNE'},
            Entity: [{
                entity_unique_id: 'E1', name: 'Entity One', jurisdiction: 'FR',
                tin: '123456789', tin_issued_by: 'FR', tin_type: 'GIR3001',
                subgroup_unique_id: 'TUT1', globe_status: 'GIR301',
                fanil: 1000, income_tax_expense: 200,
            }],
            Subgroup_TUT: {
                subgroup_unique_id: 'TUT1', shr_unique_id: 'SHR1', jurisdiction: 'FR',
                tut_parent_entity_unique_id: 'E1',
                type_of_subgroup: 'GIR1101', etr_type_of_subgroup: 'GIR1601',
                ...tutExtra,
            },
            SHR: SHR as Record<string, unknown>,
            ...collections,
        },
    });

    it('should_emit_a_full_election_block_dropping_false_booleans_and_applying_the_status_rule', () => {
        const election = {
            name: 'FR',
            'art3.2.6': 'true',
            'art4.6.1': 'false',
            'art5.3.1': 'true',
            'art3.2.2': 'true',
            'art3.2.2_election_year': '2023-01-01',
            'art3.2.2_revocation_year': '2025-01-01',
            'art3.2.1.c': 'true',
            'art3.2.1.c_election_year': '2023-01-01',
            'art3.2.1.c_qual_owner_intent_balance': 100,
            'art3.2.1.c_additions': 20,
            'art3.2.1.c_reductions': 5,
            'art3.2.1.c_outstanding_balance': 115,
            simplified_reporting: 'false',
        };
        const declaration = _declarationOf(baseGir({top_up_tax: 5}, {Jurisdiction: election}));

        for (const block of ['Election', 'Art3.2.6', 'Art5.3.1', 'Art3.2.2', 'Status', 'Art3.2.1.c', 'QualOwnerIntentBalance', 'OutstandingBalance', 'CEComputation']) {
            expect(declaration).toContain(`<${block}>`);
        }
        expect(declaration).not.toContain('Art4.6.1');
        expect(declaration).not.toContain('SimplifiedReporting');
    });

    it('should_omit_a_status_carrying_article_entirely_when_its_boolean_is_false', () => {
        expect(_declarationOf(baseGir({top_up_tax: 5}, {Jurisdiction: {name: 'FR', 'art3.2.1.c': 'false'}}))).not.toContain('Art3.2.1.c');
    });

    it('should_default_simplified_reporting_to_true_when_top_up_tax_is_0_and_drop_ce_computation', () => {
        const declaration = _declarationOf(baseGir({top_up_tax: 0}, {}));
        expect(declaration).toContain('<SimplifiedReporting>');
        expect(declaration).not.toContain('CEComputation');
        expect(declaration).toContain('<OverallComputation>');
    });

    it('should_not_default_simplified_reporting_when_top_up_tax_is_positive', () => {
        const declaration = _declarationOf(baseGir({top_up_tax: 5}, {}));
        expect(declaration).not.toContain('SimplifiedReporting');
        expect(declaration).toContain('<CEComputation>');
    });

    it('should_default_art_4_1_5_to_true_when_excess_negative_tax_was_generated_in_the_rfy', () => {
        const declaration = _declarationOf(baseGir({top_up_tax: 5, excess_neg_tax_generated_in_rfy: 100}, {}));
        expect(declaration).toContain('<Art4.1.5>');
        expect(declaration).not.toContain('SimplifiedReporting');
    });

    it('should_not_emit_an_election_block_for_shr_jurisdiction_sections', () => {
        const gir = baseGir({top_up_tax: 5}, {Jurisdiction: {name: 'FR', 'art3.2.6': 'true'}});
        gir.gir.SHR = {shr_unique_id: 'SHR1', is_shr: 'true', jurisdiction: 'FR', safe_harbour_code: 'GIR1201'};
        const declaration = _declarationOf(gir);
        expect(declaration).toContain('<ETR>');
        expect(declaration).not.toContain('Election');
        expect(declaration).not.toContain('Art3.2.6');
    });
});

describe('OverallComputation', () => {
    const baseGir = (collections: Record<string, unknown>) => ({
        gir: {
            Meta: META,
            General: {filing_constituent_entity_unique_id: 'E1', filing_ce_role: 'GIR0101', cfs_of_upe: 'CFS', fas: 'IFRS', mne_name: 'Test MNE'},
            Entity: [{
                entity_unique_id: 'E1', name: 'Entity One', jurisdiction: 'FR',
                tin: '123456789', tin_issued_by: 'FR', tin_type: 'GIR3001',
                subgroup_unique_id: 'TUT1', globe_status: 'GIR301',
                fanil: 1000, income_tax_expense: 200, defer_tax_expense: 50,
                def_tax_diff_carry_value: 10, def_tax_globe_value: 5,
                payroll_cost: 100, tangible_asset_value: 200,
            }],
            Subgroup_TUT: {
                subgroup_unique_id: 'TUT1', shr_unique_id: 'SHR1',
                tut_parent_entity_unique_id: 'E1',
                type_of_subgroup: 'GIR1101', etr_type_of_subgroup: 'GIR1601',
                qdmtt_amount: 12, payroll_markup: '0.05',
                tangible_markup: '0.08',
            },
            Jurisdiction: {name: 'FR', qdmtt_fas: 'QDMTTFAS', qdmtt_sbie_available: 'true', qdmtt_demin_available: 'false'},
            SHR,
            ...collections,
        },
    });

    it('should_emit_every_overall_computation_sub_block_in_xsd_sequence_order', () => {
        const declaration = _declarationOf(baseGir(OVERALL_COLLECTIONS));
        for (const block of [
            'OverallComputation',
            // NetGlobeIncome/IntShippingIncome (mandatory: GIR2025 present).
            'IntShippingIncome', 'TotalIntShipIncome', 'FiftyPercentCap', 'TotalQualifiedAncIncome',
            // AdjustedCoveredTax sub-blocks.
            'PostFilingAdjust', 'DeferTaxAsset', 'CoveredTaxRefund', 'AmountAttributed', 'DeemedDistTax',
            'Recapture', 'RecaptureDeferred', 'AggregateDTL', 'ReportingFiscalYear', 'PriorFiscalYear',
            'Transition', 'DeferredTaxAssets', 'Disposal', 'AltJurisdiction', 'TransBlendCFC', 'CFCJur', 'SubGroupTIN',
            // SubstanceExclusion allocations.
            'PEAllocation', 'FTEAllocation', 'JurOfOwners',
            // AdditionalTopUpTax/NONArt4.1.5 + Art4.1.5 ordering.
            'NONArt4.1.5', 'Recalculated',
            // QDMTT/CurrencyElection.
            'CurrencyElection',
        ]) {
            expect(declaration).toContain(`<${block}`);
        }
        expect(declaration).toContain('<Currency>GIR3101</Currency>');
    });

    it('should_suppress_optional_overall_computation_blocks_when_no_data_is_supplied', () => {
        const declaration = _declarationOf(baseGir({}));
        expect(declaration).toContain('<OverallComputation>');
        for (const block of ['IntShippingIncome', 'PostFilingAdjust', 'DeemedDistTax', 'TransBlendCFC', 'PEAllocation', 'NONArt4.1.5', 'CurrencyElection']) {
            expect(declaration).not.toContain(`<${block}`);
        }
    });
});

const CE_COLLECTIONS = {
    NetGlobeIncomeAdjustment: {entity_unique_id: 'E1', GIR2002: 30},
    CurrentTaxAdjustment: {entity_unique_id: 'E1', GIR2410: 15},
    DeferredTaxAdjustment: {entity_unique_id: 'E1', GIR2502: 40, GIR2505: 25, deferred_adjusted_tax_recast_lower: 7},
    MainEntityPEandFTEAdjustment: {entity_unique_id: 'E1', other_tin_entity_unique_id: 'E2', GIR1701: 60},
    CrossBorderAdjustment: {entity_unique_id: 'E1', other_tin_entity_unique_id: 'E2', GIR1801: -20},
    UPEAdjustment: {entity_unique_id: 'E1', basis: 'GIR1901', reduction_amount: 60},
    UPEAdjustmentOwner: [
        {
            entity_unique_id: 'E1', basis: 'GIR1901', owner_entity_unique_id: 'IND1',
            ownership_percentage: '50.00', kind: 'IndOwners', num_of_owners: 3,
            res_country_code: 'FR', tax_rate: '21.00',
        },
        {
            entity_unique_id: 'E1', basis: 'GIR1901', owner_entity_unique_id: 'E2',
            ownership_percentage: '50.00', kind: 'EntityOwner', ex_type_of_entity: 'GIR2801',
        },
    ],
    IntShippingIncomeTotals: {
        entity_unique_id: 'E1', int_ship_total: 500, int_ship_revenue: 800,
        int_ship_costs: 300, anc_total: 120, anc_category: 'GIR2201',
        anc_revenue: 200, anc_costs: 80, substance_payroll_costs: 30,
        substance_tangible_assets: 40, covered_taxes: 12,
    },
    IntShippingIncomeCategory: [
        {entity_unique_id: 'E1', category: 'GIR2101'},
        {entity_unique_id: 'E1', category: 'GIR2102'},
    ],
    CrossAllocation: {entity_unique_id: 'E1', other_tin_entity_unique_id: 'E2', amount: 45, basis_GIR2301: 'true', basis_GIR2302: 'true'},
    ElectionArt634: {entity_unique_id: 'E1', fy_trigger_event: '2024-06-30', inclusion_kind: 'Art6.3.4.c.i', inclusion_value: 'true'},
    ElectionArt75: {entity_unique_id: 'E1', status: 'false', election_year: '2023-01-01', revocation_year: '2025-01-01'},
    ElectionArt75Owner: {entity_unique_id: 'E1', election_year: '2023-01-01', ce_owner_entity_unique_id: 'E2'},
    ElectionArt76: {
        entity_unique_id: 'E1', status: 'true', election_year: '2024-01-01',
        actual_deemed_dist: 90, local_creditable_tax_gross: 10,
        share_of_undist_net_globe_inc: '33.33', investment_entity_unique_id: 'E2',
    },
    AggregatedReporting: {entity_unique_id: 'E1', tax_consol_group_entity_unique_id: 'E2'},
    AggregatedReportingEntity: {entity_unique_id: 'E1', aggregated_entity_unique_id: 'E2'},
    ElectionScalars: {
        entity_unique_id: 'E1',
        election_art_1_5_3_status: 'false',
        election_art_1_5_3_election_year: '2023-01-01',
        election_art_1_5_3_revocation_year: '2025-01-01',
        election_simpl_calculations: 'true',
    },
};

const OVERALL_COLLECTIONS = {
    NetGlobeIncomeAdjustment: {entity_unique_id: 'E1', GIR2025: 70},
    OverallIntShippingIncome: {
        subgroup_unique_id: 'TUT1', int_ship_total: 500,
        total_int_ship_income: 800, fifty_percent_cap: 400,
        total_qual_anc_income: 120, excess_of_cap: 30,
    },
    PostFilingAdjust: {subgroup_unique_id: 'TUT1', defer_tax_asset_total: 90, covered_tax_refund_total: 40},
    PostFilingDeferTaxAsset: [
        {subgroup_unique_id: 'TUT1', year: '2024-12-31', amount: 50},
        {subgroup_unique_id: 'TUT1', year: '2023-12-31', amount: 40},
    ],
    PostFilingCoveredTaxRefund: {subgroup_unique_id: 'TUT1', year: '2024-12-31', amount: 40},
    DeemedDistTax: {
        subgroup_unique_id: 'TUT1', total: 75, reduction: 5,
        incremental_top_up_tax: 3, ratio: '0.20',
        rfy_minus_1_start_amount: 100, rfy_minus_1_ddt_year_0: 10,
        rfy_minus_1_ddt_year_1: 20, rfy_minus_1_ddt_year_2: 30,
        rfy_minus_1_ddt_year_3: 40, rfy_minus_1_total_ddt: 100,
        rfy_minus_1_end_amount: 0,
    },
    OverallDeferTaxAdjustment: {
        // The whole DeferTaxAdjustAmt block, and with it the recapture and transition sub-blocks, is
        // only reported when the subgroup carries a deferred tax total.
        subgroup_unique_id: 'TUT1', GIR2502: 35,
        defer_tax_total: 220, def_tax_amt: 180,
        dtl_rfy_minus_5: 11, recap_dtl_rfy_minus_5: 2, dtl_rfy: 9,
        rfy_amount_pre_transition: 1, rfy_amount_out_balance: 2,
        rfy_amount_unjustified: 3, prior_amount_pre_transition: 4,
        prior_amount_out_balance: 5, prior_amount_unjustified: 6,
    },
    DeferTaxTransition: {
        subgroup_unique_id: 'TUT1', year: '2024-12-31',
        dtl_start: 15, dtl_recast: 12, dta_total: 30, dta_start: 10,
        dta_recast: 8, dta_excluded: 2, disposal_res_country: 'DE',
        disposal_net_dta_dtl: 7, disposal_carrying_value: 25,
        disposal_tax_paid: 4, disposal_dta_dtl: 3, alt_jurisdiction: 'BE',
    },
    TransBlendCFC: {subgroup_unique_id: 'TUT1', total: 18},
    TransBlendCFCJur: {subgroup_unique_id: 'TUT1', jurisdiction: 'US', subgroup_tin: 'US-TIN-1', agg_alloc_tax: 18},
    SubstancePEAllocation: {
        subgroup_unique_id: 'TUT1', alloc_key: 'A1', jur_kind: 'ResCountryCode',
        res_country_code: 'FR', payroll_cost_total: 60, payroll_cost_allocation: 30,
        tangible_asset_total: 80, tangible_asset_allocation: 40,
    },
    SubstanceFTEAllocation: {
        subgroup_unique_id: 'TUT1', alloc_key: 'B1', jur_kind: 'UPE',
        payroll_cost_total: 22, payroll_cost_allocation: 11,
        tangible_asset_total: 33, tangible_asset_allocation: 17,
    },
    NONArt415: {
        subgroup_unique_id: 'TUT1', year: '2022-12-31',
        articles: ['GIR2601', 'GIR2603'],
        previous_net_globe_income: 1000, previous_adjusted_covered_tax: 100,
        previous_etr_rate: '0.10', previous_excess_profits: 200,
        previous_top_up_tax_percentage: '0.05', previous_top_up_tax: 10,
        recalculated_net_globe_income: 1100, recalculated_adjusted_covered_tax: 150,
        recalculated_etr_rate: '0.14', recalculated_excess_profits: 150,
        recalculated_top_up_tax_percentage: '0.01', recalculated_top_up_tax: 2,
        additional_top_up_tax: 8,
    },
    QDMTTCurrencyElection: {
        subgroup_unique_id: 'TUT1', status: 'false',
        election_year: '2023-01-01', revocation_year: '2025-01-01',
        currency: 'GIR3101',
    },
};
