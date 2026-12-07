import {
    CurrentAdjustedTaxCodes,
    DeferredAdjustedTaxCodes,
    type DeferredAdjustedTaxKey,
    EtrTypeofSubGroup,
    type ExcessNegativeTaxExpenseEntry,
    FinalAdjustedTaxCodes,
    type FinalAdjustedTaxKey,
    FinalToCurrentAdjustedTaxMapping,
    GloBEAdjustmentItemCodes,
    type GloBEAdjustmentItemKey,
    type InputTopUpTaxComputationSource,
    type TopUpTaxAggregate,
    type TopUpTaxAggregateOutput,
    type TopUpTaxComputationEntry,
    type TopUpTaxComputationEntryOutput
} from "./top-up-tax-computation.interface.ts";
import {type DeMinimisSimplifiedAmounts, DeMinimisSimplifiedYearKeys, type SubPerimeterSHR} from "../safe-harbour/safe-harbour.interface.ts";
import type {Scope} from "../scope/scope.ts";
import {type Election, type Entity, type SubPerimeter, SubPerimeterType} from "../scope/scope.interface.ts";
import {type PluriannualElection, PluriannualElectionDuration} from "../elections/elections.interface.ts";
import {isPluriannualElectionActive} from "../elections/elections.ts";
import {SafeHarbour, isDeMinimisCompatible} from "../safe-harbour/safe-harbour.ts";
import {type Money, sum, sub, mul, div, min, opp, clamp0, negClamp0, gt0, ge0, eq0, keysOf} from "../utils/money.ts";
import {logger} from "../../logger.ts";

export class TopUpTaxComputation {

    static minTaxRate = 0.15;

    readonly _scope: Scope;
    readonly _entityTUTentry: Map<Entity, TopUpTaxComputationEntryOutput>;
    readonly _tutEntries: TopUpTaxComputationEntryOutput[];
    readonly _excessNegativeTaxExpenseBySubPerimeterTutId: Map<string, ExcessNegativeTaxExpenseEntry>;

    readonly _safeHarbour: SafeHarbour;

    private _tutAggregatesSubject?: Promise<Map<SubPerimeter, Map<string, TopUpTaxAggregate>>>;
    private _deMinimisExcludedSubject?: Promise<Entity[]>;

    constructor(inputJson: InputTopUpTaxComputationSource, scope: Scope, safeHarbour: SafeHarbour, private _year: number) {
        this._scope = scope;
        this._safeHarbour = safeHarbour;
        this._tutEntries = this.setTUTEntriesOutputFromEntries(inputJson.pi2_top_up_tax_computation_entries ?? []);
        this._entityTUTentry = new Map<Entity, TopUpTaxComputationEntryOutput>();
        this._tutEntries.forEach(tutEntry => {
            const entity = this._scope.entityList.find(entity => entity.entity_id === tutEntry.entity_id)
            if (entity) {
                this._entityTUTentry.set(entity, tutEntry);
            } else {
                logger.warn(`pi2_top_up_tax_computation entry with entity_id "${tutEntry.entity_id}" does not match any scope entity; its amounts are ignored.`);
            }
        })
        this._excessNegativeTaxExpenseBySubPerimeterTutId = new Map<string, ExcessNegativeTaxExpenseEntry>();
        (inputJson.pi2_excess_negative_tax_expense_entries ?? []).forEach(entry => {
            this._excessNegativeTaxExpenseBySubPerimeterTutId.set(entry.sub_perimeter_tut_id, entry);
        });
        this._validateQDMTTLocalCurrency();
        // Feed de minimis exclusions to the SHR output for GIR1201 tagging.
        this._safeHarbour.setDeMinimisExcludedProvider(() => this.getDeMinimisExclusions());
        this._safeHarbour.setDeMinimisSimplifiedProvider(() => this.getDeMinimisSimplifiedAmounts());
    }

    // When a QDMTT jurisdiction declares a local_currency_iso3, the QDMTT must be returnable
    // in it: every entity of the jurisdiction must carry an amount in that currency.
    private _validateQDMTTLocalCurrency(): void {
        this._scope.elections
            .filter(election => election.has_QDMTT && election.local_currency_iso3)
            .forEach(election => {
                const currency = election.local_currency_iso3!;
                this._scope.entityList
                    .filter(entity => entity.tax_jurisdiction === election.tax_jurisdiction)
                    .forEach(entity => {
                        const entry = this._entityTUTentry.get(entity);
                        if (!entry) {
                            return;
                        }
                        const currencies = keysOf(...Object.values(entry) as Money[]);
                        if (!currencies.includes(currency)) {
                            throw new Error(`QDMTT jurisdiction "${election.tax_jurisdiction}" declares local currency "${currency}" but entity "${entity.entity_id}" has no amount in it (currencies: ${currencies.join(', ')}).`);
                        }
                    });
            });
    }

    get safeHarbour(): SafeHarbour {
        return this._safeHarbour;
    }

    get scope(): Scope {
        return this._scope;
    }

    get year(): number {
        return this._year;
    }

    public async getTUTOut(): Promise<TopUpTaxComputationEntryOutput[]> {
        const {tutEtr, tutEtrWithSafeHarbour} = await this.getEntitiesTUTAndETR();
        const subPerimeterJurisdictionEntities = await this._scope.getSubPerimeterJurisdictionEntities();
        const entities = [...subPerimeterJurisdictionEntities.values()]
            .flatMap(jurisdictionEntities => [...jurisdictionEntities.values()].flat());
        return entities.map(entity => {
            const tutEtrEntity = tutEtr.get(entity);
            const tutEtrSafeHarbour = tutEtrWithSafeHarbour.get(entity);
            // De minimis excluded entities keep their line but carry no computed TUT/ETR.
            const computed = tutEtrEntity
                ? {
                    top_up_tax_generated: sum(tutEtrSafeHarbour?.tutPositive, tutEtrSafeHarbour?.tutNegative),
                    top_up_tax_generated_no_safe_harbour: sum(tutEtrEntity.tutPositive, tutEtrEntity.tutNegative),
                    top_up_tax_generated_positive: tutEtrSafeHarbour?.tutPositive,
                    top_up_tax_generated_no_safe_harbour_positive: tutEtrEntity.tutPositive,
                    top_up_tax_generated_negative: tutEtrSafeHarbour?.tutNegative,
                    top_up_tax_generated_no_safe_harbour_negative: tutEtrEntity.tutNegative,
                    etr: tutEtrSafeHarbour?.etr,
                    etr_no_safe_harbour: tutEtrEntity.etr
                }
                : {};
            return Object.assign(computed, this._entityTUTentry.get(entity)) as TopUpTaxComputationEntryOutput;
        })
    }

    public getTUTEntriesForEntity(entity: Entity): TopUpTaxComputationEntryOutput|undefined {
        return this._entityTUTentry.get(entity);
    }

    public async getTUTAggregatesOut(): Promise<TopUpTaxAggregateOutput[]> {
        const ret: TopUpTaxAggregateOutput[] = [];
        const [aggregates, shrById, subPerimeterJurisdictionEntities, safeHarbourOuts] = await Promise.all([
            this.getTUTAggregates(),
            this._safeHarbour.getSubPerimeterSHRById(),
            this._scope.getSubPerimeterJurisdictionEntities(),
            this._safeHarbour.getSafeHarbourOut()
        ]);
        const shrIdByEntityId = new Map(safeHarbourOuts.map(s => [s.entity_id, s.sub_perimeter_shr_id]));
        aggregates.forEach((aggregate, subPerimeter) => {
            aggregate.forEach((tutAggregate, jurisdiction) => {
                const entities = subPerimeterJurisdictionEntities.get(subPerimeter)?.get(jurisdiction) ?? [];
                const sub_perimeter_shr_id = entities
                    .map(entity => shrIdByEntityId.get(entity.entity_id))
                    .find(id => id) ?? '';
                ret.push({...tutAggregate,
                    sub_perimeter_jurisdiction_id: subPerimeter.sub_perimeter_id + ' - ${' + jurisdiction + '}',
                    sub_perimeter_tut_id: `${subPerimeter.sub_perimeter_id}_\${${jurisdiction}}`,
                    sub_perimeter_shr_id,
                    tax_jurisdiction: jurisdiction,
                    etr_typeof_sub_group: this.getEtrTypeofSubGroup(subPerimeter, jurisdiction, shrById)
                });
            });
        });
        return ret;
    }

    public getEtrTypeofSubGroup(subPerimeter: SubPerimeter, jurisdiction: string, shrById: Map<string, SubPerimeterSHR>): EtrTypeofSubGroup {
        const is_SHR = shrById.get(`${subPerimeter.sub_perimeter_id}_\${${jurisdiction}}`)?.is_SHR ?? false;
        switch (subPerimeter.sub_perimeter_type) {
            case SubPerimeterType.MOMNE:
                return EtrTypeofSubGroup['GIR1602 - Minority-Owned Subgroup'];
            case SubPerimeterType.MOCE:
                return EtrTypeofSubGroup['GIR1603 - Standalone MOCEs'];
            case SubPerimeterType.IVJUR:
                return EtrTypeofSubGroup['GIR1604 - Investment Entities'];
            case SubPerimeterType.JV:
                return is_SHR
                    ? EtrTypeofSubGroup['GIR1608 - Transitional CbCR Safe Harbour - JV Group']
                    : EtrTypeofSubGroup['GIR1605 - JV Group'];
            default: // MAIN
                return is_SHR
                    ? EtrTypeofSubGroup['GIR1607 - Transitional CbCR Safe Harbour - Constituent Entities']
                    : EtrTypeofSubGroup['GIR1601 - Constituent Entities'];
        }
    }

    private setTUTEntriesOutputFromEntries(entries: TopUpTaxComputationEntry[]): TopUpTaxComputationEntryOutput[] {
        return entries.map(e => {
            const out = Object.assign({}, e) as TopUpTaxComputationEntryOutput;
            this._applyEntryLevelElections(out);
            out.FANIL_adjustments_main_entity_PE_and_FTE = sum(e.main_entity_PE_and_FTE_addition, e.main_entity_PE_and_FTE_reduction);
            out.FANIL_adjustments_cross_border_adjustments = sum(e.cross_border_adjustments_addition, e.cross_border_adjustments_reduction);
            out.FANIL_adjustments_UPE_adjustments = sum(e.UPE_adjustments_addition, e.UPE_adjustments_reduction);
            out.adjusted_FANIL = sum(
                e.FANIL,
                out.FANIL_adjustments_main_entity_PE_and_FTE,
                out.FANIL_adjustments_cross_border_adjustments,
                out.FANIL_adjustments_UPE_adjustments,
            );
            out.globe_income_or_loss = sum(
                out.adjusted_FANIL,
                ...GloBEAdjustmentItemCodes.map(code => out[`adjustment_item_${code}`]),
            );
            out.globe_income = clamp0(out.globe_income_or_loss);
            out.globe_loss = negClamp0(out.globe_income_or_loss);
            out.income_tax_adjustment_cross_allocation = sum(e.cross_allocation_addition, e.cross_allocation_reduction);
            out.adjusted_income_tax = sum(e.income_tax, out.income_tax_adjustment_cross_allocation);
            out.adjusted_covered_tax = sum(
                out.adjusted_income_tax,
                ...CurrentAdjustedTaxCodes.map(code => out[`current_tax_adjustment_${code}`]),
            );
            out.deferred_tax_adjustment_total = sum(
                e.deferred_tax_expense,
                ...DeferredAdjustedTaxCodes.map(code => out[`deferred_adjusted_tax_${code}`]),
                e.recast_higher,
                e.recast_lower,
            );
            return out;
        })
    }

    private _getElectionForJurisdiction(jurisdiction: string): Election | undefined {
        return this._scope.elections.find(election => election.tax_jurisdiction === jurisdiction);
    }

    // Applies the annual jurisdiction elections that zero out per-entity adjustment
    // inputs. Zeroing a current code (GIR24xx) propagates to its mapped final code (GIR27xx).
    private _applyEntryLevelElections(entry: TopUpTaxComputationEntryOutput): void {
        const entity = this._scope.entityList.find(e => e.entity_id === entry.entity_id);
        const election = entity ? this._getElectionForJurisdiction(entity.tax_jurisdiction) : undefined;
        // Art3.2.6 (default false): when not elected, zero the Net Asset Gain adjustments.
        if (!(election?.['Art3.2.6'] ?? false)) {
            entry['adjustment_item_GIR2016'] = 0;
            entry['current_tax_adjustment_GIR2411'] = 0;
        }
        // Art4.6.1 (default false): when not elected, zero the post-filing adjustment.
        if (!(election?.['Art4.6.1'] ?? false)) {
            entry['current_tax_adjustment_GIR2410'] = 0;
        }
        // Art3.2.1 (entity-level, default false): when elected, zero GIR2011.
        if (entity?.['Art3.2.1'] === true) {
            entry['adjustment_item_GIR2011'] = 0;
        }
        // 5-year elections (default false): zero the related adjustment item unless
        // the election is active for the computation year.
        if (!this._isFiveYearElectionActive(election?.['Art3.2.2'])) {
            entry['adjustment_item_GIR2012'] = 0;
        }
        if (!this._isFiveYearElectionActive(election?.['Art3.2.5'])) {
            entry['adjustment_item_GIR2015'] = 0;
        }
        if (!this._isFiveYearElectionActive(election?.['Art3.2.8'])) {
            entry['adjustment_item_GIR2018'] = 0;
        }
    }

    private _isFiveYearElectionActive(election: PluriannualElection | undefined): boolean {
        return election !== undefined &&
            isPluriannualElectionActive(election, this._year, PluriannualElectionDuration.FIVE_YEARS);
    }

    private _getTUTEntriesForEntities(entities: Entity[]): (TopUpTaxComputationEntryOutput|undefined)[] {
        return entities.map(entity => this._entityTUTentry.get(entity));
    }

    public async getTUTAggregates(): Promise<Map<SubPerimeter, Map<string, TopUpTaxAggregate>>> {
        return this._tutAggregatesSubject ??= (async () => {
            const subPerimeterJurisdictionEntities = await this._scope.getSubPerimeterJurisdictionEntities();
            const ret = new Map<SubPerimeter, Map<string, TopUpTaxAggregate>>();
            subPerimeterJurisdictionEntities.forEach((jurisdictionEntities, subPerimeter) => {
                ret.set(subPerimeter, new Map<string, TopUpTaxAggregate>());
                jurisdictionEntities.forEach((entities, jurisdiction) => {
                    ret.get(subPerimeter)?.set(jurisdiction, this._buildTUTAggregate(subPerimeter, jurisdiction, entities));
                });
            });
            return ret;
        })();
    }

    private _buildTUTAggregate(subPerimeter: SubPerimeter, jurisdiction: string, entities: Entity[]): TopUpTaxAggregate {
        const tutEntries = this._getTUTEntriesForEntities(entities);
        const sub_perimeter_tut_id = `${subPerimeter.sub_perimeter_id}_\${${jurisdiction}}`;

        const totals = this._buildAggregateTotals(tutEntries, jurisdiction);
        const excess = this._computeExcessNegativeTaxExpense(
            sub_perimeter_tut_id, jurisdiction, totals.net_globe_income, totals.net_globe_loss,
            totals.adjusted_covered_tax_before_excess_negative_tax_expense
        );
        const adjustmentItems = this._buildGloBEAdjustmentItemAggregate(tutEntries);
        const finalAdjustedTax = this._buildFinalAdjustedTaxAggregate(tutEntries, excess.generated_in_RFY, excess.utilized_in_RFY);
        const deferredAdjustedTax = this._buildDeferredAdjustedTaxAggregate(tutEntries);
        const deferredTax = this._buildDeferredTaxBlock(tutEntries, deferredAdjustedTax);

        return {
            ...adjustmentItems,
            ...finalAdjustedTax,
            ...deferredAdjustedTax,
            ...totals,
            ...excess,
            ...deferredTax,
            additional_TUT: this._getAdditionalTUT(tutEntries),
            domestic_TUT: 0, // Computed in _getTUTForTUTAggregate.
            etr: this._getETRForTopUpTaxAggregate(excess.adjusted_covered_tax, totals.net_globe_income),
            outstanding_balance: this._getOutstandingBalance(tutEntries, jurisdiction),
        };
    }

    // Art3.2.1.c (5-year): qualified ownership interest outstanding balance,
    // zeroed when the election is not active for the computation year.
    private _getOutstandingBalance(tutEntries: (TopUpTaxComputationEntryOutput|undefined)[], jurisdiction: string): Money {
        if (!this._isFiveYearElectionActive(this._getElectionForJurisdiction(jurisdiction)?.['Art3.2.1.c'])) {
            return 0;
        }
        return sub(
            sum(
                this._getTotalForTag(tutEntries, 'qual_owner_intent_balance'),
                this._getTotalForTag(tutEntries, 'qual_owner_intent_additions'),
            ),
            this._getTotalForTag(tutEntries, 'qual_owner_intent_reductions'),
        );
    }

    private _buildAggregateTotals(tutEntries: (TopUpTaxComputationEntryOutput|undefined)[], jurisdiction: string) {
        const globe_income_or_loss = this._getTotalForTag(tutEntries, 'globe_income_or_loss');
        const tangible_assets = this._getTotalForTag(tutEntries, 'tangible_assets');
        const payroll_costs = this._getTotalForTag(tutEntries, 'payroll_costs');
        const net_globe_income = clamp0(globe_income_or_loss);
        const net_globe_loss = negClamp0(globe_income_or_loss);
        const election = this._getElectionForJurisdiction(jurisdiction);
        // Art5.3.1 (default false): when elected, the SBIE is forced to 0.
        const substance_based_income_exclusion = (election?.['Art5.3.1'] ?? false)
            ? 0
            : this._getSubstanceBasedIncomeExclusion(payroll_costs, tangible_assets, election?.negative_offset_on_SBIE_rates);
        const income_tax_expense = this._getTotalForTag(tutEntries, 'adjusted_income_tax');
        const adjusted_covered_tax_before_excess_negative_tax_expense = sum(
            income_tax_expense,
            ...CurrentAdjustedTaxCodes.map(code => this._getTotalForTag(tutEntries, `current_tax_adjustment_${code}`)),
        );
        return {
            FANIL: this._getTotalForTag(tutEntries, 'FANIL'),
            adjusted_FANIL: this._getTotalForTag(tutEntries, 'adjusted_FANIL'),
            globe_income_or_loss,
            net_globe_income,
            net_globe_loss,
            tangible_assets,
            payroll_costs,
            income_tax_expense,
            adjusted_covered_tax_before_excess_negative_tax_expense,
            substance_based_income_exclusion,
            excess_profit: clamp0(sub(net_globe_income, substance_based_income_exclusion)),
        };
    }

    private _computeExcessNegativeTaxExpense(
        sub_perimeter_tut_id: string,
        jurisdiction: string,
        net_globe_income: Money,
        net_globe_loss: Money,
        adjusted_covered_tax_before_excess_negative_tax_expense: Money,
    ) {
        const excessEntry = this._excessNegativeTaxExpenseBySubPerimeterTutId.get(sub_perimeter_tut_id);
        const prior_year_balance = excessEntry?.prior_year_balance ?? 0;
        const utilized_in_RFY_override_input = excessEntry?.utilized_in_RFY_override_input ?? Infinity;
        // Art4.1.5 (default true): sub-perimeter-TUT election_4_1_5 overrides the jurisdiction election.
        const election_4_1_5 = excessEntry?.election_4_1_5
            ?? this._getElectionForJurisdiction(jurisdiction)?.['Art4.1.5']
            ?? true;
        const utilized_in_RFY_auto = clamp0(
            min(
                prior_year_balance,
                sub(mul(TopUpTaxComputation.minTaxRate, net_globe_income), adjusted_covered_tax_before_excess_negative_tax_expense)
            )
        );
        const utilized_in_RFY = min(utilized_in_RFY_auto, utilized_in_RFY_override_input);
        let generated_in_RFY: Money = 0;
        if (gt0(net_globe_loss)) {
            generated_in_RFY = opp(min(0, sum(adjusted_covered_tax_before_excess_negative_tax_expense, mul(net_globe_loss, TopUpTaxComputation.minTaxRate))));
        } else if (ge0(net_globe_income) && election_4_1_5) {
            generated_in_RFY = opp(min(0, adjusted_covered_tax_before_excess_negative_tax_expense));
        }
        return {
            prior_year_balance,
            utilized_in_RFY_override_input,
            election_4_1_5,
            utilized_in_RFY_auto,
            utilized_in_RFY,
            generated_in_RFY,
            remaining: sum(sub(prior_year_balance, utilized_in_RFY), generated_in_RFY),
            adjusted_covered_tax: sum(adjusted_covered_tax_before_excess_negative_tax_expense, utilized_in_RFY, generated_in_RFY),
        };
    }

    private _buildGloBEAdjustmentItemAggregate(tutEntries: (TopUpTaxComputationEntryOutput|undefined)[]): Record<GloBEAdjustmentItemKey, Money> {
        return GloBEAdjustmentItemCodes.reduce((acc, code) => {
            const key: GloBEAdjustmentItemKey = `adjustment_item_${code}`;
            acc[key] = this._getTotalForTag(tutEntries, key);
            return acc;
        }, {} as Record<GloBEAdjustmentItemKey, Money>);
    }

    private _buildFinalAdjustedTaxAggregate(
        tutEntries: (TopUpTaxComputationEntryOutput|undefined)[],
        generated_in_RFY: Money,
        utilized_in_RFY: Money,
    ): Record<FinalAdjustedTaxKey, Money> {
        return FinalAdjustedTaxCodes.reduce((acc, code) => {
            const key: FinalAdjustedTaxKey = `final_adjusted_tax_${code}`;
            const sourceCode = FinalToCurrentAdjustedTaxMapping[code];
            if (sourceCode !== null) {
                acc[key] = this._getTotalForTag(tutEntries, `current_tax_adjustment_${sourceCode}`);
            } else if (code === 'GIR2719') {
                acc[key] = generated_in_RFY;
            } else if (code === 'GIR2720') {
                acc[key] = utilized_in_RFY;
            } else {
                acc[key] = 0; // GIR2702 — formula placeholder
            }
            return acc;
        }, {} as Record<FinalAdjustedTaxKey, Money>);
    }

    private _buildDeferredAdjustedTaxAggregate(tutEntries: (TopUpTaxComputationEntryOutput|undefined)[]): Record<DeferredAdjustedTaxKey, Money> {
        return DeferredAdjustedTaxCodes.reduce((acc, code) => {
            const key: DeferredAdjustedTaxKey = `deferred_adjusted_tax_${code}`;
            acc[key] = this._getTotalForTag(tutEntries, key);
            return acc;
        }, {} as Record<DeferredAdjustedTaxKey, Money>);
    }

    private _buildDeferredTaxBlock(
        tutEntries: (TopUpTaxComputationEntryOutput|undefined)[],
        deferredAdjustedTaxAggregate: Record<DeferredAdjustedTaxKey, Money>,
    ) {
        const deferred_tax_amount = this._getTotalForTag(tutEntries, 'deferred_tax_expense');
        const diff_carry_value = this._getTotalForTag(tutEntries, 'diff_carry_value');
        const globe_value = this._getTotalForTag(tutEntries, 'globe_value');
        const recast_higher = this._getTotalForTag(tutEntries, 'recast_higher');
        const recast_lower = this._getTotalForTag(tutEntries, 'recast_lower');
        const before_recast_adjustment = sum(deferred_tax_amount, opp(diff_carry_value), globe_value);
        const total_adjustment = sum(
            ...DeferredAdjustedTaxCodes.map(code => deferredAdjustedTaxAggregate[`deferred_adjusted_tax_${code}`]));
        const pre_recast = sum(before_recast_adjustment, total_adjustment);
        return {
            deferred_tax_amount,
            diff_carry_value,
            globe_value,
            before_recast_adjustment,
            total_adjustment,
            pre_recast,
            recast_higher,
            recast_lower,
            deferred_tax_adjustment_total: sum(pre_recast, recast_higher, recast_lower), // Does not correspond to OECD doc, however incoherence in doc between CE computation and Overall computation (one substract recast higher, the other adds it)
        };
    }

    private _getTotalForTag(tutEntries: (TopUpTaxComputationEntryOutput|undefined)[], tag: Exclude<keyof TopUpTaxComputationEntryOutput, 'entity_id'>): Money {
        return sum(...tutEntries.map(b => b?.[tag]));
    }

    private _getAdditionalTUT(tutEntries: (TopUpTaxComputationEntry|undefined)[]): Money {
        return sum(...tutEntries.map(b => b?.additional_TUT));
    }

    private _entityDomesticTUT(entity: Entity, baseBeforeDMTT: Money, autoQDMTT: boolean): Money {
        const override = this._entityTUTentry.get(entity)?.domestic_TUT_override;
        if (override !== undefined && override !== null) {
            return override;
        }
        return autoQDMTT ? baseBeforeDMTT : 0;
    }

    private _getSubstanceBasedIncomeExclusion(payroll_costs: Money, tangible_assets: Money, negativeOffsetOnSBIERates?: number): Money {
        const {routineX1_rate, routineX2_rate} = SafeHarbour.getSBIERoutineRates(this._year, negativeOffsetOnSBIERates);
        return clamp0(sum(
            mul(routineX1_rate, payroll_costs),
            mul(routineX2_rate, tangible_assets),
        ));
    }

    public getDeMinimisSimplifiedAmounts(): Map<Entity, DeMinimisSimplifiedAmounts> {
        const ret = new Map<Entity, DeMinimisSimplifiedAmounts>();
        this._entityTUTentry.forEach((entry, entity) => {
            ret.set(entity, DeMinimisSimplifiedYearKeys.reduce((acc, key) => {
                acc[key] = entry[key];
                return acc;
            }, {} as DeMinimisSimplifiedAmounts));
        });
        return ret;
    }

    public async getDeMinimisExclusions(): Promise<Entity[]> {
        return this._deMinimisExcludedSubject ??= (async () => {
            const subPerimeterJurisdictionEntities = await this._scope.getSubPerimeterJurisdictionEntities();
            const entitiesList = this._getDeMinimisGroup(subPerimeterJurisdictionEntities);
            const excludedEntities = entitiesList.filter(entities =>
                isDeMinimisCompatible(this._getTUTEntriesForEntities(entities))).flat();
            return excludedEntities;
        })();
    }

    private _getDeMinimisGroup(subPerimeterJurisdictionEntities: Map<SubPerimeter, Map<string, Entity[]>>): Entity[][] {
        const jurisdictionTypeSubPerimeters = new Map<string, Map<SubPerimeterType, Entity[]>>;
        [...subPerimeterJurisdictionEntities.entries()].forEach(([subPerimeter, jurisdictionEntities]) => {
            [...jurisdictionEntities.entries()].forEach(([jurisdiction, entities]) => {
                if (this._scope.elections.find(jurisdictionElection => jurisdictionElection.tax_jurisdiction === jurisdiction)?.exclusion_de_minimis) {
                    if (!jurisdictionTypeSubPerimeters.has(jurisdiction)) {
                        jurisdictionTypeSubPerimeters.set(jurisdiction, new Map<SubPerimeterType, Entity[]>());
                    }
                    if (subPerimeter.sub_perimeter_type === SubPerimeterType.MAIN ||
                        subPerimeter.sub_perimeter_type === SubPerimeterType.MOCE ||
                        subPerimeter.sub_perimeter_type === SubPerimeterType.MOMNE) {
                        jurisdictionTypeSubPerimeters.get(jurisdiction)?.set(SubPerimeterType.MAIN,
                            jurisdictionTypeSubPerimeters.get(jurisdiction)?.get(SubPerimeterType.MAIN)?.concat(entities) ?? entities.concat([]));
                    } else if (subPerimeter.sub_perimeter_type === SubPerimeterType.JV) {
                        jurisdictionTypeSubPerimeters.get(jurisdiction)?.set(SubPerimeterType.JV,
                            jurisdictionTypeSubPerimeters.get(jurisdiction)?.get(SubPerimeterType.JV)?.concat(entities) ?? entities.concat([]));
                    }
                }
            });
        });
        return [...jurisdictionTypeSubPerimeters.values()].map((typeSubPerimeters) => (
                [...typeSubPerimeters.values()].map((entities) => (entities as Entity[]))
            )).flat(1);
    }

    public async getEntitiesTUTAndETR(): Promise<{tutEtr: Map<Entity, { tutPositive: Money, tutNegative?: Money, etr: Money }>, tutEtrWithSafeHarbour: Map<Entity, { tutPositive: Money, tutNegative?: Money, etr: Money }>}> {
        let tutEtr = new Map<Entity, { tutPositive: Money, tutNegative?: Money, etr: Money }>();
        const subPerimeterJurisdictionTUTAggregates = await this.getTUTAggregates();
        const subPerimeterJurisdictionEntities = await this._scope.getSubPerimeterJurisdictionEntities();
        const deMinimisExcluded = await this.getDeMinimisExclusions();
        subPerimeterJurisdictionTUTAggregates.forEach((jurisdictionAggregates, subPerimeter) => {
            jurisdictionAggregates.forEach((tutAggregate, jurisdiction) => {
                const entities = subPerimeterJurisdictionEntities.get(subPerimeter)?.get(jurisdiction);
                if (entities && !entities.every(entity => deMinimisExcluded.includes(entity))) {
                    tutEtr = new Map<Entity, { tutPositive: Money, tutNegative?: Money, etr: Money }>([...tutEtr.entries(), ...this._getTUTForTUTAggregate(tutAggregate, entities).entries()]);
                }
            })
        });
        const tutEtrWithSafeHarbour = new Map<Entity, { tutPositive: Money, tutNegative?: Money, etr: Money }>();
        const safeHarbourOuts = await this._safeHarbour.getSafeHarbourOut();
        const shrById = await this._safeHarbour.getSubPerimeterSHRById();
        tutEtr.forEach((tutValues, entity) => {
            const safeHarbourOut = safeHarbourOuts.find(s => s.entity_id === entity.entity_id);
            const safeHarbour = safeHarbourOut ? shrById.get(safeHarbourOut.sub_perimeter_shr_id)?.safe_harbour : undefined;
            if (safeHarbour === undefined || safeHarbour.length === 0) {
                tutEtrWithSafeHarbour.set(entity, tutValues);
            }
        })
        return {tutEtr, tutEtrWithSafeHarbour};
    }

    private _getTUTForTUTAggregate(tutAggregate: TopUpTaxAggregate, entities: Entity[]): Map<Entity, { tutPositive: Money, tutNegative?: Money, etr: Money }> {
        const beforeDMTT = gt0(tutAggregate.net_globe_income)
            ? this._getTUTForNetGlobeIncomePositive(tutAggregate, entities)
            : this._getTUTForNetGlobeIncomeZero(tutAggregate, entities);

        const election = entities[0]?.tax_jurisdiction ? this._getElectionForJurisdiction(entities[0].tax_jurisdiction) : undefined;
        const autoQDMTT = Boolean(election?.has_QDMTT && election?.auto_QDMTT);

        let positiveBeforeDMTT: Money = 0, negativeBeforeDMTT: Money = 0, domesticTUT: Money = 0, finalTUT: Money = 0;
        const result = new Map<Entity, { tutPositive: Money, tutNegative?: Money, etr: Money }>();

        // Credit each entity's Domestic Top-up Tax against its own pre-DMTT top-up.
        beforeDMTT.forEach((tut, entity) => {
            const base = tutAggregate.election_4_1_5 ? tut.tutPositive : sum(tut.tutPositive, tut.tutNegative);
            const domestic = this._entityDomesticTUT(entity, base, autoQDMTT);
            const final = clamp0(sub(base, domestic));
            positiveBeforeDMTT = sum(positiveBeforeDMTT, tut.tutPositive);
            negativeBeforeDMTT = sum(negativeBeforeDMTT, tut.tutNegative);
            domesticTUT = sum(domesticTUT, domestic);
            finalTUT = sum(finalTUT, final);
            result.set(entity, {tutPositive: final, tutNegative: 0, etr: tutAggregate.etr});
        });

        tutAggregate.tut_etr_positive_before_DMTT = positiveBeforeDMTT;
        tutAggregate.tut_etr_negative_before_DMTT = negativeBeforeDMTT;
        tutAggregate.tut_etr_before_DMTT = sum(positiveBeforeDMTT, negativeBeforeDMTT);
        tutAggregate.domestic_TUT = domesticTUT;
        tutAggregate.tut = finalTUT;

        return result;
    }

    private _getETRForTopUpTaxAggregate(adjusted_covered_tax: Money, net_globe_income: Money): Money {
        /*
        const yearlyDTAConsumption = Math.min(
            Math.max(0, adjusted_covered_tax),
            Math.min(TopUpTaxComputation.minTaxRate * globe_income_or_loss, 0) // TODO Globe loss DTA
        )*/
        return div(adjusted_covered_tax, net_globe_income);
    }

    private _getTUTForNetGlobeIncomePositive(tutAggregate: TopUpTaxAggregate, entities: Entity[]): Map<Entity, {tutPositive: Money, tutNegative: Money}> {
        const tutEntries = this._getTUTEntriesForEntities(entities);
        const excessProfit = clamp0(sub(tutAggregate.net_globe_income, tutAggregate.substance_based_income_exclusion));
        const subPerimeterJurisdictionTUTPositive = clamp0(
            sum(
                mul(clamp0(sub(TopUpTaxComputation.minTaxRate, clamp0(tutAggregate.etr))), excessProfit),
                tutAggregate.additional_TUT,
            )
        );
        const subPerimeterJurisdictionTUTNegative = clamp0(mul(negClamp0(tutAggregate.etr), excessProfit));
        const globeIncomeTotalEntities = sum(...tutEntries.map(b => clamp0(b?.globe_income)));
        return new Map(tutEntries.map((tutEntry, index) => [entities[index], {
            tutPositive: mul(div(clamp0(tutEntry?.globe_income), globeIncomeTotalEntities), subPerimeterJurisdictionTUTPositive),
            tutNegative: mul(div(clamp0(tutEntry?.globe_income), globeIncomeTotalEntities), subPerimeterJurisdictionTUTNegative),
        }]));
    }

    private _getTUTForNetGlobeIncomeZero(tutAggregate: TopUpTaxAggregate, entities: Entity[]): Map<Entity, {tutPositive: Money, tutNegative?: Money}> {
        const tutEntries = this._getTUTEntriesForEntities(entities);
        const globeIncome = sum(...tutEntries.map(b => clamp0(b?.globe_income)));
        const totalAdditionalTUT = clamp0(
            sub(
                opp(min(0, tutAggregate?.adjusted_covered_tax ?? 0)),
                mul(TopUpTaxComputation.minTaxRate, tutAggregate?.net_globe_loss),
            )
        );
        const sumAdditionalTUT = sum(...tutEntries.map(tutEntry => tutEntry?.additional_TUT)); // TODO : en fonction de la même fonction
        return new Map(tutEntries.map((tutEntry, index) => {
            const ratio: Money = eq0(sumAdditionalTUT) ? (1 / entities.length) : div(tutEntry?.additional_TUT, sumAdditionalTUT); // TODO Allocation key ?
            const additionalTUT = mul(totalAdditionalTUT, ratio);
            if (gt0(tutEntry?.globe_income)) {
                return [entities[index], {tutPositive: sum(additionalTUT, mul(div(clamp0(tutEntry?.globe_income), globeIncome), tutAggregate?.additional_TUT))}];
            } else {
                return [entities[index], {tutPositive: additionalTUT}]; // TODO past year
            }
        }));
    }

}
