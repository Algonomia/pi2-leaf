<?xml version="1.0" encoding="UTF-8"?>
<!--
________________________________________________________________________________
    GIR DECLARATION FORMAT TRANSFORMATION

    Transforms the flat GIR source XML (3-level structure) into the GLOBE_OECD
    declaration (Pillar 2 GloBE Information Return).

SOURCE XML STRUCTURE (3 levels only):
________________________________________________________________________________

/gir                                        [ROOT]
    |
    +.. /Meta                               [SEGMENTATION: single record]
    |       /start                        xsd:date
    |       /end                          xsd:date
    |       /currency                     iso:currencyCode
    |       /timestamp                    xsd:dateTime
    |       /LocalCurrencies
    |           /jurisdiction
    |           /currency
    |
    +.. /General                            [SEGMENTATION: single record]
    |       /filing_constituent_entity_unique_id
    |       /filing_ce_role               GIR0101-GIR0105
    |       /cfs_of_upe                   string
    |       /fas                          string
    |       /mne_name                     string
    |       /unreport_change              string
    |       /pillar2_id                   string (GB only: HMRC PLR reference, SendingEntityIN)
    |
    +.. /AdditionalInfo                     [one per labelled additional info column]
    |       /description                  column label
    |       /text | /amount | /percentage | /boolean
    |
    +.. /Entity                             [SEGMENTATION: by entity_unique_id]
    |       /entity_unique_id, /name, /jurisdiction
    |       /tin, /tin_issued_by, /tin_type (GIR3001-GIR3006)
    |       /ownership_type (GIR801-GIR806)
    |       /is_upe, /is_excluded_entity
    |       /excluded_upe_status (GIR601-GIR606), /excluded_entity_type (GIR1001-GIR1008)
    |       /excluded_entity_change (GIR0401-GIR0403)
    |       /globe_status (GIR0501-GIR0514)
    |       /art_10_3_5, /apply_qiir, /pope_ipe (GIR0601|GIR0602)
    |       /has_qiir_exception, /qiir_exception_art_2_1_3, /qiir_exception_art_2_1_5
    |       /qiir_exception_tin_entity_unique_id
    |       /apply_qutpr, /art_9_3, /qutpr_agg_ownership, /qutpr_upe_ownership
    |       /fanil
    |       /simplified_income_tax        (TransitionalCbCRSafeHarbour/IncomeTax)
    |       /income_tax_expense               (AdjustedIncomeTax/IncomeTax)
    |       /other_fas, /revenue, /profit
    |       /payroll_cost, /tangible_asset_value
    |       /topup_tax
    |       /adjusted_fanil, /adjusted_income_tax
    |
    +.. /Jurisdiction                       [SEGMENTATION: by name]
    |       /name
    |       /rules (GIR201-5)             joined onto each Entity by jurisdiction
    |       /utpr_attribution_*           UTPR attribution fields
    |       /local_currency
    |       /qdmtt_fas, /qdmtt_min_rate, /qdmtt_basis_for_blending
    |       /qdmtt_sbie_available, /qdmtt_demin_available
    |       ETR elections (joined onto each Subgroup_TUT by jurisdiction):
    |       /art3.2.6, /art4.1.5, /art4.6.1, /art5.3.1
    |       /art3.2.2{,_election_year,_revocation_year}
    |       /art3.2.5{,_election_year,_revocation_year}
    |       /art3.2.8{,_election_year,_revocation_year}
    |       /no_def_tax_allocation{,_election_year,_revocation_year}
    |       /art4.5{,_election_year,_revocation_year}
    |       /art3.2.1.c{,_election_year,_revocation_year,
    |                   _qual_owner_intent_balance,_additions,_reductions,_outstanding_balance}
    |       /simplified_reporting
    |
    +.. /Ownership                          [SEGMENTATION: by owned_unique_id + owner_unique_id]
    |       /owned_unique_id, /owner_unique_id
    |       /percentage
    |
    +.. /Subgroup_TUT                       [SEGMENTATION: by subgroup_unique_id]
    |       /subgroup_unique_id, /shr_unique_id, /tut_parent_entity_unique_id, /jurisdiction
    |       /etr_type_of_subgroup (GIR1601-GIR1609)   ETRTypeofSubGroup_EnumType (GLoBETax/ETR/SubGroup)
    |       /type_of_subgroup (GIR1101-GIR1106)       TypeofSubGroup_EnumType (Summary/Subgroup)
    |       /qdmtt_amount
    |       /excess_neg_tax_prior_year_balance, /excess_neg_tax_generated_in_rfy
    |       /excess_neg_tax_utilized_in_rfy, /excess_neg_tax_remaining
    |       /additional_tut_art_415_adjusted_covered_tax, /additional_tut_art_415_globe_loss
    |       /additional_tut_art_415_expected_act, /additional_tut_art_415_additional_tut
    |       /sbie_not_applicable
    |       /payroll_markup, /tangible_markup
    |       /fanil, /adjusted_fanil, /net_globe_income_total
    |       /income_tax_expense, /adjusted_covered_tax_total
    |       /etr_rate, /top_up_tax_percentage, /excess_profits
    |       /payroll_cost_total, /tangible_asset_total
    |       /substance_exclusion_total, /top_up_tax
    |       /summary_rec_jurisdictions            string[]   (RecJurCode_Summary, per sub-perimeter)
    |       /jurisdictions_with_taxing_rights     string[]
    |
    +.. /SHR                                [SEGMENTATION: by shr_unique_id]
    |       /shr_unique_id, /jurisdiction
    |       /is_shr
    |       /deminimis_basis (GIR2901-GIR2902)
    |       /utpr_safe_harbour_cit_rate, /TEI, /SBIE
    |       /safe_harbour_code (GIR1201-GIR1209)
    |       /payroll_markup, /tangible_markup
    |       /payroll_cost_total, /tangible_asset_total
    |
    +.. /AllocableShares                    [SEGMENTATION: by entity_unique_id + owner_entity_unique_id]
    |       /entity_unique_id, /owner_entity_unique_id,
    |       /other_ownership_allocation, /inclusion_ratio, /topup_tax_share, /iir_offset, /topup_tax
    |
    +.. /NetGlobeIncomeAdjustment        [SEG: entity_unique_id]
    |       /entity_unique_id, /GIR2001 .. /GIR2026   (one element per code)
    |       /net_globe_income                  (per-CE NetGlobeIncome/Total)
    +.. /CurrentTaxAdjustment            [SEG: entity_unique_id]
    |       /entity_unique_id, /GIR2401 .. /GIR2417   (one element per code)
    |       /adjusted_covered_tax              (per-CE AdjustedCoveredTax/Total)
    +.. /DeferredTaxAdjustment           [SEG: entity_unique_id]
    |       /entity_unique_id, /defer_tax_expense, /def_tax_diff_carry_value, /def_tax_globe_value
    |       /GIR2501 .. /GIR2516   (one element per code)
    |       /deferred_adjusted_tax_recast_lower, /deferred_adjusted_tax_recast_higher
    |       /defer_tax_adjust_total            (per-CE DeferTaxAdjustAmt/Total)
    +.. /NonMaterialCE                   [SEG: entity_unique_id]
    |       /entity_unique_id, /total_revenues, /average_total_revenues
    |       /total_revenue_rfy_minus_1, /total_revenue_rfy_minus_2, /aggregate_simplified
    |
    +.. /MainEntityPEandFTEAdjustment    [SEG: entity_unique_id + other_tin_entity_unique_id]
    |       /entity_unique_id, /other_tin_entity_unique_id
    |       per basis GIR1701-GIR1704: /GIR17xx  (signed: + Additions / - Reductions)
    +.. /CrossBorderAdjustment           [SEG: entity_unique_id + other_tin_entity_unique_id]
    |       /entity_unique_id, /other_tin_entity_unique_id
    |       per basis GIR1801-GIR1802: /GIR18xx  (signed: + Additions / - Reductions)
    +.. /UPEAdjustment                   [SEG: entity_unique_id + basis]
    |       /entity_unique_id, /basis (GIR1901-GIR1910)
    |       /reduction_amount | /reduction_exception
    +.. /UPEAdjustmentOwner              [SEG: entity_unique_id + basis + owner_entity_unique_id]
    |       /entity_unique_id, /basis, /owner_entity_unique_id
    |       /ownership_percentage, /kind (IndOwners|EntityOwner)
    |       /num_of_owners, /res_country_code (IndOwners only; EntityOwner
    |       ResCountryCode derived from owner entity), /tax_rate,
    |       /ex_type_of_entity (GIR2801-GIR2805)
    +.. /IntShippingIncomeTotals         [SEG: entity_unique_id]
    |       /entity_unique_id, /int_ship_total, /int_ship_revenue, /int_ship_costs
    |       /anc_total, /anc_category (GIR2201-GIR2205), /anc_revenue, /anc_costs
    |       /substance_payroll_costs, /substance_tangible_assets, /covered_taxes
    +.. /IntShippingIncomeCategory       [SEG: entity_unique_id + category]
    |       /entity_unique_id, /category (GIR2101-GIR2106)
    +.. /CrossAllocation                 [SEG: entity_unique_id + other_tin_entity_unique_id]
    |       /entity_unique_id, /other_tin_entity_unique_id
    |       /amount  (signed: + Additions / - Reductions; ResCountryCode
    |       derived from OtherTIN entity)
    |       per basis GIR2301-GIR2309: /basis_GIR23xx (boolean presence)
    +.. /ElectionArt634                  [SEG: entity_unique_id + fy_trigger_event]
    |       /entity_unique_id, /fy_trigger_event, /inclusion_kind, /inclusion_value
    +.. /ElectionArt75                   [SEG: entity_unique_id + election_year]
    |       /entity_unique_id, /status, /election_year, /revocation_year
    +.. /ElectionArt75Owner              [SEG: entity_unique_id + election_year + ce_owner_entity_unique_id]
    |       /entity_unique_id, /election_year, /ce_owner_entity_unique_id
    +.. /ElectionArt76                   [SEG: entity_unique_id + election_year + investment_entity_unique_id]
    |       /entity_unique_id, /status, /election_year, /revocation_year
    |       /actual_deemed_dist, /local_creditable_tax_gross
    |       /share_of_undist_net_globe_inc, /investment_entity_unique_id
    +.. /AggregatedReporting             [SEG: entity_unique_id]
    |       /entity_unique_id, /tax_consol_group_entity_unique_id
    +.. /AggregatedReportingEntity       [SEG: entity_unique_id + aggregated_entity_unique_id]
    |       /entity_unique_id, /aggregated_entity_unique_id
    +.. /ElectionScalars                 [SEG: entity_unique_id]
    |       /entity_unique_id
    |       /election_art_1_5_3_status, /election_art_1_5_3_election_year,
    |       /election_art_1_5_3_revocation_year, /election_simpl_calculations,
    |       /election_art_3_2_1, /election_art_3_2_1b_*, /election_art_3_2_1c_*,
    |       /election_art_4_4_7_*, /election_art_4_5_6_*
    |
    +.. OVERALL COMPUTATION (per Subgroup_TUT, joined by subgroup_unique_id)
    +.. /OverallNetGlobeIncomeAdjustment [SEG: subgroup_unique_id]
    |       /GIR2001 .. /GIR2026   (one number column per NGE adjustment item)
    +.. /OverallFinalAdjustedTax         [SEG: subgroup_unique_id]
    |       /GIR2701 .. /GIR2720   (one number column per final adjusted-tax item)
    +.. /OverallIntShippingIncome        [SEG: subgroup_unique_id]
    |       /int_ship_total, /total_int_ship_income, /fifty_percent_cap
    |       /total_qual_anc_income, /excess_of_cap
    +.. /PostFilingAdjust                [SEG: subgroup_unique_id]
    |       /defer_tax_asset_total, /covered_tax_refund_total
    +.. /PostFilingDeferTaxAsset         [SEG: subgroup_unique_id + year]
    |       /subgroup_unique_id, /year, /amount
    +.. /PostFilingCoveredTaxRefund      [SEG: subgroup_unique_id + year]
    |       /subgroup_unique_id, /year, /amount
    +.. /DeemedDistTax                   [SEG: subgroup_unique_id]
    |       /total, /reduction, /incremental_top_up_tax, /ratio
    |       Recapture per RFY-1..RFY-4 offset (Year derived from Meta/end):
    |       /rfy_minus_{1..4}_{start_amount,ddt_year_0..3,total_ddt,end_amount}
    +.. /OverallDeferTaxAdjustment       [SEG: subgroup_unique_id]
    |       /GIR2501 .. /GIR2516   (one number column per adjustment item)
    |       /def_tax_amt, /diff_carry_value, /globe_value   (overall scalars)
    |       /recast_higher, /recast_lower   (overall Recast)
    |       /dtl_rfy_minus_5, /recap_dtl_rfy_minus_5, /dtl_rfy
    |       /rfy_amount_*, /prior_amount_*   (shared RecaptureDeferred)
    |       /defer_tax_total, /bef_recast_adjust, /pre_recast   (overall sub-totals)
    +.. /DeferTaxTransition              [SEG: subgroup_unique_id + year]
    |       /year, /dtl_start, /dtl_recast, /dta_total, /dta_start
    |       /dta_recast, /dta_excluded, /disposal_*, /alt_jurisdiction
    +.. /TransBlendCFC                   [SEG: subgroup_unique_id]
    |       /total
    +.. /TransBlendCFCJur                [SEG: subgroup_unique_id + jurisdiction]
    |       /jurisdiction, /subgroup_tin, /agg_alloc_tax
    +.. /SubstancePEAllocation           [SEG: subgroup_unique_id + alloc_key]
    +.. /SubstanceFTEAllocation          [SEG: subgroup_unique_id + alloc_key]
    |       /jur_kind (ResCountryCode|UPE|NotApplicable), /res_country_code
    |       /payroll_cost_total, /payroll_cost_allocation
    |       /tangible_asset_total, /tangible_asset_allocation
    +.. /NONArt415                       [SEG: subgroup_unique_id + year]
    |       /articles* (GIR2601..GIR2606), /year
    |       /previous_* (6), /recalculated_* (6), /additional_top_up_tax
    +.. /QDMTTCurrencyElection           [SEG: subgroup_unique_id]
    |       /status, /election_year, /revocation_year, /currency (GIR3101|GIR3102)
________________________________________________________________________________
-->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns="urn:oecd:ties:globe:v2"
    xmlns:stf="urn:oecd:ties:globestf:v5"
    xmlns:iso="urn:oecd:ties:isoglobetypes:v1">

    <xsl:output method="xml" indent="yes" encoding="UTF-8" version="1.0" omit-xml-declaration="no"/>

    <!-- ____________________ KEYS FOR LOOKUPS ____________________ -->

    <xsl:key name="entityByUniqueId" match="/gir/Entity" use="entity_unique_id"/>
    <xsl:key name="jurisdictionByName" match="/gir/Jurisdiction" use="name"/>
    <xsl:key name="tutByUniqueId" match="/gir/Subgroup_TUT" use="subgroup_unique_id"/>
    <xsl:key name="tutsBySHR" match="/gir/Subgroup_TUT" use="shr_unique_id"/>
    <xsl:key name="shrByUniqueId" match="/gir/SHR" use="shr_unique_id"/>
    <xsl:key name="ownershipByOwned" match="/gir/Ownership[owner_unique_id = /gir/Entity/entity_unique_id]" use="owned_unique_id"/>
    <xsl:key name="ownershipByOwner" match="/gir/Ownership[owner_unique_id = /gir/Entity/entity_unique_id]" use="owner_unique_id"/>
    <xsl:key name="entitiesByTutAndJur" match="/gir/Entity" use="concat(subgroup_unique_id, '|', jurisdiction)"/>
    <xsl:key name="allocableSharesBySubsidiary" match="/gir/AllocableShares" use="entity_unique_id"/>
    <xsl:key name="localCurrencyByJur" match="/gir/Meta/LocalCurrencies" use="jurisdiction"/>
    <xsl:key name="ngeAdjByEntity" match="/gir/NetGlobeIncomeAdjustment" use="entity_unique_id"/>
    <xsl:key name="currentTaxAdjByEntity" match="/gir/CurrentTaxAdjustment" use="entity_unique_id"/>
    <xsl:key name="deferredTaxAdjByEntity" match="/gir/DeferredTaxAdjustment" use="entity_unique_id"/>
    <xsl:key name="mainEntityPEandFTEByEntity" match="/gir/MainEntityPEandFTEAdjustment" use="entity_unique_id"/>
    <xsl:key name="crossBorderAdjByEntity" match="/gir/CrossBorderAdjustment" use="entity_unique_id"/>
    <xsl:key name="upeAdjByEntity" match="/gir/UPEAdjustment" use="entity_unique_id"/>
    <xsl:key name="upeAdjOwnerByEntityBasis" match="/gir/UPEAdjustmentOwner" use="concat(entity_unique_id, '|', basis)"/>
    <xsl:key name="intShipTotalsByEntity" match="/gir/IntShippingIncomeTotals" use="entity_unique_id"/>
    <xsl:key name="intShipCategoryByEntity" match="/gir/IntShippingIncomeCategory" use="entity_unique_id"/>
    <xsl:key name="crossAllocByEntity" match="/gir/CrossAllocation" use="entity_unique_id"/>
    <xsl:key name="electionA634ByEntity" match="/gir/ElectionArt634" use="entity_unique_id"/>
    <xsl:key name="electionA75ByEntity" match="/gir/ElectionArt75" use="entity_unique_id"/>
    <xsl:key name="electionA75OwnerByEntityYear" match="/gir/ElectionArt75Owner" use="concat(entity_unique_id, '|', election_year)"/>
    <xsl:key name="electionA76ByEntity" match="/gir/ElectionArt76" use="entity_unique_id"/>
    <xsl:key name="aggRepByEntity" match="/gir/AggregatedReporting" use="entity_unique_id"/>
    <xsl:key name="aggRepEntityByEntity" match="/gir/AggregatedReportingEntity" use="entity_unique_id"/>
    <xsl:key name="electionScalarsByEntity" match="/gir/ElectionScalars" use="entity_unique_id"/>
    <!-- OverallComputation (per Subgroup_TUT) collections. -->
    <xsl:key name="overallIntShipByTut" match="/gir/OverallIntShippingIncome" use="subgroup_unique_id"/>
    <xsl:key name="postFilingByTut" match="/gir/PostFilingAdjust" use="subgroup_unique_id"/>
    <xsl:key name="postFilingDtaByTut" match="/gir/PostFilingDeferTaxAsset" use="subgroup_unique_id"/>
    <xsl:key name="postFilingCtrByTut" match="/gir/PostFilingCoveredTaxRefund" use="subgroup_unique_id"/>
    <xsl:key name="ddtByTut" match="/gir/DeemedDistTax" use="subgroup_unique_id"/>
    <xsl:key name="overallDefAdjByTut" match="/gir/OverallDeferTaxAdjustment" use="subgroup_unique_id"/>
    <xsl:key name="overallNgeByTut" match="/gir/OverallNetGlobeIncomeAdjustment" use="subgroup_unique_id"/>
    <xsl:key name="overallFinalAdjByTut" match="/gir/OverallFinalAdjustedTax" use="subgroup_unique_id"/>
    <xsl:key name="deferTaxTransitionByTut" match="/gir/DeferTaxTransition" use="subgroup_unique_id"/>
    <xsl:key name="transBlendCfcByTut" match="/gir/TransBlendCFC" use="subgroup_unique_id"/>
    <xsl:key name="transBlendCfcJurByTut" match="/gir/TransBlendCFCJur" use="subgroup_unique_id"/>
    <xsl:key name="peAllocByTut" match="/gir/SubstancePEAllocation" use="subgroup_unique_id"/>
    <xsl:key name="fteAllocByTut" match="/gir/SubstanceFTEAllocation" use="subgroup_unique_id"/>
    <xsl:key name="nonArt415ByTut" match="/gir/NONArt415" use="subgroup_unique_id"/>
    <xsl:key name="qdmttCurrElecByTut" match="/gir/QDMTTCurrencyElection" use="subgroup_unique_id"/>

    <xsl:key name="shrByJur" match="/gir/SHR" use="jurisdiction"/>

    <!-- ____________________ GLOBAL VARIABLES ____________________ -->

    <xsl:variable name="FilingCECountry"
        select="key('entityByUniqueId', /gir/General/filing_constituent_entity_unique_id)/jurisdiction"/>

    <xsl:variable name="filingEntity" select="key('entityByUniqueId', /gir/General/filing_constituent_entity_unique_id)"/>
    <xsl:variable name="year" select="substring(/gir/Meta/end, 1, 4)"/>
    <xsl:variable name="declarationUniqueId">
        <xsl:call-template name="sanitize-ref-id">
            <xsl:with-param name="value" select="/gir/Meta/declaration_unique_id"/>
        </xsl:call-template>
    </xsl:variable>
    <xsl:variable name="filingEntityTIN">
        <xsl:call-template name="national-filing-entity-tin"/>
    </xsl:variable>
    <xsl:variable name="filingEntityTINRef">
        <xsl:call-template name="sanitize-ref-id">
            <xsl:with-param name="value" select="$filingEntityTIN"/>
        </xsl:call-template>
    </xsl:variable>
    <xsl:variable name="pillar2Id">
        <xsl:call-template name="sanitize-ref-id">
            <xsl:with-param name="value" select="normalize-space(/gir/General/pillar2_id)"/>
        </xsl:call-template>
    </xsl:variable>
    <xsl:variable name="messageRefId">
        <xsl:call-template name="national-message-ref-id"/>
    </xsl:variable>
    <xsl:variable name="sendingEntityIN">
        <xsl:call-template name="national-sending-entity-in"/>
    </xsl:variable>

    <!-- ____________________ NATIONAL RULES ____________________ -->

    <xsl:template name="national-filing-entity-tin">
        <xsl:variable name="tin" select="translate($filingEntity/tin, ' ', '')"/>
        <xsl:choose>
            <xsl:when test="$FilingCECountry = 'FR'">
                <xsl:call-template name="siren-of">
                    <xsl:with-param name="tin" select="$tin"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$tin"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="national-tin">
        <xsl:param name="entity"/>
        <xsl:choose>
            <xsl:when test="$FilingCECountry = 'FR' and $entity/tin_issued_by = 'FR'">
                <xsl:call-template name="siren-of">
                    <xsl:with-param name="tin" select="translate($entity/tin, ' ', '')"/>
                </xsl:call-template>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$entity/tin"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="national-sending-entity-in">
        <xsl:choose>
            <xsl:when test="$FilingCECountry = 'GB'">
                <xsl:value-of select="$pillar2Id"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$filingEntityTIN"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="national-message-ref-id">
        <xsl:choose>
            <xsl:when test="$FilingCECountry = 'LI'">
                <xsl:value-of select="concat($FilingCECountry, $year, '.', $declarationUniqueId, 'MSG')"/>
            </xsl:when>
            <xsl:when test="$FilingCECountry = 'LU'">
                <xsl:value-of select="concat($FilingCECountry, $year, $filingEntityTINRef, $declarationUniqueId, 'MSG')"/>
            </xsl:when>
            <xsl:when test="$FilingCECountry = 'GB'">
                <xsl:value-of select="concat('GB', $year, 'GB-', $pillar2Id, '-', $declarationUniqueId)"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="concat($FilingCECountry, $year, $FilingCECountry, $filingEntityTINRef, $declarationUniqueId, 'MSG')"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="national-doc-ref-id">
        <xsl:param name="sectionRef"/>
        <xsl:choose>
            <xsl:when test="$FilingCECountry = 'LI'">
                <xsl:value-of select="concat($FilingCECountry, $year, '.', $declarationUniqueId, $sectionRef)"/>
            </xsl:when>
            <xsl:when test="$FilingCECountry = 'GB'">
                <xsl:value-of select="concat($messageRefId, '-', $sectionRef)"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="concat($FilingCECountry, $year, $filingEntityTINRef, $declarationUniqueId, $sectionRef)"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="national-doc-type-indic">
        <xsl:choose>
            <!-- HMRC rejects every test indicator (OECD10-OECD13, rule 50009), so a test declaration
                 carries the production code. -->
            <xsl:when test="$FilingCECountry = 'GB'">OECD1</xsl:when>
            <xsl:when test="/gir/Meta/is_for_tests = 'true'">OECD11</xsl:when>
            <xsl:otherwise>OECD1</xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="national-is-transitional-income-tax-reported">
        <xsl:param name="safeHarbourCode"/>
        <xsl:choose>
            <!-- HMRC also checks the reverse of OECD 70048 and rejects IncomeTax under GIR1203 /
                 GIR1205; it is only allowed with GIR1204 (ETR test). -->
            <xsl:when test="$FilingCECountry = 'GB'">
                <xsl:value-of select="$safeHarbourCode = 'GIR1204'"/>
            </xsl:when>
            <xsl:otherwise>true</xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- ____________________ MAIN TEMPLATE ____________________ -->

    <xsl:template match="/">
        <GLOBE_OECD version="1.0">
            <xsl:call-template name="emit-message-spec"/>

            <GLOBEBody>
                <xsl:call-template name="emit-filing-info">
                    <xsl:with-param name="filingEntity" select="$filingEntity"/>
                </xsl:call-template>

                <xsl:call-template name="emit-general-section"/>

                <xsl:call-template name="emit-all-summaries"/>

                <xsl:call-template name="emit-all-jurisdiction-sections"/>
            </GLOBEBody>
        </GLOBE_OECD>
    </xsl:template>

    <xsl:template name="emit-message-spec">
        <MessageSpec>
            <SendingEntityIN>
                <xsl:value-of select="$sendingEntityIN"/>
            </SendingEntityIN>
            <TransmittingCountry><xsl:value-of select="$FilingCECountry"/></TransmittingCountry>
            <ReceivingCountry><xsl:value-of select="$FilingCECountry"/></ReceivingCountry>
            <MessageType>GIR</MessageType>
            <MessageRefId>
                <xsl:value-of select="$messageRefId"/>
            </MessageRefId>
            <MessageTypeIndic>GIR101</MessageTypeIndic>
            <ReportingPeriod>
                <xsl:value-of select="/gir/Meta/end"/>
            </ReportingPeriod>
            <Timestamp>
                <xsl:value-of select="/gir/Meta/timestamp"/>
            </Timestamp>
        </MessageSpec>
    </xsl:template>

    <xsl:template name="emit-filing-info">
        <xsl:param name="filingEntity"/>
        <FilingInfo>
            <FilingCE>
                <ResCountryCode>
                    <xsl:value-of select="$filingEntity/jurisdiction"/>
                </ResCountryCode>
                <Name>
                    <xsl:value-of select="normalize-space($filingEntity/name)"/>
                </Name>
                <xsl:call-template name="output-tin">
                    <xsl:with-param name="entity" select="$filingEntity"/>
                </xsl:call-template>
                <Role>
                    <xsl:value-of select="/gir/General/filing_ce_role"/>
                </Role>
            </FilingCE>
            <AccountingInfo>
                <CFSofUPE>
                    <xsl:value-of select="/gir/General/cfs_of_upe"/>
                </CFSofUPE>
                <FAS>
                    <xsl:value-of select="/gir/General/fas"/>
                </FAS>
                <Currency>
                    <xsl:value-of select="/gir/Meta/currency"/>
                </Currency>
            </AccountingInfo>
            <Period>
                <Start>
                    <xsl:value-of select="/gir/Meta/start"/>
                </Start>
                <End>
                    <xsl:value-of select="/gir/Meta/end"/>
                </End>
            </Period>
            <NameMNE>
                <xsl:value-of select="normalize-space(/gir/General/mne_name)"/>
            </NameMNE>
            <xsl:call-template name="emit-doc-spec">
                <xsl:with-param name="section" select="'FI'"/>
            </xsl:call-template>
        </FilingInfo>
    </xsl:template>

    <xsl:template name="emit-general-section">
        <GeneralSection>
            <xsl:call-template name="emit-rec-jur-codes"/>
            <CorporateStructure>
                <xsl:for-each select="/gir/Entity[is_upe = 'true']">
                    <xsl:call-template name="emit-corp-upe"/>
                </xsl:for-each>

                <xsl:for-each select="/gir/Entity[
                        not(is_excluded_entity = 'true')
                        and not(is_upe = 'true')
                        and (
                            globe_status = 'GIR316'
                            or globe_status = 'GIR318'
                            or (
                                not(tin_type = 'GIR3004')
                                and not(tin = 'NOTIN')
                                and (tin_issued_by or tin_type = 'GIR3003')
                            )
                        )]">
                    <xsl:call-template name="emit-corp-ce"/>
                </xsl:for-each>

                <xsl:for-each select="/gir/Entity[is_excluded_entity = 'true' and not(is_upe = 'true')]">
                    <xsl:call-template name="emit-corp-excluded-entity"/>
                </xsl:for-each>

                <xsl:if test="normalize-space(/gir/General/unreport_change) != ''">
                    <UnreportChangeCorpStr>
                        <xsl:value-of select="normalize-space(/gir/General/unreport_change)"/>
                    </UnreportChangeCorpStr>
                </xsl:if>
            </CorporateStructure>

            <xsl:for-each select="/gir/AdditionalInfo">
                <AdditionalDataPoint>
                    <Description><xsl:value-of select="substring(normalize-space(description), 1, 170)"/></Description>
                    <xsl:if test="amount">
                        <Amount>
                            <xsl:call-template name="emit-int">
                                <xsl:with-param name="value" select="amount"/>
                            </xsl:call-template>
                        </Amount>
                    </xsl:if>
                    <xsl:if test="percentage">
                        <Percentage>
                            <xsl:call-template name="emit-rate-4dp-capped">
                                <xsl:with-param name="value" select="percentage"/>
                            </xsl:call-template>
                        </Percentage>
                    </xsl:if>
                    <xsl:if test="normalize-space(text) != ''">
                        <Text><xsl:value-of select="substring(text, 1, 4000)"/></Text>
                    </xsl:if>
                    <xsl:if test="boolean">
                        <Boolean><xsl:value-of select="boolean"/></Boolean>
                    </xsl:if>
                </AdditionalDataPoint>
            </xsl:for-each>

            <xsl:call-template name="emit-doc-spec">
                <xsl:with-param name="section" select="'GS'"/>
            </xsl:call-template>
        </GeneralSection>
    </xsl:template>

    <!-- Extra RecJurCode entries: distinct non-FR summary_rec_jurisdictions -->
    <!-- (Muenchian dedup on first occurrence).                              -->
    <xsl:template name="emit-rec-jur-codes">
        <RecJurCode><xsl:value-of select="$FilingCECountry"/></RecJurCode>
        <xsl:for-each select="/gir/Subgroup_TUT/summary_rec_jurisdictions[string-length(.) &gt; 0 and . != $FilingCECountry]">
            <xsl:variable name="cur" select="string(.)"/>
            <xsl:if test="generate-id() = generate-id(
                    (/gir/Subgroup_TUT/summary_rec_jurisdictions[. = $cur])[1])">
                <RecJurCode><xsl:value-of select="$cur"/></RecJurCode>
            </xsl:if>
        </xsl:for-each>
    </xsl:template>

    <!-- One UPE entry. Context node is the UPE Entity. -->
    <xsl:template name="emit-corp-upe">
        <UPE>
            <xsl:choose>
                <xsl:when test="is_excluded_entity = 'true'">
                    <ExcludedUPE>
                        <ExcludedUPEStatus>
                            <xsl:value-of select="excluded_upe_status"/>
                        </ExcludedUPEStatus>
                        <xsl:if test="art_10_3_5">
                            <Art10.3.5>
                                <xsl:value-of select="art_10_3_5"/>
                            </Art10.3.5>
                        </xsl:if>
                        <ID>
                            <xsl:call-template name="output-entity-id">
                                <xsl:with-param name="entity" select="."/>
                            </xsl:call-template>
                        </ID>
                    </ExcludedUPE>
                </xsl:when>
                <xsl:otherwise>
                    <OtherUPE>
                        <ID>
                            <xsl:call-template name="output-entity-id">
                                <xsl:with-param name="entity" select="."/>
                            </xsl:call-template>
                        </ID>
                        <xsl:if test="art_10_3_5">
                            <Art10.3.5>
                                <xsl:value-of select="art_10_3_5"/>
                            </Art10.3.5>
                        </xsl:if>
                    </OtherUPE>
                </xsl:otherwise>
            </xsl:choose>
        </UPE>
    </xsl:template>

    <!-- One CE entry. Context node is the constituent-entity Entity. -->
    <xsl:template name="emit-corp-ce">
        <xsl:variable name="ceUniqueId" select="entity_unique_id"/>
        <xsl:variable name="currentEntity" select="."/>
        <CE>
            <ID>
                <xsl:call-template name="output-entity-id">
                    <xsl:with-param name="entity" select="."/>
                </xsl:call-template>
            </ID>

            <xsl:for-each select="key('ownershipByOwned', $ceUniqueId)[
                    $currentEntity/globe_status = 'GIR318'
                    or (percentage and number(percentage) != 0)]">
                <xsl:call-template name="emit-corp-ce-ownership"/>
            </xsl:for-each>

            <xsl:variable name="horsGroupOwnerships" select="/gir/Ownership[
                    owned_unique_id = $ceUniqueId
                    and not(owner_unique_id = /gir/Entity/entity_unique_id)
                    and percentage and number(percentage) != 0]"/>
            <xsl:if test="$horsGroupOwnerships">
                <Ownership>
                    <OwnershipType>GIR806</OwnershipType>
                    <TIN unknown="true" TypeOfTIN="GIR3004">NOTIN</TIN>
                    <OwnershipPercentage>
                        <xsl:call-template name="emit-rate-4dp">
                            <xsl:with-param name="value" select="sum($horsGroupOwnerships/percentage)"/>
                        </xsl:call-template>
                    </OwnershipPercentage>
                </Ownership>
            </xsl:if>

            <xsl:variable name="ceRules" select="key('jurisdictionByName', $currentEntity/jurisdiction)/rules"/>
            <xsl:if test="$currentEntity/apply_qiir = 'true' and string($currentEntity/pope_ipe)
                          and ($ceRules = 'GIR201' or $ceRules = 'GIR202')">
                <xsl:call-template name="emit-corp-ce-qiir">
                    <xsl:with-param name="currentEntity" select="$currentEntity"/>
                </xsl:call-template>
            </xsl:if>

            <xsl:if test="$currentEntity/apply_qutpr = 'true'">
                <xsl:call-template name="emit-corp-ce-qutpr">
                    <xsl:with-param name="currentEntity" select="$currentEntity"/>
                </xsl:call-template>
            </xsl:if>
        </CE>
    </xsl:template>

    <!-- One Ownership entry. Context node is the Ownership row. -->
    <xsl:template name="emit-corp-ce-ownership">
        <xsl:variable name="ownerEntity" select="key('entityByUniqueId', owner_unique_id)"/>
        <Ownership>
            <OwnershipType>
                <xsl:value-of select="$ownerEntity/ownership_type"/>
            </OwnershipType>
            <xsl:call-template name="output-tin">
                <xsl:with-param name="entity" select="$ownerEntity"/>
            </xsl:call-template>
            <OwnershipPercentage>
                <xsl:choose>
                    <xsl:when test="percentage">
                        <xsl:call-template name="emit-rate-4dp">
                            <xsl:with-param name="value" select="percentage"/>
                        </xsl:call-template>
                    </xsl:when>
                    <xsl:otherwise>0</xsl:otherwise>
                </xsl:choose>
            </OwnershipPercentage>
        </Ownership>
    </xsl:template>

    <xsl:template name="emit-corp-ce-qiir">
        <xsl:param name="currentEntity"/>
        <QIIR>
            <POPE-IPE>
                <xsl:value-of select="$currentEntity/pope_ipe"/>
            </POPE-IPE>
            <xsl:if test="$currentEntity/qiir_exception_art_2_1_3 = 'true' or $currentEntity/qiir_exception_art_2_1_5 = 'true'">
                <Exception>
                    <ExceptionRule>
                        <xsl:choose>
                            <xsl:when test="$currentEntity/qiir_exception_art_2_1_3 = 'true'">
                                <Art2.1.3>true</Art2.1.3>
                            </xsl:when>
                            <xsl:when test="$currentEntity/qiir_exception_art_2_1_5 = 'true'">
                                <Art2.1.5>true</Art2.1.5>
                            </xsl:when>
                        </xsl:choose>
                    </ExceptionRule>
                    <xsl:if test="$currentEntity/qiir_exception_tin_entity_unique_id">
                        <xsl:variable name="exceptionEntity"
                                      select="key('entityByUniqueId', $currentEntity/qiir_exception_tin_entity_unique_id)"/>
                        <xsl:call-template name="output-tin">
                            <xsl:with-param name="entity" select="$exceptionEntity"/>
                        </xsl:call-template>
                    </xsl:if>
                </Exception>
            </xsl:if>
        </QIIR>
    </xsl:template>

    <xsl:template name="emit-corp-ce-qutpr">
        <xsl:param name="currentEntity"/>
        <QUTPR>
            <Art9.3>
                <xsl:value-of select="$currentEntity/art_9_3"/>
            </Art9.3>
            <xsl:if test="$currentEntity/qutpr_agg_ownership">
                <AggOwnership>
                    <xsl:value-of select="$currentEntity/qutpr_agg_ownership"/>
                </AggOwnership>
            </xsl:if>
            <xsl:if test="$currentEntity/qutpr_upe_ownership">
                <UPEOwnership>
                    <xsl:value-of select="$currentEntity/qutpr_upe_ownership"/>
                </UPEOwnership>
            </xsl:if>
        </QUTPR>
    </xsl:template>

    <!-- One ExcludedEntity entry. Context node is the excluded Entity. -->
    <xsl:template name="emit-corp-excluded-entity">
        <ExcludedEntity>
            <Name>
                <xsl:value-of select="normalize-space(name)"/>
            </Name>
            <Type>
                <xsl:value-of select="excluded_entity_type"/>
            </Type>
            <Change>
                <xsl:choose>
                    <xsl:when test="excluded_entity_change">true</xsl:when>
                    <xsl:otherwise>false</xsl:otherwise>
                </xsl:choose>
            </Change>
        </ExcludedEntity>
    </xsl:template>

    <!-- Summary blocks: one per subgroup, at the subgroup's own jurisdiction. -->
    <xsl:template name="emit-all-summaries">
        <xsl:for-each select="/gir/Subgroup_TUT">
            <xsl:variable name="tut" select="."/>
            <xsl:variable name="shr" select="key('shrByUniqueId', shr_unique_id)"/>
            <xsl:if test="not($shr/is_shr = 'true')">
                <xsl:call-template name="emit-summary">
                    <xsl:with-param name="shr"            select="$shr"/>
                    <xsl:with-param name="tuts"           select="$tut"/>
                    <xsl:with-param name="tutFields"      select="$tut"/>
                    <xsl:with-param name="jurisdiction"   select="string($tut/jurisdiction)"/>
                    <xsl:with-param name="subgroupId"     select="$tut/subgroup_unique_id"/>
                </xsl:call-template>
            </xsl:if>
        </xsl:for-each>

        <xsl:for-each select="/gir/SHR[is_shr = 'true']">
            <xsl:variable name="shr"  select="."/>
            <xsl:variable name="tuts" select="key('tutsBySHR', shr_unique_id)"/>
            <xsl:call-template name="emit-summary">
                <xsl:with-param name="shr"            select="$shr"/>
                <xsl:with-param name="tuts"           select="$tuts"/>
                <xsl:with-param name="tutFields"      select="/.."/>
                <xsl:with-param name="jurisdiction"   select="string($shr/jurisdiction)"/>
                <xsl:with-param name="subgroupId"     select="$shr/shr_unique_id"/>
            </xsl:call-template>
        </xsl:for-each>
    </xsl:template>

    <xsl:template name="emit-all-jurisdiction-sections">
        <xsl:for-each select="/gir/SHR">
            <xsl:if test="generate-id() = generate-id(key('shrByJur', jurisdiction)[1])">
                <xsl:call-template name="emit-jurisdiction-section">
                    <xsl:with-param name="jurisdiction" select="string(jurisdiction)"/>
                </xsl:call-template>
            </xsl:if>
        </xsl:for-each>
    </xsl:template>

    <!-- ____________________ AGGREGATION HELPERS ____________________ -->
    <!-- All sums for a group of entities live here as the single source of truth. -->

    <!-- (GIR2001.., GIR2401.., GIR2501..). Walk the code range numerically.    -->
    <xsl:template name="sum-coded">
        <xsl:param name="src"/>
        <xsl:param name="i"/>
        <xsl:param name="to"/>
        <xsl:param name="acc" select="0"/>
        <xsl:choose>
            <xsl:when test="$i &gt; $to">
                <xsl:value-of select="$acc"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="sum-coded">
                    <xsl:with-param name="src" select="$src"/>
                    <xsl:with-param name="i" select="$i + 1"/>
                    <xsl:with-param name="to" select="$to"/>
                    <xsl:with-param name="acc" select="$acc + sum($src/*[name() = concat('GIR', $i)])"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- One <Adjustments> per non-zero GIR-coded leaf in the range. -->
    <xsl:template name="emit-coded-adjustments">
        <xsl:param name="src"/>
        <xsl:param name="i"/>
        <xsl:param name="to"/>
        <xsl:if test="$i &lt;= $to">
            <xsl:variable name="code" select="concat('GIR', $i)"/>
            <xsl:variable name="amt" select="sum($src/*[name() = $code])"/>
            <xsl:if test="not($amt = 0)">
                <Adjustments>
                    <Amount>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="$amt"/>
                        </xsl:call-template>
                    </Amount>
                    <AdjustmentItem><xsl:value-of select="$code"/></AdjustmentItem>
                </Adjustments>
            </xsl:if>
            <xsl:call-template name="emit-coded-adjustments">
                <xsl:with-param name="src" select="$src"/>
                <xsl:with-param name="i" select="$i + 1"/>
                <xsl:with-param name="to" select="$to"/>
            </xsl:call-template>
        </xsl:if>
    </xsl:template>

    <!-- Sum of the 26 NetGlobeIncome adjustment fields (GIR2001-GIR2026). -->
    <xsl:template name="agg-net-globe-income-adjustments">
        <xsl:param name="src"/>
        <xsl:call-template name="sum-coded">
            <xsl:with-param name="src" select="$src"/>
            <xsl:with-param name="i" select="2001"/>
            <xsl:with-param name="to" select="2026"/>
        </xsl:call-template>
    </xsl:template>

    <!-- NetGlobeIncome Total = FANIL (on Entity) + NGE adjustments (own collection). -->
    <!-- Sum of the 17 current adjusted tax fields (GIR2401-GIR2417). -->
    <xsl:template name="agg-current-tax-adjustments">
        <xsl:param name="src"/>
        <xsl:call-template name="sum-coded">
            <xsl:with-param name="src" select="$src"/>
            <xsl:with-param name="i" select="2401"/>
            <xsl:with-param name="to" select="2417"/>
        </xsl:call-template>
    </xsl:template>

    <!-- Sum of the 16 deferred tax adjustment fields (GIR2501-GIR2516, no recast). -->
    <xsl:template name="agg-deferred-tax-adjustments">
        <xsl:param name="src"/>
        <xsl:call-template name="sum-coded">
            <xsl:with-param name="src" select="$src"/>
            <xsl:with-param name="i" select="2501"/>
            <xsl:with-param name="to" select="2516"/>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="emit-rate-4dp">
        <xsl:param name="value"/>
        <xsl:variable name="num" select="number($value)"/>
        <xsl:choose>
            <xsl:when test="string($num) = 'NaN'">0</xsl:when>
            <xsl:when test="$num = 0">0</xsl:when>
            <xsl:when test="$num = 1">1</xsl:when>
            <xsl:otherwise>
                <xsl:variable name="rounded" select="round($num * 10000) div 10000"/>
                <xsl:choose>
                    <xsl:when test="$rounded = $num">
                        <xsl:value-of select="$rounded"/>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:value-of select="format-number($rounded, '0.0000')"/>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="emit-rate-4dp-capped">
        <xsl:param name="value"/>
        <xsl:variable name="num" select="number($value)"/>
        <xsl:choose>
            <xsl:when test="string($num) = 'NaN'">0</xsl:when>
            <xsl:when test="$num &lt; 0">0</xsl:when>
            <xsl:when test="$num &gt; 1">1</xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="emit-rate-4dp">
                    <xsl:with-param name="value" select="$num"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="emit-int">
        <xsl:param name="value"/>
        <xsl:variable name="num" select="number($value)"/>
        <xsl:choose>
            <xsl:when test="$num = $num">
                <xsl:value-of select="format-number(round($num), '0')"/>
            </xsl:when>
            <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- ____________________ ADJUSTMENT EMITTERS ____________________ -->
    <!-- Each emits one or more <Adjustments> (or <Adjustment>) blocks where the source field is non-zero.    -->
    <!-- $src may be a single entity node or a node-set; sum() over either yields the right value. -->

    <xsl:template name="emit-nge-adjustments">
        <xsl:param name="src"/>
        <xsl:call-template name="emit-coded-adjustments">
            <xsl:with-param name="src" select="$src"/>
            <xsl:with-param name="i" select="2001"/>
            <xsl:with-param name="to" select="2026"/>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="emit-current-tax-adjustments">
        <xsl:param name="src"/>
        <xsl:call-template name="emit-coded-adjustments">
            <xsl:with-param name="src" select="$src"/>
            <xsl:with-param name="i" select="2401"/>
            <xsl:with-param name="to" select="2417"/>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="emit-final-adjusted-tax-adjustments">
        <xsl:param name="src"/>
        <xsl:call-template name="emit-coded-adjustments">
            <xsl:with-param name="src" select="$src"/>
            <xsl:with-param name="i" select="2701"/>
            <xsl:with-param name="to" select="2720"/>
        </xsl:call-template>
    </xsl:template>

    <!-- Deferred-tax adjustment emitters: per-entity uses <Adjustment> (singular, with nested Recast); -->
    <!-- aggregated uses <Adjustments> (plural, peer Recast) per the GLOBEXML XSD.                     -->

    <!-- Recursive walk over GIR2501-GIR2516 in order. The Recast (per-entity   -->
    <!-- recast values) is always carried on GIR2516; if that item has no value, -->
    <!-- a GIR2516 Adjustment with Amount 0 is emitted to hold the Recast.        -->
    <xsl:template name="emit-deferred-tax-adjustments-per-entity">
        <xsl:param name="src"/>
        <xsl:call-template name="_def_adj_rec">
            <xsl:with-param name="src" select="$src"/>
            <xsl:with-param name="i" select="2501"/>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="_def_adj_rec">
        <xsl:param name="src"/>
        <xsl:param name="i"/>
        <xsl:variable name="recastHigher" select="sum($src/deferred_adjusted_tax_recast_higher)"/>
        <xsl:variable name="recastLower" select="sum($src/deferred_adjusted_tax_recast_lower)"/>
        <xsl:if test="$i &lt;= 2516">
            <xsl:variable name="code" select="concat('GIR', $i)"/>
            <xsl:variable name="amt" select="sum($src/*[name() = $code])"/>
            <xsl:variable name="hasRecast" select="$i = 2516 and (not($recastHigher = 0) or not($recastLower = 0))"/>
            <xsl:if test="$amt != 0 or $hasRecast">
                <Adjustment>
                    <Amount>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="$amt"/>
                        </xsl:call-template>
                    </Amount>
                    <AdjustmentItem><xsl:value-of select="$code"/></AdjustmentItem>
                    <xsl:if test="$hasRecast">
                        <Recast>
                            <xsl:if test="not($recastHigher = 0)">
                                <Higher>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="$recastHigher"/>
                                    </xsl:call-template>
                                </Higher>
                            </xsl:if>
                            <xsl:if test="not($recastLower = 0)">
                                <Lower>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="$recastLower"/>
                                    </xsl:call-template>
                                </Lower>
                            </xsl:if>
                        </Recast>
                    </xsl:if>
                </Adjustment>
            </xsl:if>
            <xsl:call-template name="_def_adj_rec">
                <xsl:with-param name="src" select="$src"/>
                <xsl:with-param name="i" select="$i + 1"/>
            </xsl:call-template>
        </xsl:if>
    </xsl:template>


    <xsl:template name="_def_adj_single">
        <xsl:param name="amt"/>
        <xsl:param name="code"/>
        <xsl:variable name="amount">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$amt"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:if test="not($amt = 0)">
            <Adjustment>
                <Amount><xsl:value-of select="$amount"/></Amount>
                <AdjustmentItem><xsl:value-of select="$code"/></AdjustmentItem>
            </Adjustment>
        </xsl:if>
    </xsl:template>

    <!-- OverallComputation DeferTaxAdjustAmt/Adjustments: recursive walk over   -->
    <!-- GIR2501-GIR2516 columns, one <Adjustments> per non-zero code. The       -->
    <!-- XSD-mandatory <RecaptureDeferred> is shared at subgroup level (summed    -->
    <!-- across $src) and repeated on each emitted row.                          -->
    <xsl:template name="_overall_def_adj_rec">
        <xsl:param name="src"/>
        <xsl:param name="i"/>
        <xsl:variable name="dTLRFYMinus5">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($src/dtl_rfy_minus_5)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="recapDTLRFYMinus5">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($src/recap_dtl_rfy_minus_5)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="dTLRFY">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($src/dtl_rfy)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="amountPreTransition">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($src/rfy_amount_pre_transition)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="amountOutBalance">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($src/rfy_amount_out_balance)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="amountUnjustified">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($src/rfy_amount_unjustified)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="amountPreTransition2">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($src/prior_amount_pre_transition)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="amountOutBalance2">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($src/prior_amount_out_balance)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="amountUnjustified2">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($src/prior_amount_unjustified)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:if test="$i &lt;= 2516">
            <xsl:variable name="code" select="concat('GIR', $i)"/>
            <xsl:variable name="amt" select="sum($src/*[name() = $code])"/>
            <xsl:if test="$amt != 0">
                <Adjustments>
                    <Amount>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="$amt"/>
                        </xsl:call-template>
                    </Amount>
                    <AdjustmentItem><xsl:value-of select="$code"/></AdjustmentItem>
                    <RecaptureDeferred>
                        <DTLRFYMinus5><xsl:value-of select="$dTLRFYMinus5"/></DTLRFYMinus5>
                        <RecapDTLRFYMinus5><xsl:value-of select="$recapDTLRFYMinus5"/></RecapDTLRFYMinus5>
                        <DTLRFY><xsl:value-of select="$dTLRFY"/></DTLRFY>
                        <AggregateDTL>
                            <ReportingFiscalYear>
                                <AmountPreTransition><xsl:value-of select="$amountPreTransition"/></AmountPreTransition>
                                <AmountOutBalance><xsl:value-of select="$amountOutBalance"/></AmountOutBalance>
                                <AmountUnjustified><xsl:value-of select="$amountUnjustified"/></AmountUnjustified>
                            </ReportingFiscalYear>
                            <PriorFiscalYear>
                                <AmountPreTransition><xsl:value-of select="$amountPreTransition2"/></AmountPreTransition>
                                <AmountOutBalance><xsl:value-of select="$amountOutBalance2"/></AmountOutBalance>
                                <AmountUnjustified><xsl:value-of select="$amountUnjustified2"/></AmountUnjustified>
                            </PriorFiscalYear>
                        </AggregateDTL>
                    </RecaptureDeferred>
                </Adjustments>
            </xsl:if>
            <xsl:call-template name="_overall_def_adj_rec">
                <xsl:with-param name="src" select="$src"/>
                <xsl:with-param name="i" select="$i + 1"/>
            </xsl:call-template>
        </xsl:if>
    </xsl:template>

    <!-- DeemedDistTax/Election/Recapture: one row per RFY-1..RFY-4 offset that  -->
    <!-- carries data. <Year> = Meta/end with its year part shifted back by the  -->
    <!-- offset (keeps the reporting period's month/day).                         -->
    <xsl:template name="_ddt_recapture_rec">
        <xsl:param name="src"/>
        <xsl:param name="offset"/>
        <xsl:if test="$offset &lt;= 4">
            <xsl:variable name="p" select="concat('rfy_minus_', $offset, '_')"/>
            <xsl:if test="sum($src/*[starts-with(name(), $p)]) != 0">
                <Recapture>
                    <Year>
                        <xsl:value-of select="concat(number(substring(/gir/Meta/end, 1, 4)) - $offset,
                                                      substring(/gir/Meta/end, 5))"/>
                    </Year>
                    <StartAmount>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="sum($src/*[name() = concat($p, 'start_amount')])"/>
                        </xsl:call-template>
                    </StartAmount>
                    <DDTYear-0>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="sum($src/*[name() = concat($p, 'ddt_year_0')])"/>
                        </xsl:call-template>
                    </DDTYear-0>
                    <DDTYear-1>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="sum($src/*[name() = concat($p, 'ddt_year_1')])"/>
                        </xsl:call-template>
                    </DDTYear-1>
                    <DDTYear-2>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="sum($src/*[name() = concat($p, 'ddt_year_2')])"/>
                        </xsl:call-template>
                    </DDTYear-2>
                    <DDTYear-3>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="sum($src/*[name() = concat($p, 'ddt_year_3')])"/>
                        </xsl:call-template>
                    </DDTYear-3>
                    <TotalDDT>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="sum($src/*[name() = concat($p, 'total_ddt')])"/>
                        </xsl:call-template>
                    </TotalDDT>
                    <EndAmount>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="sum($src/*[name() = concat($p, 'end_amount')])"/>
                        </xsl:call-template>
                    </EndAmount>
                </Recapture>
            </xsl:if>
            <xsl:call-template name="_ddt_recapture_rec">
                <xsl:with-param name="src" select="$src"/>
                <xsl:with-param name="offset" select="$offset + 1"/>
            </xsl:call-template>
        </xsl:if>
    </xsl:template>

    <!-- ____________________ ELEMENT EMITTERS ____________________ -->

    <!-- Output a TIN element enforcing the schematron 70001-70005 attribute lockstep:                  -->
    <!--   - GIR3004 / "NOTIN" / unknown="true" must travel together; no @issuedBy in that case.        -->
    <!--   - For GIR3003, no @issuedBy and no @unknown.                                                 -->
    <!--   - Otherwise @issuedBy is required (so we fall back to unknown=true if the source lacks it).  -->
    <xsl:template name="output-tin">
        <xsl:param name="entity"/>
        <xsl:param name="element-name">TIN</xsl:param>
        <xsl:variable name="isNoTin"
                      select="$entity/tin_type = 'GIR3004' or $entity/tin = 'NOTIN'"/>
        <xsl:variable name="isPrivateId"
                      select="$entity/tin_type = 'GIR3003'"/>
        <xsl:element name="{$element-name}">
            <xsl:choose>
                <xsl:when test="$isNoTin">
                    <xsl:attribute name="unknown">true</xsl:attribute>
                    <xsl:attribute name="TypeOfTIN">GIR3004</xsl:attribute>
                </xsl:when>
                <xsl:when test="$isPrivateId">
                    <xsl:attribute name="TypeOfTIN">GIR3003</xsl:attribute>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:choose>
                        <xsl:when test="$entity/tin_issued_by">
                            <xsl:attribute name="issuedBy">
                                <xsl:value-of select="$entity/tin_issued_by"/>
                            </xsl:attribute>
                        </xsl:when>
                        <xsl:otherwise>
                            <xsl:attribute name="unknown">true</xsl:attribute>
                        </xsl:otherwise>
                    </xsl:choose>
                    <xsl:if test="$entity/tin_type">
                        <xsl:attribute name="TypeOfTIN">
                            <xsl:value-of select="$entity/tin_type"/>
                        </xsl:attribute>
                    </xsl:if>
                </xsl:otherwise>
            </xsl:choose>
            <xsl:choose>
                <xsl:when test="$isNoTin">NOTIN</xsl:when>
                <xsl:otherwise>
                    <xsl:call-template name="national-tin">
                        <xsl:with-param name="entity" select="$entity"/>
                    </xsl:call-template>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:element>
    </xsl:template>

    <xsl:template name="output-entity-id">
        <xsl:param name="entity"/>
        <Name>
            <xsl:value-of select="normalize-space($entity/name)"/>
        </Name>
        <ResCountryCode>
            <xsl:value-of select="$entity/jurisdiction"/>
        </ResCountryCode>
        <xsl:call-template name="output-tin">
            <xsl:with-param name="entity" select="$entity"/>
        </xsl:call-template>
        <xsl:for-each select="key('jurisdictionByName', $entity/jurisdiction)/rules">
            <Rules><xsl:value-of select="."/></Rules>
        </xsl:for-each>
        <GlobeStatus>
            <xsl:choose>
                <xsl:when test="$entity/globe_status"><xsl:value-of select="$entity/globe_status"/></xsl:when>
                <xsl:otherwise>GIR301</xsl:otherwise>
            </xsl:choose>
        </GlobeStatus>
    </xsl:template>

    <xsl:template name="emit-doc-spec">
        <xsl:param name="section"/>
        <DocSpec>
            <stf:DocTypeIndic>
                <xsl:call-template name="national-doc-type-indic"/>
            </stf:DocTypeIndic>
            <stf:DocRefId>
                <xsl:call-template name="national-doc-ref-id">
                    <xsl:with-param name="sectionRef">
                        <xsl:call-template name="sanitize-ref-id">
                            <xsl:with-param name="value" select="$section"/>
                        </xsl:call-template>
                    </xsl:with-param>
                </xsl:call-template>
            </stf:DocRefId>
        </DocSpec>
    </xsl:template>

    <xsl:template name="siren-of">
        <xsl:param name="tin"/>
        <xsl:choose>
            <xsl:when test="string-length($tin) = 14 and translate($tin, '0123456789', '') = ''">
                <xsl:value-of select="substring($tin, 1, 9)"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:value-of select="$tin"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:variable name="accentsFrom" select="'àâäáãåçéèêëîïíìôöóòõøùûüúÿñÀÂÄÁÃÅÇÉÈÊËÎÏÍÌÔÖÓÒÕØÙÛÜÚŸÑ'"/>
    <xsl:variable name="accentsTo"   select="'aaaaaaceeeeiiiioooooouuuuynAAAAAACEEEEIIIIOOOOOOUUUUYN'"/>

    <xsl:template name="sanitize-ref-id">
        <xsl:param name="value"/>
        <xsl:call-template name="alnum-or-underscore">
            <xsl:with-param name="text" select="translate($value, $accentsFrom, $accentsTo)"/>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="alnum-or-underscore">
        <xsl:param name="text"/>
        <xsl:if test="string-length($text) &gt; 0">
            <xsl:variable name="c" select="substring($text, 1, 1)"/>
            <xsl:choose>
                <xsl:when test="contains('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789', $c)">
                    <xsl:value-of select="$c"/>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:text>_</xsl:text>
                </xsl:otherwise>
            </xsl:choose>
            <xsl:call-template name="alnum-or-underscore">
                <xsl:with-param name="text" select="substring($text, 2)"/>
            </xsl:call-template>
        </xsl:if>
    </xsl:template>

    <!-- ____________________ SUMMARY TEMPLATE ____________________ -->

    <xsl:template name="emit-summary">
        <xsl:param name="shr"/>
        <xsl:param name="tuts"/>
        <xsl:param name="tutFields"/>
        <xsl:param name="jurisdiction"/>
        <xsl:param name="subgroupId"/>

        <xsl:variable name="ceComps"
            select="/gir/Entity[jurisdiction = $jurisdiction
                              and subgroup_unique_id = $tuts/subgroup_unique_id]"/>
        <xsl:variable name="ngeRows" select="/gir/NetGlobeIncomeAdjustment[entity_unique_id = $ceComps/entity_unique_id]"/>
        <xsl:variable name="curRows" select="/gir/CurrentTaxAdjustment[entity_unique_id = $ceComps/entity_unique_id]"/>
        <xsl:variable name="defRows" select="/gir/DeferredTaxAdjustment[entity_unique_id = $ceComps/entity_unique_id]"/>

        <xsl:variable name="netGlobeIncome" select="$tutFields/net_globe_income_total"/>
        <xsl:variable name="substanceExclusion" select="$tutFields/substance_exclusion_total"/>
        <xsl:variable name="rawEtrRate" select="$tutFields/etr_rate"/>
        <xsl:variable name="qdmttAmount" select="sum($tutFields/qdmtt_amount)"/>
        <xsl:variable name="topUpTax" select="$tutFields/top_up_tax"/>

        <xsl:variable name="parentEntityId" select="($tuts/tut_parent_entity_unique_id)[1]"/>
        <xsl:variable name="parentEntity" select="key('entityByUniqueId', $parentEntityId)"/>

        <Summary>
            <xsl:call-template name="emit-tuts-rec-jur-codes">
                <xsl:with-param name="tuts" select="$tuts"/>
            </xsl:call-template>

            <xsl:call-template name="emit-summary-jurisdiction">
                <xsl:with-param name="jurisdiction" select="$jurisdiction"/>
                <xsl:with-param name="tuts" select="$tuts"/>
                <xsl:with-param name="parentEntity" select="$parentEntity"/>
            </xsl:call-template>

            <xsl:call-template name="emit-tuts-jur-taxing-rights">
                <xsl:with-param name="tuts" select="$tuts"/>
            </xsl:call-template>

            <xsl:for-each select="$shr/safe_harbour_code">
                <SafeHarbour><xsl:value-of select="."/></SafeHarbour>
            </xsl:for-each>

            <xsl:call-template name="emit-summary-etr-range">
                <xsl:with-param name="shr" select="$shr"/>
                <xsl:with-param name="tuts" select="$tuts"/>
                <xsl:with-param name="etrRate" select="$rawEtrRate"/>
            </xsl:call-template>

            <xsl:call-template name="emit-summary-sbie">
                <xsl:with-param name="shr" select="$shr"/>
                <xsl:with-param name="tuts" select="$tuts"/>
                <xsl:with-param name="substanceExclusion" select="$substanceExclusion"/>
                <xsl:with-param name="tutFields" select="$tutFields"/>
                <xsl:with-param name="topUpTax" select="$topUpTax"/>
            </xsl:call-template>

            <xsl:call-template name="emit-summary-qdmtt-ut">
                <xsl:with-param name="shr" select="$shr"/>
                <xsl:with-param name="tuts" select="$tuts"/>
                <xsl:with-param name="qdmttAmount" select="$qdmttAmount"/>
            </xsl:call-template>

            <xsl:call-template name="emit-summary-globe-tut">
                <xsl:with-param name="shr" select="$shr"/>
                <xsl:with-param name="tuts" select="$tuts"/>
                <xsl:with-param name="topUpTax" select="$topUpTax"/>
            </xsl:call-template>

            <xsl:call-template name="emit-doc-spec">
                <xsl:with-param name="section" select="concat('SUM', $subgroupId, $jurisdiction)"/>
            </xsl:call-template>
        </Summary>
    </xsl:template>

    <!-- ____________________ Summary SECTION EMITTERS ____________________ -->

    <!-- Distinct non-FR summary_rec_jurisdictions across $tuts (Muenchian -->
    <!-- dedup). Shared by Summary and JurisdictionSection.                -->
    <xsl:template name="emit-tuts-rec-jur-codes">
        <xsl:param name="tuts"/>
        <RecJurCode><xsl:value-of select="$FilingCECountry"/></RecJurCode>
        <xsl:for-each select="$tuts/summary_rec_jurisdictions[string-length(.) &gt; 0 and . != $FilingCECountry]">
            <xsl:variable name="cur" select="string(.)"/>
            <xsl:if test="generate-id() = generate-id(
                    ($tuts/summary_rec_jurisdictions[. = $cur])[1])">
                <RecJurCode><xsl:value-of select="$cur"/></RecJurCode>
            </xsl:if>
        </xsl:for-each>
    </xsl:template>

    <!-- Distinct jurisdictions_with_taxing_rights across $tuts (Muenchian -->
    <!-- dedup). Shared by Summary and JurisdictionSection.                -->
    <xsl:template name="emit-tuts-jur-taxing-rights">
        <xsl:param name="tuts"/>
        <xsl:for-each select="$tuts/jurisdictions_with_taxing_rights[string-length(.) &gt; 0]">
            <xsl:variable name="cur" select="string(.)"/>
            <xsl:if test="generate-id() = generate-id(
                    ($tuts/jurisdictions_with_taxing_rights[. = $cur])[1])">
                <JurWithTaxingRights>
                    <JurisdictionName><xsl:value-of select="$cur"/></JurisdictionName>
                </JurWithTaxingRights>
            </xsl:if>
        </xsl:for-each>
    </xsl:template>

    <xsl:template name="emit-summary-jurisdiction">
        <xsl:param name="jurisdiction"/>
        <xsl:param name="tuts"/>
        <xsl:param name="parentEntity"/>
        <Jurisdiction>
            <JurisdictionName><xsl:value-of select="$jurisdiction"/></JurisdictionName>
            <xsl:if test="$tuts">
                <Subgroup>
                    <xsl:call-template name="output-tin">
                        <xsl:with-param name="entity" select="$parentEntity"/>
                    </xsl:call-template>
                    <xsl:for-each select="$tuts/type_of_subgroup[string-length(.) &gt; 0]">
                        <xsl:variable name="cur" select="string(.)"/>
                        <xsl:if test="generate-id() = generate-id(
                                ($tuts/type_of_subgroup[. = $cur])[1])">
                            <TypeofSubGroup><xsl:value-of select="$cur"/></TypeofSubGroup>
                        </xsl:if>
                    </xsl:for-each>
                </Subgroup>
            </xsl:if>
        </Jurisdiction>
    </xsl:template>

    <xsl:template name="emit-summary-etr-range">
        <xsl:param name="shr"/>
        <xsl:param name="tuts"/>
        <xsl:param name="etrRate"/>
        <xsl:if test="$tuts/jurisdictions_with_taxing_rights[string-length(.) &gt; 0]
                      and (not($shr/safe_harbour_code)
                           or $shr/safe_harbour_code = 'GIR1206'
                           or $shr/safe_harbour_code = 'GIR1202')">
            <ETRRange>
                <xsl:call-template name="calculate-etr-range">
                    <xsl:with-param name="etr" select="$etrRate"/>
                </xsl:call-template>
            </ETRRange>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-summary-sbie">
        <xsl:param name="shr"/>
        <xsl:param name="tuts"/>
        <xsl:param name="substanceExclusion"/>
        <xsl:param name="tutFields"/>
        <xsl:param name="topUpTax"/>
        <xsl:if test="$tuts/jurisdictions_with_taxing_rights[string-length(.) &gt; 0]
                      and (not($shr/safe_harbour_code)
                           or $shr/safe_harbour_code = 'GIR1206'
                           or $shr/safe_harbour_code = 'GIR1202')">
            <SBIE>
                <NotApplicable>
                    <xsl:choose>
                        <xsl:when test="$tutFields/sbie_not_applicable = 'true'">true</xsl:when>
                        <xsl:otherwise>false</xsl:otherwise>
                    </xsl:choose>
                </NotApplicable>
                <NoTut>
                    <xsl:choose>
                        <xsl:when test="$topUpTax = 0 and $substanceExclusion &gt; 0">true</xsl:when>
                        <xsl:otherwise>false</xsl:otherwise>
                    </xsl:choose>
                </NoTut>
            </SBIE>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-summary-qdmtt-ut">
        <xsl:param name="shr"/>
        <xsl:param name="tuts"/>
        <xsl:param name="qdmttAmount"/>
        <xsl:if test="$tuts/jurisdictions_with_taxing_rights[string-length(.) &gt; 0]
                      and (not($shr/safe_harbour_code)
                           or $shr/safe_harbour_code = 'GIR1206'
                           or $shr/safe_harbour_code = 'GIR1202')">
            <QDMTTut>
                <xsl:call-template name="calculate-qdmtt-range">
                    <xsl:with-param name="amount" select="$qdmttAmount"/>
                </xsl:call-template>
            </QDMTTut>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-summary-globe-tut">
        <xsl:param name="shr"/>
        <xsl:param name="tuts"/>
        <xsl:param name="topUpTax"/>
        <xsl:if test="$tuts/jurisdictions_with_taxing_rights[string-length(.) &gt; 0]
                      and (not($shr/safe_harbour_code) or $shr/safe_harbour_code = 'GIR1206')">
            <GLoBETut>
                <xsl:call-template name="calculate-globe-tut-range">
                    <xsl:with-param name="amount" select="$topUpTax"/>
                </xsl:call-template>
            </GLoBETut>
        </xsl:if>
    </xsl:template>

    <!-- ____________________ JURISDICTION SECTION TEMPLATE ____________________ -->

    <xsl:template name="emit-jurisdiction-section">
        <xsl:param name="jurisdiction"/>

        <xsl:variable name="shrs" select="key('shrByJur', $jurisdiction)"/>
        <xsl:variable name="tuts" select="key('tutsBySHR', $shrs/shr_unique_id)"/>
        <xsl:variable name="ceComps" select="/gir/Entity[subgroup_unique_id = $tuts/subgroup_unique_id]"/>

        <xsl:variable name="transitionalShrs" select="$shrs[is_shr = 'true']"/>
        <xsl:variable name="standaloneTuts"
            select="$tuts[not(key('shrByUniqueId', shr_unique_id)/is_shr = 'true')]"/>

        <xsl:variable name="jurisdictionCurrency" select="key('localCurrencyByJur', $jurisdiction)/currency"/>
        <xsl:variable name="qdmttJur" select="key('jurisdictionByName', $jurisdiction)"/>
        <xsl:variable name="qdmttCurrency" select="$qdmttJur/local_currency"/>

        <JurisdictionSection>
            <xsl:call-template name="emit-tuts-rec-jur-codes">
                <xsl:with-param name="tuts" select="$tuts"/>
            </xsl:call-template>

            <Jurisdiction>
                <xsl:value-of select="$jurisdiction"/>
            </Jurisdiction>

            <xsl:call-template name="emit-tuts-jur-taxing-rights">
                <xsl:with-param name="tuts" select="$tuts"/>
            </xsl:call-template>

            <xsl:call-template name="emit-jur-local-currency">
                <xsl:with-param name="jurisdiction" select="$jurisdiction"/>
            </xsl:call-template>

            <GLoBETax>
                <xsl:for-each select="$transitionalShrs">
                    <xsl:variable name="shrTuts" select="key('tutsBySHR', shr_unique_id)"/>
                    <xsl:variable name="shrCeComps" select="/gir/Entity[subgroup_unique_id = $shrTuts/subgroup_unique_id]"/>
                    <ETR>
                        <xsl:call-template name="emit-shr-subgroup">
                            <xsl:with-param name="shr" select="."/>
                        </xsl:call-template>
                        <ETRStatus>
                            <xsl:call-template name="emit-etr-exception">
                                <xsl:with-param name="shr" select="."/>
                                <xsl:with-param name="ceComps" select="$shrCeComps"/>
                                <xsl:with-param name="netGlobeIncomeTotal" select="sum($shrTuts/net_globe_income_total)"/>
                            </xsl:call-template>
                            <xsl:call-template name="emit-etr-computation-shr">
                                <xsl:with-param name="shr" select="."/>
                                <xsl:with-param name="ceComps" select="$shrCeComps"/>
                            </xsl:call-template>
                        </ETRStatus>
                    </ETR>
                </xsl:for-each>
                <xsl:for-each select="$standaloneTuts">
                    <xsl:variable name="tut" select="."/>
                    <xsl:variable name="shr" select="key('shrByUniqueId', shr_unique_id)"/>
                    <xsl:variable name="tutCeComps" select="/gir/Entity[subgroup_unique_id = $tut/subgroup_unique_id]"/>
                    <ETR>
                        <xsl:call-template name="emit-tut-subgroup">
                            <xsl:with-param name="tut" select="$tut"/>
                        </xsl:call-template>
                        <ETRStatus>
                            <xsl:call-template name="emit-etr-exception">
                                <xsl:with-param name="shr" select="$shr"/>
                                <xsl:with-param name="ceComps" select="$tutCeComps"/>
                                <xsl:with-param name="netGlobeIncomeTotal" select="$tut/net_globe_income_total"/>
                            </xsl:call-template>
                            <xsl:call-template name="emit-etr-computation-tut">
                                <xsl:with-param name="shr" select="$shr"/>
                                <xsl:with-param name="tut" select="$tut"/>
                                <xsl:with-param name="ceComps" select="$tutCeComps"/>
                                <xsl:with-param name="jurisdictionCurrency" select="$jurisdictionCurrency"/>
                                <xsl:with-param name="qdmttJur" select="$qdmttJur"/>
                                <xsl:with-param name="qdmttCurrency" select="$qdmttCurrency"/>
                            </xsl:call-template>
                        </ETRStatus>
                        <xsl:call-template name="emit-etr-election">
                            <xsl:with-param name="tutFields" select="$tut"/>
                        </xsl:call-template>
                    </ETR>
                </xsl:for-each>
            </GLoBETax>

            <xsl:call-template name="emit-jur-low-tax-jurisdiction">
                <xsl:with-param name="ceComps" select="$ceComps"/>
            </xsl:call-template>

            <xsl:call-template name="emit-jur-overall-recast-higher-note">
                <xsl:with-param name="tuts" select="$standaloneTuts"/>
            </xsl:call-template>

            <xsl:call-template name="emit-jur-etr-rate-cap-note">
                <xsl:with-param name="tuts" select="$standaloneTuts"/>
                <xsl:with-param name="jurisdiction" select="$jurisdiction"/>
            </xsl:call-template>

            <xsl:call-template name="emit-doc-spec">
                <xsl:with-param name="section" select="concat('JUR', $jurisdiction)"/>
            </xsl:call-template>
        </JurisdictionSection>
    </xsl:template>

    <!-- ____________________ JurisdictionSection SECTION EMITTERS ____________________ -->

    <xsl:template name="emit-jur-local-currency">
        <xsl:param name="jurisdiction"/>
        <xsl:variable name="localCurrency" select="key('jurisdictionByName', $jurisdiction)/local_currency"/>
        <xsl:if test="$localCurrency">
            <LocalCurrency>
                <xsl:value-of select="$localCurrency"/>
            </LocalCurrency>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-shr-subgroup">
        <xsl:param name="shr"/>
        <xsl:variable name="tuts" select="key('tutsBySHR', $shr/shr_unique_id)"/>
        <SubGroup>
            <xsl:call-template name="output-tin">
                <xsl:with-param name="entity" select="key('entityByUniqueId', ($tuts/tut_parent_entity_unique_id)[1])"/>
            </xsl:call-template>
            <xsl:for-each select="$tuts/etr_type_of_subgroup[string-length(.) &gt; 0]">
                <xsl:variable name="cur" select="string(.)"/>
                <xsl:if test="generate-id() = generate-id(
                        ($tuts/etr_type_of_subgroup[. = $cur])[1])">
                    <TypeofSubGroup><xsl:value-of select="$cur"/></TypeofSubGroup>
                </xsl:if>
            </xsl:for-each>
        </SubGroup>
    </xsl:template>

    <xsl:template name="emit-tut-subgroup">
        <xsl:param name="tut"/>
        <SubGroup>
            <xsl:call-template name="output-tin">
                <xsl:with-param name="entity" select="key('entityByUniqueId', $tut/tut_parent_entity_unique_id)"/>
            </xsl:call-template>
            <xsl:if test="string-length($tut/etr_type_of_subgroup) &gt; 0">
                <TypeofSubGroup><xsl:value-of select="$tut/etr_type_of_subgroup"/></TypeofSubGroup>
            </xsl:if>
        </SubGroup>
    </xsl:template>

    <xsl:template name="emit-jur-overall-recast-higher-note">
        <xsl:param name="tuts"/>
        <xsl:variable name="overallDefAdj" select="key('overallDefAdjByTut', $tuts/subgroup_unique_id)"/>
        <xsl:variable name="sumRecastHigher" select="sum($overallDefAdj/recast_higher)"/>
        <xsl:if test="$overallDefAdj/recast_higher[number(.) != 0]">
            <AdditionalDataPoint>
                <Description>OverallComputation DeferredTaxAmt convention (RecastHigher)</Description>
                <Text>OverallComputation DeferredTaxAmt is computed by adding RecastHigher to the deferred-tax components, using the same convention as the per-CE computation. Without this addition, the OverallComputation adjustment would not equal the sum of the CE adjustments.</Text>
            </AdditionalDataPoint>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-jur-etr-rate-cap-note">
        <xsl:param name="tuts"/>
        <xsl:param name="jurisdiction"/>
        <xsl:for-each select="$tuts">
            <xsl:variable name="num" select="number(etr_rate)"/>
            <xsl:if test="$num = $num and ($num &lt; 0 or $num &gt; 1)">
                <xsl:variable name="subgroupTin" select="key('entityByUniqueId', tut_parent_entity_unique_id)/tin"/>
                <AdditionalDataPoint>
                    <Description>ETRRate capped to [0,1]</Description>
                    <Text>The computed ETRRate falls outside the [0,1] range required by the declaration format and has been capped (below 0 to 0, above 1 to 1). Real ETRRate: <xsl:value-of select="etr_rate"/>. Considered jurisdiction: <xsl:value-of select="$jurisdiction"/><xsl:if test="$subgroupTin"> (subgroup TIN: <xsl:value-of select="$subgroupTin"/>)</xsl:if>.</Text>
                </AdditionalDataPoint>
            </xsl:if>
        </xsl:for-each>
    </xsl:template>

    <xsl:template name="emit-etr-computation-shr">
        <xsl:param name="shr"/>
        <xsl:param name="ceComps"/>
        <xsl:variable name="shc" select="$shr/safe_harbour_code"/>
        <xsl:variable name="totalProfit" select="sum($ceComps/profit)"/>
        <xsl:choose>
            <xsl:when test="$shc = 'GIR1203' or $shc = 'GIR1204'"/>
            <xsl:when test="$shc = 'GIR1205'">
                <xsl:if test="$totalProfit &gt; 0">
                    <ETRComputation>
                        <xsl:call-template name="emit-shr-overall-computation">
                            <xsl:with-param name="shr" select="$shr"/>
                        </xsl:call-template>
                    </ETRComputation>
                </xsl:if>
            </xsl:when>
            <xsl:otherwise>
                <ETRComputation>
                    <xsl:call-template name="emit-shr-overall-computation">
                        <xsl:with-param name="shr" select="$shr"/>
                    </xsl:call-template>
                </ETRComputation>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="emit-shr-overall-computation">
        <xsl:param name="shr"/>
        <OverallComputation>
            <FANIL>0</FANIL>
            <AdjustedFANIL>0</AdjustedFANIL>
            <NetGlobeIncome>
                <Total>0</Total>
            </NetGlobeIncome>
            <IncomeTaxExpense>0</IncomeTaxExpense>
            <ETRRate>0</ETRRate>
            <TopUpTaxPercentage>0</TopUpTaxPercentage>
            <SubstanceExclusion>
                <Total>
                    <xsl:call-template name="emit-int">
                        <xsl:with-param name="value" select="$shr/SBIE"/>
                    </xsl:call-template>
                </Total>
                <PayrollCost>
                    <xsl:call-template name="emit-int">
                        <xsl:with-param name="value" select="$shr/payroll_cost_total"/>
                    </xsl:call-template>
                </PayrollCost>
                <PayrollMarkUp>
                    <xsl:call-template name="emit-rate-4dp">
                        <xsl:with-param name="value" select="$shr/payroll_markup"/>
                    </xsl:call-template>
                </PayrollMarkUp>
                <TangibleAssetValue>
                    <xsl:call-template name="emit-int">
                        <xsl:with-param name="value" select="$shr/tangible_asset_total"/>
                    </xsl:call-template>
                </TangibleAssetValue>
                <TangibleAssetMarkup>
                    <xsl:call-template name="emit-rate-4dp">
                        <xsl:with-param name="value" select="$shr/tangible_markup"/>
                    </xsl:call-template>
                </TangibleAssetMarkup>
            </SubstanceExclusion>
            <ExcessProfits>0</ExcessProfits>
            <TopUpTax>0</TopUpTax>
            <ExcessNegTaxExpense>
                <PriorYearBalance>0</PriorYearBalance>
                <GeneratedInRFY>0</GeneratedInRFY>
                <UtilizedInRFY>0</UtilizedInRFY>
                <Remaining>0</Remaining>
            </ExcessNegTaxExpense>
        </OverallComputation>
    </xsl:template>

    <xsl:template name="emit-jur-low-tax-jurisdiction">
        <xsl:param name="ceComps"/>
        <xsl:variable name="ltceComps" select="$ceComps[number(topup_tax) &gt; 0]"/>
        <xsl:if test="count($ltceComps) &gt; 0">
            <LowTaxJurisdiction>
                <TopUpTaxAmount>
                    <xsl:call-template name="emit-int">
                        <xsl:with-param name="value" select="sum($ltceComps/topup_tax)"/>
                    </xsl:call-template>
                </TopUpTaxAmount>

                <xsl:for-each select="$ltceComps">
                    <xsl:call-template name="emit-ltce">
                        <xsl:with-param name="ltceEntity" select="."/>
                    </xsl:call-template>
                </xsl:for-each>
            </LowTaxJurisdiction>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-etr-exception">
        <xsl:param name="shr"/>
        <xsl:param name="ceComps"/>
        <xsl:param name="netGlobeIncomeTotal"/>
        <xsl:variable name="shc" select="$shr/safe_harbour_code"/>
        <xsl:variable name="year" select="substring(/gir/Meta/end, 1, 4)"/>
        <xsl:variable name="totalRevenue" select="sum($ceComps/revenue)"/>
        <xsl:variable name="totalProfit" select="sum($ceComps/profit)"/>
        <xsl:variable name="totalIncomeTax" select="sum($ceComps/simplified_income_tax)"/>
        <xsl:variable name="totalGlobeRevenue" select="sum($ceComps/revenue)"/>
        <xsl:variable name="totalFanil" select="sum($ceComps/fanil)"/>
        <xsl:variable name="revenue">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$totalRevenue"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="globeRevenue">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$totalGlobeRevenue"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="netGlobeIncome">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$netGlobeIncomeTotal"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="fANIL">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$totalFanil"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="revenue2">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$totalRevenue"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="profit">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$totalProfit"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="incomeTax">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$totalIncomeTax"/>
            </xsl:call-template>
        </xsl:variable>

        <xsl:if test="$shc = 'GIR1201' or $shc = 'GIR1203' or $shc = 'GIR1204' or $shc = 'GIR1205' or $shc = 'GIR1206'">
            <ETRException>
                <xsl:choose>
                    <xsl:when test="$shc = 'GIR1203' or $shc = 'GIR1204' or $shc = 'GIR1205'">
                        <TransitionalCbCRSafeHarbour>
                            <xsl:if test="$totalRevenue or $shc = 'GIR1203'">
                                <Revenue><xsl:value-of select="$revenue2"/></Revenue>
                            </xsl:if>
                            <Profit><xsl:value-of select="$profit"/></Profit>
                            <xsl:variable name="isIncomeTaxReported">
                                <xsl:call-template name="national-is-transitional-income-tax-reported">
                                    <xsl:with-param name="safeHarbourCode" select="$shc"/>
                                </xsl:call-template>
                            </xsl:variable>
                            <xsl:if test="$totalIncomeTax and $isIncomeTaxReported = 'true'">
                                <IncomeTax><xsl:value-of select="$incomeTax"/></IncomeTax>
                            </xsl:if>
                        </TransitionalCbCRSafeHarbour>
                    </xsl:when>
                    <xsl:when test="$shc = 'GIR1201'">
                        <Deminimis-SimplifiedNMCECalc>
                            <Basis>
                                <xsl:value-of select="$shr/deminimis_basis"/>
                            </Basis>
                            <xsl:call-template name="_emit_fin_data">
                                <xsl:with-param name="year" select="$year"/>
                                <xsl:with-param name="totalRevenue" select="$shr/total_revenues_year_n"/>
                                <xsl:with-param name="totalGlobeRevenue" select="$shr/globe_revenue_year_n"/>
                                <xsl:with-param name="netGlobeIncome" select="$shr/net_globe_income_year_n"/>
                                <xsl:with-param name="totalFanil" select="$shr/fanil_year_n"/>
                            </xsl:call-template>
                            <xsl:call-template name="_emit_fin_data">
                                <xsl:with-param name="year" select="$year - 1"/>
                                <xsl:with-param name="totalRevenue" select="$shr/total_revenues_year_n_1"/>
                                <xsl:with-param name="totalGlobeRevenue" select="$shr/globe_revenue_year_n_1"/>
                                <xsl:with-param name="netGlobeIncome" select="$shr/net_globe_income_year_n_1"/>
                                <xsl:with-param name="totalFanil" select="$shr/fanil_year_n_1"/>
                            </xsl:call-template>
                            <xsl:call-template name="_emit_fin_data">
                                <xsl:with-param name="year" select="$year - 2"/>
                                <xsl:with-param name="totalRevenue" select="$shr/total_revenues_year_n_2"/>
                                <xsl:with-param name="totalGlobeRevenue" select="$shr/globe_revenue_year_n_2"/>
                                <xsl:with-param name="netGlobeIncome" select="$shr/net_globe_income_year_n_2"/>
                                <xsl:with-param name="totalFanil" select="$shr/fanil_year_n_2"/>
                            </xsl:call-template>
                            <Average>
                                <Revenue>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="$shr/total_revenues_average"/>
                                    </xsl:call-template>
                                </Revenue>
                                <GlobeRevenue>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="$shr/globe_revenue_average"/>
                                    </xsl:call-template>
                                </GlobeRevenue>
                                <NetGlobeIncome>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="$shr/net_globe_income_average"/>
                                    </xsl:call-template>
                                </NetGlobeIncome>
                                <FANIL>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="$shr/fanil_average"/>
                                    </xsl:call-template>
                                </FANIL>
                            </Average>
                        </Deminimis-SimplifiedNMCECalc>
                    </xsl:when>
                </xsl:choose>

                <xsl:if test="$shc = 'GIR1206'">
                    <UTPRSafeHarbour>
                        <CITRate>
                            <xsl:value-of select="$shr/utpr_safe_harbour_cit_rate"/>
                        </CITRate>
                    </UTPRSafeHarbour>
                </xsl:if>
            </ETRException>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-etr-computation-tut">
        <xsl:param name="shr"/>
        <xsl:param name="tut"/>
        <xsl:param name="ceComps"/>
        <xsl:param name="jurisdictionCurrency"/>
        <xsl:param name="qdmttJur"/>
        <xsl:param name="qdmttCurrency"/>

        <xsl:variable name="shc" select="$shr/safe_harbour_code"/>

        <xsl:choose>
            <xsl:when test="$shc = 'GIR1201' or $shc = 'GIR1203' or $shc = 'GIR1204'"/>

            <xsl:when test="$shc = 'GIR1207' or $shc = 'GIR1208'">
                <ETRComputation>
                    <xsl:for-each select="$ceComps">
                        <xsl:call-template name="emit-non-material-ce">
                            <xsl:with-param name="ceEntity" select="."/>
                            <xsl:with-param name="emitAggregateSimplified" select="$shc = 'GIR1208'"/>
                        </xsl:call-template>
                    </xsl:for-each>
                </ETRComputation>
            </xsl:when>

            <xsl:when test="$shc = 'GIR1209'">
                <ETRComputation>
                    <xsl:for-each select="$ceComps">
                        <xsl:call-template name="emit-non-material-ce">
                            <xsl:with-param name="ceEntity" select="."/>
                            <xsl:with-param name="emitAggregateSimplified" select="false()"/>
                        </xsl:call-template>
                    </xsl:for-each>
                    <xsl:call-template name="output-overall-computation">
                        <xsl:with-param name="shr" select="$shr"/>
                        <xsl:with-param name="tut" select="$tut"/>
                        <xsl:with-param name="jurisdictionCurrency" select="$jurisdictionCurrency"/>
                        <xsl:with-param name="qdmttJur" select="$qdmttJur"/>
                        <xsl:with-param name="forceSubstanceExclusion" select="true()"/>
                    </xsl:call-template>
                </ETRComputation>
            </xsl:when>
            <xsl:otherwise>
                <xsl:variable name="simplifiedReporting">
                    <xsl:call-template name="resolve-simplified-reporting">
                        <xsl:with-param name="tutFields" select="$tut"/>
                    </xsl:call-template>
                </xsl:variable>
                <ETRComputation>
                    <xsl:if test="$simplifiedReporting != 'true' or (string($tut/top_up_tax) != '' and number($tut/top_up_tax) != 0)">
                        <xsl:for-each select="$ceComps">
                            <xsl:call-template name="emit-ce-computation">
                                <xsl:with-param name="ceEntity" select="."/>
                            </xsl:call-template>
                        </xsl:for-each>
                    </xsl:if>
                    <xsl:call-template name="output-overall-computation">
                        <xsl:with-param name="shr" select="$shr"/>
                        <xsl:with-param name="tut" select="$tut"/>
                        <xsl:with-param name="jurisdictionCurrency" select="$jurisdictionCurrency"/>
                        <xsl:with-param name="qdmttJur" select="$qdmttJur"/>
                        <xsl:with-param name="qdmttCurrency" select="$qdmttCurrency"/>
                    </xsl:call-template>
                </ETRComputation>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="emit-non-material-ce">
        <xsl:param name="ceEntity"/>
        <xsl:param name="emitAggregateSimplified"/>
        <xsl:variable name="nmce" select="/gir/NonMaterialCE[entity_unique_id = $ceEntity/entity_unique_id]"/>
        <xsl:variable name="rev" select="round(sum($nmce/total_revenues))"/>
        <xsl:variable name="hasM1" select="boolean($nmce/total_revenue_rfy_minus_1)"/>
        <xsl:variable name="hasM2" select="boolean($nmce/total_revenue_rfy_minus_2)"/>
        <xsl:variable name="revM1" select="round(sum($nmce/total_revenue_rfy_minus_1))"/>
        <xsl:variable name="revM2" select="round(sum($nmce/total_revenue_rfy_minus_2))"/>

        <Non-MaterialCE>
            <RFY>
                <TotalRevenue>
                    <xsl:call-template name="emit-int">
                        <xsl:with-param name="value" select="$rev"/>
                    </xsl:call-template>
                </TotalRevenue>
                <xsl:if test="$emitAggregateSimplified and $nmce/aggregate_simplified">
                    <AggregateSimplified>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="sum($nmce/aggregate_simplified)"/>
                        </xsl:call-template>
                    </AggregateSimplified>
                </xsl:if>
            </RFY>
            <xsl:if test="$hasM1">
                <RFY-1>
                    <TotalRevenue>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="$revM1"/>
                        </xsl:call-template>
                    </TotalRevenue>
                </RFY-1>
            </xsl:if>
            <xsl:if test="$hasM2">
                <RFY-2>
                    <TotalRevenue>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="$revM2"/>
                        </xsl:call-template>
                    </TotalRevenue>
                </RFY-2>
            </xsl:if>
            <Average>
                <TotalRevenue>
                    <xsl:call-template name="emit-int">
                        <xsl:with-param name="value" select="round(sum($nmce/average_total_revenues))"/>
                    </xsl:call-template>
                </TotalRevenue>
            </Average>
            <ID>
                <xsl:call-template name="output-entity-id">
                    <xsl:with-param name="entity" select="$ceEntity"/>
                </xsl:call-template>
            </ID>
        </Non-MaterialCE>
    </xsl:template>

    <xsl:template name="_emit_fin_data">
        <xsl:param name="year"/>
        <xsl:param name="totalRevenue"/>
        <xsl:param name="totalGlobeRevenue"/>
        <xsl:param name="netGlobeIncome"/>
        <xsl:param name="totalFanil"/>
        <xsl:variable name="revenue">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$totalRevenue"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="globeRevenue">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$totalGlobeRevenue"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="fANIL">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$totalFanil"/>
            </xsl:call-template>
        </xsl:variable>
        <FinancialData>
            <Year><xsl:value-of select="concat($year, '-01-01')"/></Year>
            <xsl:if test="not($totalRevenue = 0)">
                <Revenue><xsl:value-of select="$revenue"/></Revenue>
            </xsl:if>
            <GlobeRevenue><xsl:value-of select="$globeRevenue"/></GlobeRevenue>
            <NetGlobeIncome>
                <xsl:call-template name="emit-int">
                    <xsl:with-param name="value" select="$netGlobeIncome"/>
                </xsl:call-template>
            </NetGlobeIncome>
            <FANIL><xsl:value-of select="$fANIL"/></FANIL>
        </FinancialData>
    </xsl:template>

    <!-- One CEComputation block per entity in the jurisdiction x subgroup. -->
    <xsl:template name="emit-ce-computation">
        <xsl:param name="ceEntity"/>
        <xsl:variable name="ceUid" select="$ceEntity/entity_unique_id"/>

        <xsl:variable name="ngeRows" select="key('ngeAdjByEntity', $ceUid)"/>
        <xsl:variable name="curRows" select="key('currentTaxAdjByEntity', $ceUid)"/>
        <xsl:variable name="defRows" select="key('deferredTaxAdjByEntity', $ceUid)"/>

        <xsl:variable name="meRows" select="key('mainEntityPEandFTEByEntity', $ceUid)"/>
        <xsl:variable name="cbRows" select="key('crossBorderAdjByEntity', $ceUid)"/>
        <xsl:variable name="upeRows" select="key('upeAdjByEntity', $ceUid)"/>
        <xsl:variable name="caRows" select="key('crossAllocByEntity', $ceUid)"/>
        <xsl:variable name="intShip" select="key('intShipTotalsByEntity', $ceUid)"/>

        <xsl:variable name="fanilSum" select="sum($ceEntity/fanil)"/>
        <xsl:variable name="adjFanilTotal" select="$ceEntity/adjusted_fanil"/>
        <xsl:variable name="incomeTaxSum" select="sum($ceEntity/income_tax_expense)"/>
        <xsl:variable name="adjIncomeTaxTotal" select="$ceEntity/adjusted_income_tax"/>
        <xsl:variable name="ceNetGlobeIncomeTotal" select="sum($ngeRows/net_globe_income)"/>
        <xsl:variable name="ceAdjustedCoveredTaxTotal" select="sum($curRows/adjusted_covered_tax)"/>
        <xsl:variable name="ceDeferTaxAdjustTotal" select="sum($defRows/defer_tax_adjust_total)"/>

        <CEComputation>
            <xsl:call-template name="emit-ce-adjusted-fanil">
                <xsl:with-param name="adjFanilTotal" select="$adjFanilTotal"/>
                <xsl:with-param name="fanilSum" select="$fanilSum"/>
                <xsl:with-param name="meRows" select="$meRows"/>
                <xsl:with-param name="cbRows" select="$cbRows"/>
                <xsl:with-param name="upeRows" select="$upeRows"/>
                <xsl:with-param name="ceUid" select="$ceUid"/>
            </xsl:call-template>

            <xsl:call-template name="emit-ce-net-globe-income">
                <xsl:with-param name="netGlobeIncomeTotal" select="$ceNetGlobeIncomeTotal"/>
                <xsl:with-param name="ngeRows" select="$ngeRows"/>
                <xsl:with-param name="intShip" select="$intShip"/>
                <xsl:with-param name="ceUid" select="$ceUid"/>
            </xsl:call-template>

            <xsl:call-template name="emit-ce-adjusted-income-tax">
                <xsl:with-param name="adjIncomeTaxTotal" select="$adjIncomeTaxTotal"/>
                <xsl:with-param name="incomeTaxSum" select="$incomeTaxSum"/>
                <xsl:with-param name="caRows" select="$caRows"/>
            </xsl:call-template>

            <xsl:call-template name="emit-ce-adjusted-covered-tax">
                <xsl:with-param name="ceEntity" select="$ceEntity"/>
                <xsl:with-param name="incomeTaxSum" select="$incomeTaxSum"/>
                <xsl:with-param name="adjustedCoveredTaxTotal" select="$ceAdjustedCoveredTaxTotal"/>
                <xsl:with-param name="deferTaxAdjustTotal" select="$ceDeferTaxAdjustTotal"/>
                <xsl:with-param name="curRows" select="$curRows"/>
                <xsl:with-param name="defRows" select="$defRows"/>
            </xsl:call-template>

            <xsl:call-template name="output-tin">
                <xsl:with-param name="entity" select="$ceEntity"/>
            </xsl:call-template>

            <xsl:call-template name="emit-elections">
                <xsl:with-param name="ceUid" select="$ceUid"/>
            </xsl:call-template>

            <xsl:if test="$ceEntity/other_fas">
                <OtherFAS>
                    <xsl:value-of select="$ceEntity/other_fas"/>
                </OtherFAS>
            </xsl:if>
        </CEComputation>
    </xsl:template>

    <!-- ____________________ CEComputation SECTION EMITTERS ____________________ -->

    <xsl:template name="emit-ce-adjusted-fanil">
        <xsl:param name="adjFanilTotal"/>
        <xsl:param name="fanilSum"/>
        <xsl:param name="meRows"/>
        <xsl:param name="cbRows"/>
        <xsl:param name="upeRows"/>
        <xsl:param name="ceUid"/>
        <xsl:variable name="total">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$adjFanilTotal"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="fANIL">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$fanilSum"/>
            </xsl:call-template>
        </xsl:variable>
        <AdjustedFANIL>
            <Total><xsl:value-of select="$total"/></Total>
            <FANIL><xsl:value-of select="$fANIL"/></FANIL>
            <xsl:if test="$meRows or $cbRows or $upeRows">
                <Adjustment>
                    <xsl:for-each select="$meRows">
                        <xsl:variable name="otherTinEntity" select="key('entityByUniqueId', other_tin_entity_unique_id)"/>
                        <xsl:call-template name="emit-me-pe-fte-code">
                            <xsl:with-param name="code">GIR1701</xsl:with-param>
                            <xsl:with-param name="val" select="sum(GIR1701)"/>
                            <xsl:with-param name="otherTinEntity" select="$otherTinEntity"/>
                        </xsl:call-template>
                        <xsl:call-template name="emit-me-pe-fte-code">
                            <xsl:with-param name="code">GIR1702</xsl:with-param>
                            <xsl:with-param name="val" select="sum(GIR1702)"/>
                            <xsl:with-param name="otherTinEntity" select="$otherTinEntity"/>
                        </xsl:call-template>
                        <xsl:call-template name="emit-me-pe-fte-code">
                            <xsl:with-param name="code">GIR1703</xsl:with-param>
                            <xsl:with-param name="val" select="sum(GIR1703)"/>
                            <xsl:with-param name="otherTinEntity" select="$otherTinEntity"/>
                        </xsl:call-template>
                        <xsl:call-template name="emit-me-pe-fte-code">
                            <xsl:with-param name="code">GIR1704</xsl:with-param>
                            <xsl:with-param name="val" select="sum(GIR1704)"/>
                            <xsl:with-param name="otherTinEntity" select="$otherTinEntity"/>
                        </xsl:call-template>
                    </xsl:for-each>
                    <xsl:for-each select="$cbRows">
                        <xsl:variable name="otherTinEntity" select="key('entityByUniqueId', other_tin_entity_unique_id)"/>
                        <xsl:call-template name="emit-cross-border-code">
                            <xsl:with-param name="code">GIR1801</xsl:with-param>
                            <xsl:with-param name="val" select="sum(GIR1801)"/>
                            <xsl:with-param name="otherTinEntity" select="$otherTinEntity"/>
                        </xsl:call-template>
                        <xsl:call-template name="emit-cross-border-code">
                            <xsl:with-param name="code">GIR1802</xsl:with-param>
                            <xsl:with-param name="val" select="sum(GIR1802)"/>
                            <xsl:with-param name="otherTinEntity" select="$otherTinEntity"/>
                        </xsl:call-template>
                    </xsl:for-each>
                    <xsl:for-each select="$upeRows">
                        <xsl:call-template name="emit-ce-upe-adjustment">
                            <xsl:with-param name="ceUid" select="$ceUid"/>
                        </xsl:call-template>
                    </xsl:for-each>
                </Adjustment>
            </xsl:if>
        </AdjustedFANIL>
    </xsl:template>

    <!-- One UPEAdjustments row. Context node is the UPEAdjustment row. -->
    <xsl:template name="emit-ce-upe-adjustment">
        <xsl:param name="ceUid"/>
        <xsl:variable name="amount">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum(reduction_amount)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="upeBasis" select="basis"/>
        <UPEAdjustments>
            <Basis><xsl:value-of select="$upeBasis"/></Basis>
            <xsl:if test="(reduction_amount and not(reduction_amount = 0)) or reduction_exception = 'true'">
                <Reductions>
                    <xsl:choose>
                        <xsl:when test="reduction_amount and not(reduction_amount = 0)">
                            <Amount><xsl:value-of select="$amount"/></Amount>
                        </xsl:when>
                        <xsl:otherwise>
                            <Exception><xsl:value-of select="reduction_exception"/></Exception>
                        </xsl:otherwise>
                    </xsl:choose>
                </Reductions>
            </xsl:if>
            <xsl:for-each select="key('upeAdjOwnerByEntityBasis', concat($ceUid, '|', $upeBasis))">
                <xsl:call-template name="emit-ce-upe-owner"/>
            </xsl:for-each>
        </UPEAdjustments>
    </xsl:template>

    <!-- One IdentificationOfOwners row. Context node is the owner row. -->
    <xsl:template name="emit-ce-upe-owner">
        <xsl:variable name="ownershipPercentage">
            <xsl:call-template name="emit-rate-4dp">
                <xsl:with-param name="value" select="ownership_percentage"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="taxRate">
            <xsl:call-template name="emit-rate-4dp">
                <xsl:with-param name="value" select="tax_rate"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="numOfOwners">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum(num_of_owners)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="taxRate2">
            <xsl:call-template name="emit-rate-4dp">
                <xsl:with-param name="value" select="tax_rate"/>
            </xsl:call-template>
        </xsl:variable>
        <IdentificationOfOwners>
            <OwnershipPercentage><xsl:value-of select="$ownershipPercentage"/></OwnershipPercentage>
            <xsl:choose>
                <xsl:when test="kind = 'EntityOwner'">
                    <EntityOwner>
                        <xsl:call-template name="output-tin">
                            <xsl:with-param name="entity" select="key('entityByUniqueId', owner_entity_unique_id)"/>
                        </xsl:call-template>
                        <ResCountryCode><xsl:value-of select="key('entityByUniqueId', owner_entity_unique_id)/jurisdiction"/></ResCountryCode>
                        <xsl:if test="tax_rate and not(tax_rate = 0)">
                            <TaxRate><xsl:value-of select="$taxRate"/></TaxRate>
                        </xsl:if>
                        <xsl:if test="ex_type_of_entity">
                            <ExTypeOfEntity><xsl:value-of select="ex_type_of_entity"/></ExTypeOfEntity>
                        </xsl:if>
                    </EntityOwner>
                </xsl:when>
                <xsl:otherwise>
                    <IndOwners>
                        <NumOfOwners><xsl:value-of select="$numOfOwners"/></NumOfOwners>
                        <xsl:if test="res_country_code">
                            <ResCountryCode><xsl:value-of select="res_country_code"/></ResCountryCode>
                        </xsl:if>
                        <xsl:if test="tax_rate and not(tax_rate = 0)">
                            <TaxRate><xsl:value-of select="$taxRate2"/></TaxRate>
                        </xsl:if>
                    </IndOwners>
                </xsl:otherwise>
            </xsl:choose>
        </IdentificationOfOwners>
    </xsl:template>

    <xsl:template name="emit-ce-net-globe-income">
        <xsl:param name="netGlobeIncomeTotal"/>
        <xsl:param name="ngeRows"/>
        <xsl:param name="intShip"/>
        <xsl:param name="ceUid"/>
        <xsl:variable name="total">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$netGlobeIncomeTotal"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="total2">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($intShip/int_ship_total)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="revenue">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($intShip/int_ship_revenue)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="costs">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($intShip/int_ship_costs)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="total3">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($intShip/anc_total)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="revenue2">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($intShip/anc_revenue)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="costs2">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($intShip/anc_costs)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="payrollCosts">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($intShip/substance_payroll_costs)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="tangibleAssets">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($intShip/substance_tangible_assets)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="coveredTaxes">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($intShip/covered_taxes)"/>
            </xsl:call-template>
        </xsl:variable>
        <NetGlobeIncome>
            <Total><xsl:value-of select="$total"/></Total>
            <xsl:call-template name="emit-nge-adjustments">
                <xsl:with-param name="src" select="$ngeRows"/>
            </xsl:call-template>
            <xsl:if test="$intShip">
                <IntShippingIncome>
                    <InternationalShipIncome>
                        <Total><xsl:value-of select="$total2"/></Total>
                        <xsl:for-each select="key('intShipCategoryByEntity', $ceUid)">
                            <Category><xsl:value-of select="category"/></Category>
                        </xsl:for-each>
                        <Revenue><xsl:value-of select="$revenue"/></Revenue>
                        <Costs><xsl:value-of select="$costs"/></Costs>
                    </InternationalShipIncome>
                    <QualifiedAncShipIncome>
                        <Total><xsl:value-of select="$total3"/></Total>
                        <Category><xsl:value-of select="$intShip/anc_category"/></Category>
                        <Revenue><xsl:value-of select="$revenue2"/></Revenue>
                        <Costs><xsl:value-of select="$costs2"/></Costs>
                    </QualifiedAncShipIncome>
                    <SubstanceExclusion>
                        <PayrollCosts><xsl:value-of select="$payrollCosts"/></PayrollCosts>
                        <TangibleAssets><xsl:value-of select="$tangibleAssets"/></TangibleAssets>
                    </SubstanceExclusion>
                    <CoveredTaxes><xsl:value-of select="$coveredTaxes"/></CoveredTaxes>
                </IntShippingIncome>
            </xsl:if>
        </NetGlobeIncome>
    </xsl:template>

    <xsl:template name="emit-ce-adjusted-income-tax">
        <xsl:param name="adjIncomeTaxTotal"/>
        <xsl:param name="incomeTaxSum"/>
        <xsl:param name="caRows"/>
        <xsl:variable name="total">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$adjIncomeTaxTotal"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="incomeTax">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$incomeTaxSum"/>
            </xsl:call-template>
        </xsl:variable>
        <AdjustedIncomeTax>
            <Total><xsl:value-of select="$total"/></Total>
            <IncomeTax><xsl:value-of select="$incomeTax"/></IncomeTax>
            <xsl:for-each select="$caRows">
                <xsl:call-template name="emit-ce-cross-allocation"/>
            </xsl:for-each>
        </AdjustedIncomeTax>
    </xsl:template>

    <!-- One CrossAllocation row. Context node is the CrossAllocation row. -->
    <xsl:template name="emit-ce-cross-allocation">
        <xsl:variable name="ca" select="."/>
        <xsl:if test="$ca/basis_GIR2301 = 'true' or $ca/basis_GIR2302 = 'true' or $ca/basis_GIR2303 = 'true' or $ca/basis_GIR2304 = 'true' or $ca/basis_GIR2305 = 'true' or $ca/basis_GIR2306 = 'true' or $ca/basis_GIR2307 = 'true' or $ca/basis_GIR2308 = 'true' or $ca/basis_GIR2309 = 'true'">
            <CrossAllocation>
                <xsl:if test="$ca/basis_GIR2301 = 'true'"><Basis>GIR2301</Basis></xsl:if>
                <xsl:if test="$ca/basis_GIR2302 = 'true'"><Basis>GIR2302</Basis></xsl:if>
                <xsl:if test="$ca/basis_GIR2303 = 'true'"><Basis>GIR2303</Basis></xsl:if>
                <xsl:if test="$ca/basis_GIR2304 = 'true'"><Basis>GIR2304</Basis></xsl:if>
                <xsl:if test="$ca/basis_GIR2305 = 'true'"><Basis>GIR2305</Basis></xsl:if>
                <xsl:if test="$ca/basis_GIR2306 = 'true'"><Basis>GIR2306</Basis></xsl:if>
                <xsl:if test="$ca/basis_GIR2307 = 'true'"><Basis>GIR2307</Basis></xsl:if>
                <xsl:if test="$ca/basis_GIR2308 = 'true'"><Basis>GIR2308</Basis></xsl:if>
                <xsl:if test="$ca/basis_GIR2309 = 'true'"><Basis>GIR2309</Basis></xsl:if>
                <xsl:call-template name="output-tin">
                    <xsl:with-param name="entity" select="key('entityByUniqueId', $ca/other_tin_entity_unique_id)"/>
                    <xsl:with-param name="element-name" select="'OtherTIN'"/>
                </xsl:call-template>
                <ResCountryCode><xsl:value-of select="key('entityByUniqueId', $ca/other_tin_entity_unique_id)/jurisdiction"/></ResCountryCode>
                <xsl:variable name="caAmt" select="sum($ca/amount)"/>
                <xsl:choose>
                    <xsl:when test="$caAmt &gt; 0">
                        <Additions>
                            <xsl:call-template name="emit-int">
                                <xsl:with-param name="value" select="$caAmt"/>
                            </xsl:call-template>
                        </Additions>
                    </xsl:when>
                    <xsl:when test="$caAmt &lt; 0">
                        <Reductions>
                            <xsl:call-template name="emit-int">
                                <xsl:with-param name="value" select="$caAmt"/>
                            </xsl:call-template>
                        </Reductions>
                    </xsl:when>
                </xsl:choose>
            </CrossAllocation>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-ce-adjusted-covered-tax">
        <xsl:param name="ceEntity"/>
        <xsl:param name="incomeTaxSum"/>
        <xsl:param name="adjustedCoveredTaxTotal"/>
        <xsl:param name="deferTaxAdjustTotal"/>
        <xsl:param name="curRows"/>
        <xsl:param name="defRows"/>
        <xsl:variable name="total">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$adjustedCoveredTaxTotal"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="total2">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$deferTaxAdjustTotal"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="deferTaxExpense">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($defRows/defer_tax_expense)"/>
            </xsl:call-template>
        </xsl:variable>
        <AdjustedCoveredTax>
            <Total><xsl:value-of select="$total"/></Total>
            <xsl:call-template name="emit-current-tax-adjustments">
                <xsl:with-param name="src" select="$curRows"/>
            </xsl:call-template>

            <DeferTaxAdjustAmt>
                <Total><xsl:value-of select="$total2"/></Total>
                <DeferTaxExpense><xsl:value-of select="$deferTaxExpense"/></DeferTaxExpense>
                <xsl:call-template name="emit-deferred-tax-adjustments-per-entity">
                    <xsl:with-param name="src" select="$defRows"/>
                </xsl:call-template>
            </DeferTaxAdjustAmt>
        </AdjustedCoveredTax>
    </xsl:template>

    <!-- One <MainEntityPEandFTE> per basis code carrying a non-zero value.     -->
    <!-- Single signed value: positive -> Additions, negative -> Reductions.    -->
    <!-- Both elements are XSD-mandatory; the unused side is emitted as 0 and    -->
    <!-- Reductions carries the positive magnitude so schematron rule 60028     -->
    <!-- (Total = FANIL + ΣAdditions − ΣReductions) holds.                       -->
    <xsl:template name="emit-me-pe-fte-code">
        <xsl:param name="code"/>
        <xsl:param name="val"/>
        <xsl:param name="otherTinEntity"/>
        <xsl:if test="$val != 0">
            <MainEntityPEandFTE>
                <Basis><xsl:value-of select="$code"/></Basis>
                <xsl:call-template name="output-tin">
                    <xsl:with-param name="entity" select="$otherTinEntity"/>
                    <xsl:with-param name="element-name" select="'OtherTIN'"/>
                </xsl:call-template>
                <Additions>
                    <xsl:choose>
                        <xsl:when test="$val &gt; 0">
                            <xsl:call-template name="emit-int">
                                <xsl:with-param name="value" select="$val"/>
                            </xsl:call-template>
                        </xsl:when>
                        <xsl:otherwise>0</xsl:otherwise>
                    </xsl:choose>
                </Additions>
                <Reductions>
                    <xsl:choose>
                        <xsl:when test="$val &lt; 0">
                            <xsl:call-template name="emit-int">
                                <xsl:with-param name="value" select="-$val"/>
                            </xsl:call-template>
                        </xsl:when>
                        <xsl:otherwise>0</xsl:otherwise>
                    </xsl:choose>
                </Reductions>
            </MainEntityPEandFTE>
        </xsl:if>
    </xsl:template>

    <!-- One <CrossBorderAdjustments> per basis code; Additions/Reductions are  -->
    <!-- XSD-optional, so only the sign-relevant side is emitted (no rule 60028 -->
    <!-- tie for this block; Reductions carries the positive magnitude).        -->
    <xsl:template name="emit-cross-border-code">
        <xsl:param name="code"/>
        <xsl:param name="val"/>
        <xsl:param name="otherTinEntity"/>
        <xsl:variable name="additions">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$val"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="reductions">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="-$val"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:if test="$val != 0">
            <CrossBorderAdjustments>
                <Basis><xsl:value-of select="$code"/></Basis>
                <xsl:call-template name="output-tin">
                    <xsl:with-param name="entity" select="$otherTinEntity"/>
                    <xsl:with-param name="element-name" select="'OtherTIN'"/>
                </xsl:call-template>
                <xsl:choose>
                    <xsl:when test="$val &gt; 0">
                        <Additions><xsl:value-of select="$additions"/></Additions>
                    </xsl:when>
                    <xsl:otherwise>
                        <Reductions><xsl:value-of select="$reductions"/></Reductions>
                    </xsl:otherwise>
                </xsl:choose>
            </CrossBorderAdjustments>
        </xsl:if>
    </xsl:template>

    <!-- Elections block (only emitted when the entity carries any election data). -->
    <xsl:template name="emit-elections">
        <xsl:param name="ceUid"/>

        <xsl:variable name="scalars" select="key('electionScalarsByEntity', $ceUid)"/>
        <xsl:variable name="a634" select="key('electionA634ByEntity', $ceUid)"/>
        <xsl:variable name="a75" select="key('electionA75ByEntity', $ceUid)"/>
        <xsl:variable name="a76" select="key('electionA76ByEntity', $ceUid)"/>
        <xsl:variable name="aggRep" select="key('aggRepByEntity', $ceUid)"/>
        <xsl:variable name="hasScalar" select="
            string($scalars/election_art_1_5_3_status) != ''
            or string($scalars/election_simpl_calculations) != ''
            or string($scalars/election_art_3_2_1) != ''
            or string($scalars/election_art_3_2_1b_status) != ''
            or string($scalars/election_art_3_2_1c_status) != ''
            or string($scalars/election_art_4_4_7_status) != ''
            or string($scalars/election_art_4_5_6_status) != ''"/>

        <xsl:if test="$hasScalar or $a634 or $a75 or $a76 or $aggRep">
            <Elections>
                <xsl:call-template name="emit-election-with-revocation">
                    <xsl:with-param name="elemName" select="'Art1.5.3'"/>
                    <xsl:with-param name="status" select="$scalars/election_art_1_5_3_status"/>
                    <xsl:with-param name="electionYear" select="$scalars/election_art_1_5_3_election_year"/>
                    <xsl:with-param name="revocationYear" select="$scalars/election_art_1_5_3_revocation_year"/>
                </xsl:call-template>
                <xsl:if test="string($scalars/election_simpl_calculations) != ''">
                    <SimplCalculations><xsl:value-of select="$scalars/election_simpl_calculations"/></SimplCalculations>
                </xsl:if>
                <xsl:if test="string($scalars/election_art_3_2_1) != ''">
                    <Art3.2.1><xsl:value-of select="$scalars/election_art_3_2_1"/></Art3.2.1>
                </xsl:if>
                <xsl:call-template name="emit-election-with-revocation">
                    <xsl:with-param name="elemName" select="'Art3.2.1b'"/>
                    <xsl:with-param name="status" select="$scalars/election_art_3_2_1b_status"/>
                    <xsl:with-param name="electionYear" select="$scalars/election_art_3_2_1b_election_year"/>
                    <xsl:with-param name="revocationYear" select="$scalars/election_art_3_2_1b_revocation_year"/>
                </xsl:call-template>
                <xsl:call-template name="emit-election-with-revocation">
                    <xsl:with-param name="elemName" select="'Art3.2.1c'"/>
                    <xsl:with-param name="status" select="$scalars/election_art_3_2_1c_status"/>
                    <xsl:with-param name="electionYear" select="$scalars/election_art_3_2_1c_election_year"/>
                    <xsl:with-param name="revocationYear" select="$scalars/election_art_3_2_1c_revocation_year"/>
                </xsl:call-template>
                <xsl:for-each select="$a634">
                    <xsl:call-template name="emit-elections-art634"/>
                </xsl:for-each>
                <xsl:if test="$aggRep">
                    <xsl:call-template name="emit-elections-agg-reporting">
                        <xsl:with-param name="aggRep" select="$aggRep"/>
                        <xsl:with-param name="ceUid" select="$ceUid"/>
                    </xsl:call-template>
                </xsl:if>
                <xsl:call-template name="emit-election-with-revocation">
                    <xsl:with-param name="elemName" select="'Art4.4.7'"/>
                    <xsl:with-param name="status" select="$scalars/election_art_4_4_7_status"/>
                    <xsl:with-param name="electionYear" select="$scalars/election_art_4_4_7_election_year"/>
                    <xsl:with-param name="revocationYear" select="$scalars/election_art_4_4_7_revocation_year"/>
                </xsl:call-template>
                <xsl:call-template name="emit-election-with-revocation">
                    <xsl:with-param name="elemName" select="'Art4.5.6'"/>
                    <xsl:with-param name="status" select="$scalars/election_art_4_5_6_status"/>
                    <xsl:with-param name="electionYear" select="$scalars/election_art_4_5_6_election_year"/>
                    <xsl:with-param name="revocationYear" select="$scalars/election_art_4_5_6_revocation_year"/>
                </xsl:call-template>
                <xsl:for-each select="$a75">
                    <xsl:call-template name="emit-elections-art75">
                        <xsl:with-param name="ceUid" select="$ceUid"/>
                    </xsl:call-template>
                </xsl:for-each>
                <xsl:for-each select="$a76">
                    <xsl:call-template name="emit-elections-art76"/>
                </xsl:for-each>
            </Elections>
        </xsl:if>
    </xsl:template>

    <!-- ____________________ Elections SUB-EMITTERS ____________________ -->

    <!-- One Art6.3.4 election. Context node is the ElectionArt634 row. -->
    <xsl:template name="emit-elections-art634">
        <Art6.3.4>
            <FYTriggerEvent><xsl:value-of select="fy_trigger_event"/></FYTriggerEvent>
            <Inclusion>
                <xsl:choose>
                    <xsl:when test="inclusion_kind = 'Art6.3.4.c.ii'">
                        <Art6.3.4.c.ii><xsl:value-of select="inclusion_value"/></Art6.3.4.c.ii>
                    </xsl:when>
                    <xsl:otherwise>
                        <Art6.3.4.c.i><xsl:value-of select="inclusion_value"/></Art6.3.4.c.i>
                    </xsl:otherwise>
                </xsl:choose>
            </Inclusion>
        </Art6.3.4>
    </xsl:template>

    <xsl:template name="emit-elections-agg-reporting">
        <xsl:param name="aggRep"/>
        <xsl:param name="ceUid"/>
        <AggregatedReporting>
            <xsl:call-template name="output-tin">
                <xsl:with-param name="entity" select="key('entityByUniqueId', $aggRep[1]/tax_consol_group_entity_unique_id)"/>
                <xsl:with-param name="element-name" select="'TaxConsolGroupTIN'"/>
            </xsl:call-template>
            <xsl:for-each select="key('aggRepEntityByEntity', $ceUid)">
                <xsl:call-template name="output-tin">
                    <xsl:with-param name="entity" select="key('entityByUniqueId', aggregated_entity_unique_id)"/>
                    <xsl:with-param name="element-name" select="'EntityTIN'"/>
                </xsl:call-template>
            </xsl:for-each>
        </AggregatedReporting>
    </xsl:template>

    <!-- One Art7.5 election. Context node is the ElectionArt75 row. -->
    <xsl:template name="emit-elections-art75">
        <xsl:param name="ceUid"/>
        <xsl:variable name="a75row" select="."/>
        <Art7.5>
            <Status><xsl:value-of select="status"/></Status>
            <xsl:if test="string(election_year) != ''">
                <ElectionYear><xsl:value-of select="election_year"/></ElectionYear>
                <xsl:if test="string(revocation_year) != '' and not(status = 'true')">
                    <RevocationYear><xsl:value-of select="revocation_year"/></RevocationYear>
                </xsl:if>
                <xsl:for-each select="key('electionA75OwnerByEntityYear', concat($ceUid, '|', $a75row/election_year))">
                    <xsl:call-template name="output-tin">
                        <xsl:with-param name="entity" select="key('entityByUniqueId', ce_owner_entity_unique_id)"/>
                        <xsl:with-param name="element-name" select="'CEOwnerTIN'"/>
                    </xsl:call-template>
                </xsl:for-each>
            </xsl:if>
        </Art7.5>
    </xsl:template>

    <!-- One Art7.6 election. Context node is the ElectionArt76 row. -->
    <xsl:template name="emit-elections-art76">
        <xsl:variable name="actualDeemedDist">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum(actual_deemed_dist)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="localCreditableTaxGross">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum(local_creditable_tax_gross)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="shareOfUndistNetGlobeInc">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum(share_of_undist_net_globe_inc)"/>
            </xsl:call-template>
        </xsl:variable>
        <Art7.6>
            <Status><xsl:value-of select="status"/></Status>
            <ElectionYear><xsl:value-of select="election_year"/></ElectionYear>
            <xsl:if test="string(revocation_year) != '' and not(status = 'true')">
                <RevocationYear><xsl:value-of select="revocation_year"/></RevocationYear>
            </xsl:if>
            <ActualDeemedDist><xsl:value-of select="$actualDeemedDist"/></ActualDeemedDist>
            <LocalCreditableTaxGross><xsl:value-of select="$localCreditableTaxGross"/></LocalCreditableTaxGross>
            <ShareOfUndistNetGlobeInc><xsl:value-of select="$shareOfUndistNetGlobeInc"/></ShareOfUndistNetGlobeInc>
            <xsl:call-template name="output-tin">
                <xsl:with-param name="entity" select="key('entityByUniqueId', investment_entity_unique_id)"/>
                <xsl:with-param name="element-name" select="'InvestmentEntityTIN'"/>
            </xsl:call-template>
        </Art7.6>
    </xsl:template>

    <!-- ElectionWithRevocation pattern: Status, then optional (ElectionYear + RevocationYear). -->
    <!-- Per rule 70056, RevocationYear is emitted only when Status is not 'true'.               -->
    <xsl:template name="emit-election-with-revocation">
        <xsl:param name="elemName"/>
        <xsl:param name="status"/>
        <xsl:param name="electionYear"/>
        <xsl:param name="revocationYear"/>
        <xsl:if test="string($status) != ''">
            <xsl:element name="{$elemName}">
                <Status><xsl:value-of select="$status"/></Status>
                <xsl:if test="string($electionYear) != ''">
                    <ElectionYear><xsl:value-of select="$electionYear"/></ElectionYear>
                    <xsl:if test="string($revocationYear) != '' and not($status = 'true')">
                        <RevocationYear><xsl:value-of select="$revocationYear"/></RevocationYear>
                    </xsl:if>
                </xsl:if>
            </xsl:element>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-etr-election">
        <xsl:param name="tutFields"/>
        <xsl:variable name="election" select="key('jurisdictionByName', $tutFields/jurisdiction)"/>

        <xsl:variable name="simplifiedReporting">
            <xsl:call-template name="resolve-simplified-reporting">
                <xsl:with-param name="tutFields" select="$tutFields"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="art415">
            <xsl:call-template name="resolve-art415">
                <xsl:with-param name="tutFields" select="$tutFields"/>
            </xsl:call-template>
        </xsl:variable>

        <xsl:variable name="hasElection" select="
            $election/art3.2.6 = 'true'
            or $art415 = 'true'
            or $election/art4.6.1 = 'true'
            or $election/art5.3.1 = 'true'
            or $election/art3.2.2 = 'true'
            or $election/art3.2.5 = 'true'
            or $election/art3.2.8 = 'true'
            or $election/no_def_tax_allocation = 'true'
            or $election/art4.5 = 'true'
            or $election/art3.2.1.c = 'true'
            or $simplifiedReporting = 'true'"/>

        <xsl:if test="$hasElection">
            <Election>
                <xsl:if test="$election/art3.2.6 = 'true'"><Art3.2.6>true</Art3.2.6></xsl:if>
                <xsl:if test="$art415 = 'true'"><Art4.1.5>true</Art4.1.5></xsl:if>
                <xsl:if test="$election/art4.6.1 = 'true'"><Art4.6.1>true</Art4.6.1></xsl:if>
                <xsl:if test="$election/art5.3.1 = 'true'"><Art5.3.1>true</Art5.3.1></xsl:if>

                <xsl:call-template name="emit-etr-election-status">
                    <xsl:with-param name="elemName" select="'Art3.2.2'"/>
                    <xsl:with-param name="flag" select="$election/art3.2.2"/>
                    <xsl:with-param name="electionYear" select="$election/art3.2.2_election_year"/>
                    <xsl:with-param name="revocationYear" select="$election/art3.2.2_revocation_year"/>
                </xsl:call-template>
                <xsl:call-template name="emit-etr-election-status">
                    <xsl:with-param name="elemName" select="'Art3.2.5'"/>
                    <xsl:with-param name="flag" select="$election/art3.2.5"/>
                    <xsl:with-param name="electionYear" select="$election/art3.2.5_election_year"/>
                    <xsl:with-param name="revocationYear" select="$election/art3.2.5_revocation_year"/>
                </xsl:call-template>
                <xsl:call-template name="emit-etr-election-status">
                    <xsl:with-param name="elemName" select="'Art3.2.8'"/>
                    <xsl:with-param name="flag" select="$election/art3.2.8"/>
                    <xsl:with-param name="electionYear" select="$election/art3.2.8_election_year"/>
                    <xsl:with-param name="revocationYear" select="$election/art3.2.8_revocation_year"/>
                </xsl:call-template>
                <xsl:call-template name="emit-etr-election-status">
                    <xsl:with-param name="elemName" select="'NoDefTaxAllocation'"/>
                    <xsl:with-param name="flag" select="$election/no_def_tax_allocation"/>
                    <xsl:with-param name="electionYear" select="$election/no_def_tax_allocation_election_year"/>
                    <xsl:with-param name="revocationYear" select="$election/no_def_tax_allocation_revocation_year"/>
                </xsl:call-template>
                <xsl:call-template name="emit-etr-election-status">
                    <xsl:with-param name="elemName" select="'Art4.5'"/>
                    <xsl:with-param name="flag" select="$election/art4.5"/>
                    <xsl:with-param name="electionYear" select="$election/art4.5_election_year"/>
                    <xsl:with-param name="revocationYear" select="$election/art4.5_revocation_year"/>
                </xsl:call-template>

                <xsl:if test="$election/art3.2.1.c = 'true'">
                    <Art3.2.1.c>
                        <Status>true</Status>
                        <xsl:if test="string($election/art3.2.1.c_election_year) != ''">
                            <ElectionYear><xsl:value-of select="$election/art3.2.1.c_election_year"/></ElectionYear>
                            <xsl:if test="string($election/art3.2.1.c_revocation_year) != ''">
                                <RevocationYear><xsl:value-of select="$election/art3.2.1.c_revocation_year"/></RevocationYear>
                            </xsl:if>
                        </xsl:if>
                        <xsl:if test="string($election/art3.2.1.c_qual_owner_intent_balance) != ''">
                            <QualOwnerIntentBalance>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="$election/art3.2.1.c_qual_owner_intent_balance"/>
                                </xsl:call-template>
                            </QualOwnerIntentBalance>
                        </xsl:if>
                        <xsl:if test="string($election/art3.2.1.c_additions) != ''">
                            <Additions>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="$election/art3.2.1.c_additions"/>
                                </xsl:call-template>
                            </Additions>
                        </xsl:if>
                        <xsl:if test="string($election/art3.2.1.c_reductions) != ''">
                            <Reductions>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="$election/art3.2.1.c_reductions"/>
                                </xsl:call-template>
                            </Reductions>
                        </xsl:if>
                        <xsl:if test="string($election/art3.2.1.c_outstanding_balance) != ''">
                            <OutstandingBalance>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="$election/art3.2.1.c_outstanding_balance"/>
                                </xsl:call-template>
                            </OutstandingBalance>
                        </xsl:if>
                    </Art3.2.1.c>
                </xsl:if>

                <xsl:if test="$simplifiedReporting = 'true'"><SimplifiedReporting>true</SimplifiedReporting></xsl:if>
            </Election>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-etr-election-status">
        <xsl:param name="elemName"/>
        <xsl:param name="flag"/>
        <xsl:param name="electionYear"/>
        <xsl:param name="revocationYear"/>
        <xsl:if test="$flag = 'true'">
            <xsl:element name="{$elemName}">
                <Status>true</Status>
                <xsl:if test="string($electionYear) != ''">
                    <ElectionYear><xsl:value-of select="$electionYear"/></ElectionYear>
                    <xsl:if test="string($revocationYear) != ''">
                        <RevocationYear><xsl:value-of select="$revocationYear"/></RevocationYear>
                    </xsl:if>
                </xsl:if>
            </xsl:element>
        </xsl:if>
    </xsl:template>

    <xsl:template name="resolve-simplified-reporting">
        <xsl:param name="tutFields"/>
        <xsl:variable name="election" select="key('jurisdictionByName', $tutFields/jurisdiction)"/>
        <xsl:choose>
            <xsl:when test="string($election/simplified_reporting) != ''">
                <xsl:value-of select="$election/simplified_reporting"/>
            </xsl:when>
            <xsl:when test="(string($tutFields/top_up_tax) = '' or number($tutFields/top_up_tax) = 0) and not(key('shrByUniqueId', $tutFields/shr_unique_id)/is_shr = 'true')">true</xsl:when>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="resolve-art415">
        <xsl:param name="tutFields"/>
        <xsl:variable name="election" select="key('jurisdictionByName', $tutFields/jurisdiction)"/>
        <xsl:variable name="generatedInRfy" select="number($tutFields/excess_neg_tax_generated_in_rfy)"/>
        <xsl:choose>
            <xsl:when test="string($election/art4.1.5) != ''">
                <xsl:value-of select="$election/art4.1.5"/>
            </xsl:when>
            <xsl:when test="$generatedInRfy = $generatedInRfy and $generatedInRfy &gt; 0">true</xsl:when>
        </xsl:choose>
    </xsl:template>

    <!-- One LTCE block per low-taxed CE inside LowTaxJurisdiction. -->
    <xsl:template name="emit-ltce">
        <xsl:param name="ltceEntity"/>
        <xsl:variable name="ltceTopUpTax" select="round(sum($ltceEntity/topup_tax))"/>
        <xsl:variable name="rawNetGlobeIncome" select="round(sum(key('ngeAdjByEntity', $ltceEntity/entity_unique_id)/net_globe_income))"/>
        <xsl:variable name="ltceNetGlobeIncome">
            <xsl:choose>
                <xsl:when test="$rawNetGlobeIncome &lt; 0">0</xsl:when>
                <xsl:otherwise><xsl:value-of select="$rawNetGlobeIncome"/></xsl:otherwise>
            </xsl:choose>
        </xsl:variable>

        <LTCE>
            <xsl:call-template name="output-tin">
                <xsl:with-param name="entity" select="$ltceEntity"/>
            </xsl:call-template>

            <xsl:call-template name="emit-ltce-iir">
                <xsl:with-param name="ltceEntity" select="$ltceEntity"/>
                <xsl:with-param name="ltceTopUpTax" select="$ltceTopUpTax"/>
                <xsl:with-param name="ltceNetGlobeIncome" select="$ltceNetGlobeIncome"/>
            </xsl:call-template>
        </LTCE>
    </xsl:template>

    <xsl:template name="emit-ltce-iir">
        <xsl:param name="ltceEntity"/>
        <xsl:param name="ltceTopUpTax"/>
        <xsl:param name="ltceNetGlobeIncome"/>
        <xsl:variable name="netGlobeIncome">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$ltceNetGlobeIncome"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="topUpTax">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$ltceTopUpTax"/>
            </xsl:call-template>
        </xsl:variable>
        <IIR>
            <xsl:if test="not($ltceNetGlobeIncome = 0)">
                <NetGlobeIncome><xsl:value-of select="$netGlobeIncome"/></NetGlobeIncome>
            </xsl:if>
            <TopUpTax><xsl:value-of select="$topUpTax"/></TopUpTax>

            <xsl:for-each select="key('allocableSharesBySubsidiary', $ltceEntity/entity_unique_id)">
                <xsl:call-template name="emit-ltce-parent-entity"/>
            </xsl:for-each>
        </IIR>
    </xsl:template>

    <xsl:template name="emit-ltce-parent-entity">
        <xsl:variable name="ownerEntity" select="key('entityByUniqueId', owner_entity_unique_id)"/>

        <ParentEntity>
            <xsl:call-template name="output-tin">
                <xsl:with-param name="entity" select="$ownerEntity"/>
            </xsl:call-template>
            <ResCountryCode>
                <xsl:value-of select="$ownerEntity/jurisdiction"/>
            </ResCountryCode>
            <OtherOwnershipAllocation>
                <xsl:call-template name="emit-int">
                    <xsl:with-param name="value" select="sum(other_ownership_allocation)"/>
                </xsl:call-template>
            </OtherOwnershipAllocation>
            <InclusionRatio>
                <xsl:call-template name="emit-rate-4dp">
                    <xsl:with-param name="value" select="sum(inclusion_ratio)"/>
                </xsl:call-template>
            </InclusionRatio>
            <TopUpTaxShare>
                <xsl:call-template name="emit-int">
                    <xsl:with-param name="value" select="sum(topup_tax_share)"/>
                </xsl:call-template>
            </TopUpTaxShare>
            <IIROffSet>
                <xsl:call-template name="emit-int">
                    <xsl:with-param name="value" select="sum(iir_offset)"/>
                </xsl:call-template>
            </IIROffSet>
            <TopUpTax>
                <xsl:call-template name="emit-int">
                    <xsl:with-param name="value" select="sum(topup_tax)"/>
                </xsl:call-template>
            </TopUpTax>
        </ParentEntity>
    </xsl:template>

    <!-- ____________________ OVERALL COMPUTATION ____________________ -->

    <xsl:template name="output-overall-computation">
        <xsl:param name="shr"/>
        <xsl:param name="tut"/>
        <xsl:param name="jurisdictionCurrency"/>
        <xsl:param name="qdmttJur"/>
        <xsl:param name="qdmttCurrency"/>
        <xsl:param name="forceSubstanceExclusion" select="false()"/>

        <!-- OverallComputation sub-blocks, joined to this subgroup by Subgroup_TUT unique_id. -->
        <xsl:variable name="tutUid" select="$tut/subgroup_unique_id"/>
        <xsl:variable name="overallNge" select="key('overallNgeByTut', $tutUid)"/>
        <xsl:variable name="overallFinalAdj" select="key('overallFinalAdjByTut', $tutUid)"/>
        <xsl:variable name="overallIntShip" select="key('overallIntShipByTut', $tutUid)"/>
        <xsl:variable name="postFiling" select="key('postFilingByTut', $tutUid)"/>
        <xsl:variable name="postFilingDta" select="key('postFilingDtaByTut', $tutUid)"/>
        <xsl:variable name="postFilingCtr" select="key('postFilingCtrByTut', $tutUid)"/>
        <xsl:variable name="ddt" select="key('ddtByTut', $tutUid)"/>
        <xsl:variable name="overallDefAdj" select="key('overallDefAdjByTut', $tutUid)"/>
        <xsl:variable name="deferTaxTransition" select="key('deferTaxTransitionByTut', $tutUid)"/>
        <xsl:variable name="transBlendCfc" select="key('transBlendCfcByTut', $tutUid)"/>
        <xsl:variable name="transBlendCfcJur" select="key('transBlendCfcJurByTut', $tutUid)"/>
        <xsl:variable name="peAlloc" select="key('peAllocByTut', $tutUid)"/>
        <xsl:variable name="fteAlloc" select="key('fteAllocByTut', $tutUid)"/>
        <xsl:variable name="nonArt415" select="key('nonArt415ByTut', $tutUid)"/>
        <xsl:variable name="qdmttCurrElec" select="key('qdmttCurrElecByTut', $tutUid)"/>
        <xsl:variable name="hasGir2025" select="sum($overallNge/GIR2025) != 0"/>

        <xsl:variable name="sumFanil" select="$tut/fanil"/>
        <xsl:variable name="adjFanilTotal" select="$tut/adjusted_fanil"/>
        <xsl:variable name="netGlobeIncomeTotal" select="$tut/net_globe_income_total"/>
        <xsl:variable name="incomeTaxExpense" select="$tut/income_tax_expense"/>
        <xsl:variable name="aggregateCurrentTax" select="$incomeTaxExpense"/>
        <xsl:variable name="adjustedCoveredTaxTotal" select="$tut/adjusted_covered_tax_total"/>

        <xsl:variable name="sumDeferredTaxAdj">
            <xsl:call-template name="agg-deferred-tax-adjustments">
                <xsl:with-param name="src" select="$overallDefAdj"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="sumDeferTaxExpense" select="sum($overallDefAdj/def_tax_amt)"/>
        <xsl:variable name="deferTaxTotal" select="sum($overallDefAdj/defer_tax_total)"/>

        <xsl:variable name="sumRecastHigher" select="sum($overallDefAdj/recast_higher)"/>
        <xsl:variable name="sumRecastLower" select="sum($overallDefAdj/recast_lower)"/>

        <xsl:variable name="payrollMarkup" select="$tut/payroll_markup | $shr/payroll_markup[not($tut/payroll_markup)]"/>
        <xsl:variable name="tangibleMarkup" select="$tut/tangible_markup | $shr/tangible_markup[not($tut/tangible_markup)]"/>
        <xsl:variable name="payrollCostSum" select="$tut/payroll_cost_total"/>
        <xsl:variable name="tangibleAssetValueSum" select="$tut/tangible_asset_total"/>
        <xsl:variable name="substanceExclusionTotal" select="$tut/substance_exclusion_total"/>

        <xsl:variable name="etrRate" select="$tut/etr_rate"/>
        <xsl:variable name="topUpTaxPercentage" select="$tut/top_up_tax_percentage"/>
        <xsl:variable name="excessProfits" select="$tut/excess_profits"/>

        <xsl:variable name="art415AdjustedCoveredTax" select="$tut/additional_tut_art_415_adjusted_covered_tax"/>
        <xsl:variable name="art415GlobeLoss" select="$tut/additional_tut_art_415_globe_loss"/>
        <xsl:variable name="art415ExpectedACT" select="$tut/additional_tut_art_415_expected_act"/>
        <xsl:variable name="art415AdditionalTut" select="$tut/additional_tut_art_415_additional_tut"/>

        <xsl:variable name="topUpTax" select="$tut/top_up_tax"/>

        <OverallComputation>
            <FANIL>
                <xsl:call-template name="emit-int">
                    <xsl:with-param name="value" select="$sumFanil"/>
                </xsl:call-template>
            </FANIL>
            <AdjustedFANIL>
                <xsl:call-template name="emit-int">
                    <xsl:with-param name="value" select="$adjFanilTotal"/>
                </xsl:call-template>
            </AdjustedFANIL>

            <NetGlobeIncome>
                <Total>
                    <xsl:call-template name="emit-int">
                        <xsl:with-param name="value" select="$netGlobeIncomeTotal"/>
                    </xsl:call-template>
                </Total>
                <xsl:call-template name="emit-nge-adjustments">
                    <xsl:with-param name="src" select="$overallNge"/>
                </xsl:call-template>
                <!-- Rule 70060: IntShippingIncome is MANDATORY when an NGE -->
                <!-- adjustment uses GIR2025; otherwise emitted only on data. -->
                <xsl:call-template name="emit-overall-int-shipping">
                    <xsl:with-param name="overallIntShip" select="$overallIntShip"/>
                    <xsl:with-param name="hasGir2025" select="$hasGir2025"/>
                </xsl:call-template>
            </NetGlobeIncome>

            <IncomeTaxExpense>
                <xsl:call-template name="emit-int">
                    <xsl:with-param name="value" select="$incomeTaxExpense"/>
                </xsl:call-template>
            </IncomeTaxExpense>

            <ETRRate>
                <xsl:call-template name="emit-rate-4dp-capped">
                    <xsl:with-param name="value" select="$etrRate"/>
                </xsl:call-template>
            </ETRRate>

            <TopUpTaxPercentage>
                <xsl:call-template name="emit-rate-4dp">
                    <xsl:with-param name="value" select="$topUpTaxPercentage"/>
                </xsl:call-template>
            </TopUpTaxPercentage>

            <xsl:if test="$aggregateCurrentTax or $adjustedCoveredTaxTotal
                          or $postFiling or $postFilingDta or $postFilingCtr
                          or $ddt or $overallDefAdj
                          or $deferTaxTransition or $transBlendCfc or $transBlendCfcJur">
                <AdjustedCoveredTax>
                    <Total>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="$adjustedCoveredTaxTotal"/>
                        </xsl:call-template>
                    </Total>
                    <AggregrateCurrentTax>
                        <xsl:call-template name="emit-int">
                            <xsl:with-param name="value" select="$aggregateCurrentTax"/>
                        </xsl:call-template>
                    </AggregrateCurrentTax>

                    <xsl:call-template name="emit-final-adjusted-tax-adjustments">
                        <xsl:with-param name="src" select="$overallFinalAdj"/>
                    </xsl:call-template>

                    <!-- PostFilingAdjust: rules 70064-70069 tie Total to Σ AmountAttributed. -->
                    <xsl:call-template name="emit-overall-post-filing">
                        <xsl:with-param name="postFiling" select="$postFiling"/>
                        <xsl:with-param name="postFilingDta" select="$postFilingDta"/>
                        <xsl:with-param name="postFilingCtr" select="$postFilingCtr"/>
                    </xsl:call-template>

                    <!-- DeemedDistTax: Art 7.3 deemed-distribution election. -->
                    <!-- Recapture is one row per RFY-1..RFY-4 offset that      -->
                    <!-- carries data; each <Year> is Meta/end minus the offset. -->
                    <xsl:call-template name="emit-overall-ddt">
                        <xsl:with-param name="ddt" select="$ddt"/>
                    </xsl:call-template>

                    <xsl:call-template name="emit-overall-defer-tax-adjust">
                        <xsl:with-param name="sumDeferTaxExpense" select="$sumDeferTaxExpense"/>
                        <xsl:with-param name="deferTaxTotal" select="$deferTaxTotal"/>
                        <xsl:with-param name="sumDeferredTaxAdj" select="$sumDeferredTaxAdj"/>
                        <xsl:with-param name="sumRecastHigher" select="$sumRecastHigher"/>
                        <xsl:with-param name="sumRecastLower" select="$sumRecastLower"/>
                        <xsl:with-param name="overallDefAdj" select="$overallDefAdj"/>
                        <xsl:with-param name="deferTaxTransition" select="$deferTaxTransition"/>
                    </xsl:call-template>

                    <!-- Rule 70076: TransBlendCFC/Total = Σ CFCJur/Allocation/AggAllocTax. -->
                    <xsl:call-template name="emit-overall-trans-blend-cfc">
                        <xsl:with-param name="transBlendCfc" select="$transBlendCfc"/>
                        <xsl:with-param name="transBlendCfcJur" select="$transBlendCfcJur"/>
                    </xsl:call-template>
                </AdjustedCoveredTax>
            </xsl:if>

            <xsl:call-template name="emit-overall-substance-exclusion">
                <xsl:with-param name="substanceExclusionTotal" select="$substanceExclusionTotal"/>
                <xsl:with-param name="forceSubstanceExclusion" select="$forceSubstanceExclusion"/>
                <xsl:with-param name="peAlloc" select="$peAlloc"/>
                <xsl:with-param name="fteAlloc" select="$fteAlloc"/>
                <xsl:with-param name="payrollCostSum" select="$payrollCostSum"/>
                <xsl:with-param name="payrollMarkup" select="$payrollMarkup"/>
                <xsl:with-param name="tangibleAssetValueSum" select="$tangibleAssetValueSum"/>
                <xsl:with-param name="tangibleMarkup" select="$tangibleMarkup"/>
            </xsl:call-template>

            <ExcessProfits>
                <xsl:call-template name="emit-int">
                    <xsl:with-param name="value" select="$excessProfits"/>
                </xsl:call-template>
            </ExcessProfits>

            <xsl:call-template name="emit-overall-additional-topup">
                <xsl:with-param name="tutFields" select="$tut"/>
                <xsl:with-param name="nonArt415" select="$nonArt415"/>
                <xsl:with-param name="art415AdjustedCoveredTax" select="$art415AdjustedCoveredTax"/>
                <xsl:with-param name="art415GlobeLoss" select="$art415GlobeLoss"/>
                <xsl:with-param name="art415ExpectedACT" select="$art415ExpectedACT"/>
                <xsl:with-param name="art415AdditionalTut" select="$art415AdditionalTut"/>
            </xsl:call-template>

            <xsl:call-template name="emit-overall-qdmtt">
                <xsl:with-param name="shr" select="$shr"/>
                <xsl:with-param name="tutFields" select="$tut"/>
                <xsl:with-param name="qdmttJur" select="$qdmttJur"/>
                <xsl:with-param name="qdmttCurrElec" select="$qdmttCurrElec"/>
                <xsl:with-param name="qdmttCurrency" select="$qdmttCurrency"/>
            </xsl:call-template>

            <TopUpTax>
                <xsl:call-template name="emit-int">
                    <xsl:with-param name="value" select="$topUpTax"/>
                </xsl:call-template>
            </TopUpTax>

            <xsl:call-template name="emit-overall-excess-neg-tax">
                <xsl:with-param name="tutFields" select="$tut"/>
            </xsl:call-template>
        </OverallComputation>
    </xsl:template>

    <!-- ____________ OverallComputation sub-block emitters ____________ -->
    <!-- Each receives only the pre-resolved node-sets / scalars it needs -->
    <!-- (no reliance on the context node), so they are position-safe.    -->

    <!-- Rule 70060: IntShippingIncome is MANDATORY when an NGE adjustment -->
    <!-- uses GIR2025; otherwise emitted only when there is data.          -->
    <xsl:template name="emit-overall-int-shipping">
        <xsl:param name="overallIntShip"/>
        <xsl:param name="hasGir2025"/>
        <xsl:variable name="total">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($overallIntShip/int_ship_total)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="totalIntShipIncome">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($overallIntShip/total_int_ship_income)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="fiftyPercentCap">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($overallIntShip/fifty_percent_cap)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="totalQualifiedAncIncome">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($overallIntShip/total_qual_anc_income)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="excessOfCap">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($overallIntShip/excess_of_cap)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:if test="$overallIntShip or $hasGir2025">
            <IntShippingIncome>
                <Total><xsl:value-of select="$total"/></Total>
                <TotalIntShipIncome><xsl:value-of select="$totalIntShipIncome"/></TotalIntShipIncome>
                <FiftyPercentCap><xsl:value-of select="$fiftyPercentCap"/></FiftyPercentCap>
                <TotalQualifiedAncIncome><xsl:value-of select="$totalQualifiedAncIncome"/></TotalQualifiedAncIncome>
                <xsl:if test="$overallIntShip/excess_of_cap and not(sum($overallIntShip/excess_of_cap) = 0)">
                    <ExcessOfCap><xsl:value-of select="$excessOfCap"/></ExcessOfCap>
                </xsl:if>
            </IntShippingIncome>
        </xsl:if>
    </xsl:template>

    <!-- PostFilingAdjust: rules 70064-70069 tie Total to Σ AmountAttributed. -->
    <xsl:template name="emit-overall-post-filing">
        <xsl:param name="postFiling"/>
        <xsl:param name="postFilingDta"/>
        <xsl:param name="postFilingCtr"/>
        <xsl:variable name="total">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($postFiling/defer_tax_asset_total)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="total2">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($postFiling/covered_tax_refund_total)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:if test="$postFiling or $postFilingDta or $postFilingCtr">
            <PostFilingAdjust>
                <DeferTaxAsset>
                    <Total><xsl:value-of select="$total"/></Total>
                    <xsl:for-each select="$postFilingDta">
                        <AmountAttributed>
                            <Year><xsl:value-of select="concat(year, '-01-01')"/></Year>
                            <Amount>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(amount)"/>
                                </xsl:call-template>
                            </Amount>
                        </AmountAttributed>
                    </xsl:for-each>
                </DeferTaxAsset>
                <CoveredTaxRefund>
                    <Total><xsl:value-of select="$total2"/></Total>
                    <xsl:for-each select="$postFilingCtr">
                        <AmountAttributed>
                            <Year><xsl:value-of select="concat(year, '-01-01')"/></Year>
                            <Amount>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(amount)"/>
                                </xsl:call-template>
                            </Amount>
                        </AmountAttributed>
                    </xsl:for-each>
                </CoveredTaxRefund>
            </PostFilingAdjust>
        </xsl:if>
    </xsl:template>

    <!-- DeemedDistTax: Art 7.3 deemed-distribution election. Recapture is -->
    <!-- one row per RFY-1..RFY-4 offset that carries data; each <Year> is -->
    <!-- Meta/end minus the offset.                                        -->
    <xsl:template name="emit-overall-ddt">
        <xsl:param name="ddt"/>
        <xsl:variable name="total">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($ddt/total)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="reduction">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($ddt/reduction)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="incrementalTopUpTax">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($ddt/incremental_top_up_tax)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="ratio">
            <xsl:call-template name="emit-rate-4dp">
                <xsl:with-param name="value" select="$ddt/ratio"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="ddtHasRecapture"
                      select="sum($ddt/*[starts-with(name(), 'rfy_minus_')]) != 0"/>
        <xsl:if test="$ddt">
            <DeemedDistTax>
                <Total><xsl:value-of select="$total"/></Total>
                <xsl:if test="$ddtHasRecapture">
                    <Election>
                        <xsl:call-template name="_ddt_recapture_rec">
                            <xsl:with-param name="src" select="$ddt"/>
                            <xsl:with-param name="offset" select="1"/>
                        </xsl:call-template>
                        <Reduction><xsl:value-of select="$reduction"/></Reduction>
                        <IncrementalTopUpTax><xsl:value-of select="$incrementalTopUpTax"/></IncrementalTopUpTax>
                        <Ratio><xsl:value-of select="$ratio"/></Ratio>
                    </Election>
                </xsl:if>
            </DeemedDistTax>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-overall-defer-tax-adjust">
        <xsl:param name="sumDeferTaxExpense"/>
        <xsl:param name="deferTaxTotal"/>
        <xsl:param name="sumDeferredTaxAdj"/>
        <xsl:param name="sumRecastHigher"/>
        <xsl:param name="sumRecastLower"/>
        <xsl:param name="overallDefAdj"/>
        <xsl:param name="deferTaxTransition"/>
        <xsl:variable name="total">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($overallDefAdj/defer_tax_total)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="defTaxAmt">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$sumDeferTaxExpense"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="befRecastAdjust">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($overallDefAdj/bef_recast_adjust)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="preRecast">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($overallDefAdj/pre_recast)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="higher">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$sumRecastHigher"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="lower">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$sumRecastLower"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:if test="$sumDeferTaxExpense or $deferTaxTotal or $sumRecastHigher or $sumRecastLower">
            <xsl:variable name="diffCarryValue"  select="sum($overallDefAdj/diff_carry_value)"/>
            <xsl:variable name="globeValue"      select="sum($overallDefAdj/globe_value)"/>
            <xsl:variable name="totalAdjust"     select="$sumDeferredTaxAdj"/>
            <DeferTaxAdjustAmt>
                <Total><xsl:value-of select="$total"/></Total>
                <DefTaxAmt><xsl:value-of select="$defTaxAmt"/></DefTaxAmt>
                <DiffCarryValue>
                    <xsl:call-template name="emit-int">
                        <xsl:with-param name="value" select="$diffCarryValue"/>
                    </xsl:call-template>
                </DiffCarryValue>
                <GLoBEValue>
                    <xsl:call-template name="emit-int">
                        <xsl:with-param name="value" select="$globeValue"/>
                    </xsl:call-template>
                </GLoBEValue>
                <BefRecastAdjust><xsl:value-of select="$befRecastAdjust"/></BefRecastAdjust>
                <TotalAdjust>
                    <xsl:call-template name="emit-int">
                        <xsl:with-param name="value" select="$totalAdjust"/>
                    </xsl:call-template>
                </TotalAdjust>
                <PreRecast><xsl:value-of select="$preRecast"/></PreRecast>
                <xsl:if test="not($sumRecastHigher = 0) or not($sumRecastLower = 0)">
                    <Recast>
                        <xsl:if test="not($sumRecastHigher = 0)">
                            <Higher><xsl:value-of select="$higher"/></Higher>
                        </xsl:if>
                        <xsl:if test="not($sumRecastLower = 0)">
                            <Lower><xsl:value-of select="$lower"/></Lower>
                        </xsl:if>
                    </Recast>
                </xsl:if>
                <!-- One <Adjustments> per non-zero GIR2501-GIR2516 column -->
                <!-- (same per-code model as the per-entity deferred-tax    -->
                <!-- adjustment). RecaptureDeferred is an XSD-mandatory      -->
                <!-- child, populated from the shared subgroup-level fields. -->
                <xsl:call-template name="_overall_def_adj_rec">
                    <xsl:with-param name="src" select="$overallDefAdj"/>
                    <xsl:with-param name="i" select="2501"/>
                </xsl:call-template>
                <xsl:for-each select="$deferTaxTransition[string(year) != '']">
                    <Transition>
                        <Year><xsl:value-of select="concat(year, '-01-01')"/></Year>
                        <xsl:if test="dtl_start and not(sum(dtl_start) = 0)">
                            <DeferredTaxLiabilityStart>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(dtl_start)"/>
                                </xsl:call-template>
                            </DeferredTaxLiabilityStart>
                        </xsl:if>
                        <xsl:if test="dtl_recast and not(sum(dtl_recast) = 0)">
                            <DeferredTaxLiabilityRecast>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(dtl_recast)"/>
                                </xsl:call-template>
                            </DeferredTaxLiabilityRecast>
                        </xsl:if>
                        <xsl:if test="dta_total or dta_start or dta_recast or dta_excluded">
                            <DeferredTaxAssets>
                                <Total>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="sum(dta_total)"/>
                                    </xsl:call-template>
                                </Total>
                                <DeferredTaxAssetStart>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="sum(dta_start)"/>
                                    </xsl:call-template>
                                </DeferredTaxAssetStart>
                                <DeferredTaxAssetRecast>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="sum(dta_recast)"/>
                                    </xsl:call-template>
                                </DeferredTaxAssetRecast>
                                <DeferredTaxAssetExcluded>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="sum(dta_excluded)"/>
                                    </xsl:call-template>
                                </DeferredTaxAssetExcluded>
                            </DeferredTaxAssets>
                        </xsl:if>
                        <xsl:if test="disposal_res_country">
                            <Disposal>
                                <ResCountryCode><xsl:value-of select="disposal_res_country"/></ResCountryCode>
                                <NetDTADTL>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="sum(disposal_net_dta_dtl)"/>
                                    </xsl:call-template>
                                </NetDTADTL>
                                <CarryingValue>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="sum(disposal_carrying_value)"/>
                                    </xsl:call-template>
                                </CarryingValue>
                                <TaxPaid>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="sum(disposal_tax_paid)"/>
                                    </xsl:call-template>
                                </TaxPaid>
                                <DTADTL>
                                    <xsl:call-template name="emit-int">
                                        <xsl:with-param name="value" select="sum(disposal_dta_dtl)"/>
                                    </xsl:call-template>
                                </DTADTL>
                            </Disposal>
                        </xsl:if>
                        <xsl:if test="alt_jurisdiction">
                            <AltJurisdiction><xsl:value-of select="alt_jurisdiction"/></AltJurisdiction>
                        </xsl:if>
                    </Transition>
                </xsl:for-each>
            </DeferTaxAdjustAmt>
        </xsl:if>
    </xsl:template>

    <!-- Rule 70076: TransBlendCFC/Total = Σ CFCJur/Allocation/AggAllocTax. -->
    <xsl:template name="emit-overall-trans-blend-cfc">
        <xsl:param name="transBlendCfc"/>
        <xsl:param name="transBlendCfcJur"/>
        <xsl:if test="$transBlendCfc or $transBlendCfcJur">
            <TransBlendCFC>
                <xsl:for-each select="$transBlendCfcJur">
                    <CFCJur>
                        <Jurisdiction><xsl:value-of select="jurisdiction"/></Jurisdiction>
                        <Allocation>
                            <SubGroupTIN><xsl:value-of select="subgroup_tin"/></SubGroupTIN>
                            <AggAllocTax>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(agg_alloc_tax)"/>
                                </xsl:call-template>
                            </AggAllocTax>
                        </Allocation>
                    </CFCJur>
                </xsl:for-each>
                <Total>
                    <xsl:choose>
                        <xsl:when test="$transBlendCfc">
                            <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum($transBlendCfc/total)"/>
                                </xsl:call-template>
                        </xsl:when>
                        <xsl:otherwise>
                            <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum($transBlendCfcJur/agg_alloc_tax)"/>
                                </xsl:call-template>
                        </xsl:otherwise>
                    </xsl:choose>
                </Total>
            </TransBlendCFC>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-overall-substance-exclusion">
        <xsl:param name="substanceExclusionTotal"/>
        <xsl:param name="forceSubstanceExclusion"/>
        <xsl:param name="peAlloc"/>
        <xsl:param name="fteAlloc"/>
        <xsl:param name="payrollCostSum"/>
        <xsl:param name="payrollMarkup"/>
        <xsl:param name="tangibleAssetValueSum"/>
        <xsl:param name="tangibleMarkup"/>
        <xsl:variable name="total">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$substanceExclusionTotal"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="payrollCost">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$payrollCostSum"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="payrollMarkUp">
            <xsl:call-template name="emit-rate-4dp">
                <xsl:with-param name="value" select="$payrollMarkup"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="tangibleAssetValue">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$tangibleAssetValueSum"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="tangibleAssetMarkup">
            <xsl:call-template name="emit-rate-4dp">
                <xsl:with-param name="value" select="$tangibleMarkup"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:if test="(string($substanceExclusionTotal) != '' and $substanceExclusionTotal != 0)
                      or $forceSubstanceExclusion or $peAlloc or $fteAlloc">
            <SubstanceExclusion>
                <Total><xsl:value-of select="$total"/></Total>
                <PayrollCost><xsl:value-of select="$payrollCost"/></PayrollCost>
                <PayrollMarkUp><xsl:value-of select="$payrollMarkUp"/></PayrollMarkUp>
                <TangibleAssetValue><xsl:value-of select="$tangibleAssetValue"/></TangibleAssetValue>
                <TangibleAssetMarkup><xsl:value-of select="$tangibleAssetMarkup"/></TangibleAssetMarkup>
                <xsl:for-each select="$peAlloc">
                    <PEAllocation>
                        <xsl:call-template name="emit-substance-allocation-body"/>
                    </PEAllocation>
                </xsl:for-each>
                <xsl:for-each select="$fteAlloc">
                    <FTEAllocation>
                        <xsl:call-template name="emit-substance-allocation-body"/>
                    </FTEAllocation>
                </xsl:for-each>
            </SubstanceExclusion>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-overall-additional-topup">
        <xsl:param name="tutFields"/>
        <xsl:param name="nonArt415"/>
        <xsl:param name="art415AdjustedCoveredTax"/>
        <xsl:param name="art415GlobeLoss"/>
        <xsl:param name="art415ExpectedACT"/>
        <xsl:param name="art415AdditionalTut"/>
        <xsl:variable name="adjustedCoveredTax">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$art415AdjustedCoveredTax"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="globeLoss">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$art415GlobeLoss"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="expectedAdjustedCoveredTax">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$art415ExpectedACT"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="additionalTopUpTax">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="$art415AdditionalTut"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="hasArt415" select="$tutFields/additional_tut_art_415_globe_loss &lt; 0"/>
        <xsl:if test="$nonArt415 or $hasArt415">
            <AdditionalTopUpTax>
                <xsl:for-each select="$nonArt415">
                    <NONArt4.1.5>
                        <xsl:for-each select="articles[string-length(.) &gt; 0]">
                            <Articles><xsl:value-of select="."/></Articles>
                        </xsl:for-each>
                        <Year><xsl:value-of select="concat(year, '-01-01')"/></Year>
                        <Previous>
                            <NetGlobeIncome>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(previous_net_globe_income)"/>
                                </xsl:call-template>
                            </NetGlobeIncome>
                            <AdjustedCoveredTax>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(previous_adjusted_covered_tax)"/>
                                </xsl:call-template>
                            </AdjustedCoveredTax>
                            <ETRRate>
                                <xsl:call-template name="emit-rate-4dp">
                                    <xsl:with-param name="value" select="previous_etr_rate"/>
                                </xsl:call-template>
                            </ETRRate>
                            <ExcessProfits>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(previous_excess_profits)"/>
                                </xsl:call-template>
                            </ExcessProfits>
                            <TopUpTaxPercentage>
                                <xsl:call-template name="emit-rate-4dp">
                                    <xsl:with-param name="value" select="previous_top_up_tax_percentage"/>
                                </xsl:call-template>
                            </TopUpTaxPercentage>
                            <TopUpTax>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(previous_top_up_tax)"/>
                                </xsl:call-template>
                            </TopUpTax>
                        </Previous>
                        <Recalculated>
                            <NetGlobeIncome>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(recalculated_net_globe_income)"/>
                                </xsl:call-template>
                            </NetGlobeIncome>
                            <AdjustedCoveredTax>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(recalculated_adjusted_covered_tax)"/>
                                </xsl:call-template>
                            </AdjustedCoveredTax>
                            <ETRRate>
                                <xsl:call-template name="emit-rate-4dp">
                                    <xsl:with-param name="value" select="recalculated_etr_rate"/>
                                </xsl:call-template>
                            </ETRRate>
                            <ExcessProfits>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(recalculated_excess_profits)"/>
                                </xsl:call-template>
                            </ExcessProfits>
                            <TopUpTaxPercentage>
                                <xsl:call-template name="emit-rate-4dp">
                                    <xsl:with-param name="value" select="recalculated_top_up_tax_percentage"/>
                                </xsl:call-template>
                            </TopUpTaxPercentage>
                            <TopUpTax>
                                <xsl:call-template name="emit-int">
                                    <xsl:with-param name="value" select="sum(recalculated_top_up_tax)"/>
                                </xsl:call-template>
                            </TopUpTax>
                        </Recalculated>
                        <AdditionalTopUpTax>
                            <xsl:call-template name="emit-int">
                                <xsl:with-param name="value" select="sum(additional_top_up_tax)"/>
                            </xsl:call-template>
                        </AdditionalTopUpTax>
                    </NONArt4.1.5>
                </xsl:for-each>
                <xsl:if test="$hasArt415">
                    <Art4.1.5>
                        <AdjustedCoveredTax><xsl:value-of select="$adjustedCoveredTax"/></AdjustedCoveredTax>
                        <GlobeLoss><xsl:value-of select="$globeLoss"/></GlobeLoss>
                        <ExpectedAdjustedCoveredTax><xsl:value-of select="$expectedAdjustedCoveredTax"/></ExpectedAdjustedCoveredTax>
                        <AdditionalTopUpTax><xsl:value-of select="$additionalTopUpTax"/></AdditionalTopUpTax>
                    </Art4.1.5>
                </xsl:if>
            </AdditionalTopUpTax>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-overall-qdmtt">
        <xsl:param name="shr"/>
        <xsl:param name="tutFields"/>
        <xsl:param name="qdmttJur"/>
        <xsl:param name="qdmttCurrElec"/>
        <xsl:param name="qdmttCurrency"/>
        <xsl:variable name="amount">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($tutFields/qdmtt_amount)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:if test="number($amount) != 0">
            <QDMTT>
                <FAS>
                    <xsl:choose>
                        <xsl:when test="string($qdmttJur/qdmtt_fas) != ''">
                            <xsl:value-of select="$qdmttJur/qdmtt_fas"/>
                        </xsl:when>
                        <xsl:otherwise>Local Accounting Rules</xsl:otherwise>
                    </xsl:choose>
                </FAS>
                <Amount><xsl:value-of select="$amount"/></Amount>
                <xsl:if test="$qdmttJur/qdmtt_min_rate">
                    <MinRate>
                        <xsl:value-of select="$qdmttJur/qdmtt_min_rate"/>
                    </MinRate>
                </xsl:if>
                <xsl:if test="$qdmttJur/qdmtt_basis_for_blending">
                    <BasisforBlending>
                        <xsl:value-of select="$qdmttJur/qdmtt_basis_for_blending"/>
                    </BasisforBlending>
                </xsl:if>
                <SBIEAvailable>
                    <xsl:choose>
                        <xsl:when test="$qdmttJur/qdmtt_sbie_available = 'false'">false</xsl:when>
                        <xsl:otherwise>true</xsl:otherwise>
                    </xsl:choose>
                </SBIEAvailable>
                <DeMinAvailable>
                    <xsl:choose>
                        <xsl:when test="$qdmttJur/qdmtt_demin_available = 'false'">false</xsl:when>
                        <xsl:otherwise>true</xsl:otherwise>
                    </xsl:choose>
                </DeMinAvailable>
                <Currency>
                    <xsl:choose>
                        <xsl:when test="string($qdmttCurrency) != ''">
                            <xsl:value-of select="$qdmttCurrency"/>
                        </xsl:when>
                        <xsl:otherwise>
                            <xsl:value-of select="/gir/Meta/currency"/>
                        </xsl:otherwise>
                    </xsl:choose>
                </Currency>
                <xsl:if test="$qdmttCurrElec">
                    <CurrencyElection>
                        <Status>
                            <xsl:choose>
                                <xsl:when test="$qdmttCurrElec/status = 'true'">true</xsl:when>
                                <xsl:otherwise>false</xsl:otherwise>
                            </xsl:choose>
                        </Status>
                        <ElectionYear><xsl:value-of select="$qdmttCurrElec/election_year"/></ElectionYear>
                        <xsl:if test="string($qdmttCurrElec/revocation_year) != '' and not($qdmttCurrElec/status = 'true')">
                            <RevocationYear><xsl:value-of select="$qdmttCurrElec/revocation_year"/></RevocationYear>
                        </xsl:if>
                        <Currency><xsl:value-of select="$qdmttCurrElec/currency"/></Currency>
                    </CurrencyElection>
                </xsl:if>
            </QDMTT>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-overall-excess-neg-tax">
        <xsl:param name="tutFields"/>
        <xsl:variable name="priorYearBalance">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($tutFields/excess_neg_tax_prior_year_balance)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="generatedInRFY">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($tutFields/excess_neg_tax_generated_in_rfy)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="utilizedInRFY">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($tutFields/excess_neg_tax_utilized_in_rfy)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="remaining">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum($tutFields/excess_neg_tax_remaining)"/>
            </xsl:call-template>
        </xsl:variable>
        <ExcessNegTaxExpense>
            <PriorYearBalance><xsl:value-of select="$priorYearBalance"/></PriorYearBalance>
            <GeneratedInRFY><xsl:value-of select="$generatedInRFY"/></GeneratedInRFY>
            <UtilizedInRFY><xsl:value-of select="$utilizedInRFY"/></UtilizedInRFY>
            <Remaining><xsl:value-of select="$remaining"/></Remaining>
        </ExcessNegTaxExpense>
    </xsl:template>

    <!-- Shared body for SubstanceExclusion/PEAllocation and /FTEAllocation rows. -->
    <!-- Context node is one allocation row. JurOfOwners is an XSD choice keyed   -->
    <!-- by jur_kind: ResCountryCode | UPE (bool) | NotApplicable (bool).         -->
    <xsl:template name="emit-substance-allocation-body">
        <xsl:variable name="total">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum(payroll_cost_total)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="allocation">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum(payroll_cost_allocation)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="total2">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum(tangible_asset_total)"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="allocation2">
            <xsl:call-template name="emit-int">
                <xsl:with-param name="value" select="sum(tangible_asset_allocation)"/>
            </xsl:call-template>
        </xsl:variable>
        <JurOfOwners>
            <xsl:choose>
                <xsl:when test="jur_kind = 'UPE'">
                    <UPE>true</UPE>
                </xsl:when>
                <xsl:when test="jur_kind = 'NotApplicable'">
                    <NotApplicable>true</NotApplicable>
                </xsl:when>
                <xsl:otherwise>
                    <ResCountryCode><xsl:value-of select="res_country_code"/></ResCountryCode>
                </xsl:otherwise>
            </xsl:choose>
        </JurOfOwners>
        <PayrollCost>
            <Total><xsl:value-of select="$total"/></Total>
            <Allocation><xsl:value-of select="$allocation"/></Allocation>
        </PayrollCost>
        <TangibleAssetValue>
            <Total><xsl:value-of select="$total2"/></Total>
            <Allocation><xsl:value-of select="$allocation2"/></Allocation>
        </TangibleAssetValue>
    </xsl:template>

    <!-- ____________________ RANGE CALCULATION TEMPLATES ____________________ -->

    <xsl:template name="calculate-etr-range">
        <xsl:param name="etr"/>
        <xsl:choose>
            <xsl:when test="$etr &lt; 0.025">GIR1301</xsl:when>
            <xsl:when test="$etr &lt; 0.05">GIR1302</xsl:when>
            <xsl:when test="$etr &lt; 0.075">GIR1303</xsl:when>
            <xsl:when test="$etr &lt; 0.10">GIR1304</xsl:when>
            <xsl:when test="$etr &lt; 0.125">GIR1305</xsl:when>
            <xsl:when test="$etr &lt; 0.15">GIR1306</xsl:when>
            <xsl:when test="$etr &lt; 0.175">GIR1307</xsl:when>
            <xsl:when test="$etr &lt; 0.20">GIR1308</xsl:when>
            <xsl:when test="$etr &lt; 0.225">GIR1309</xsl:when>
            <xsl:when test="$etr &lt; 0.25">GIR1310</xsl:when>
            <xsl:when test="$etr &lt; 0.275">GIR1311</xsl:when>
            <xsl:when test="$etr &lt; 0.30">GIR1312</xsl:when>
            <xsl:otherwise>GIR1313</xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="calculate-qdmtt-range">
        <xsl:param name="amount"/>
        <xsl:choose>
            <xsl:when test="not($amount) or $amount = 0">GIR1401</xsl:when>
            <xsl:when test="$amount &lt; 1000000">GIR1402</xsl:when>
            <xsl:when test="$amount &lt; 5000000">GIR1403</xsl:when>
            <xsl:when test="$amount &lt; 25000000">GIR1404</xsl:when>
            <xsl:when test="$amount &lt; 50000000">GIR1405</xsl:when>
            <xsl:when test="$amount &lt; 75000000">GIR1406</xsl:when>
            <xsl:when test="$amount &lt; 100000000">GIR1407</xsl:when>
            <xsl:when test="$amount &lt; 250000000">GIR1408</xsl:when>
            <xsl:otherwise>GIR1409</xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="calculate-globe-tut-range">
        <xsl:param name="amount"/>
        <xsl:choose>
            <xsl:when test="not($amount) or $amount = 0">GIR1501</xsl:when>
            <xsl:when test="$amount &lt; 1000000">GIR1502</xsl:when>
            <xsl:when test="$amount &lt; 5000000">GIR1503</xsl:when>
            <xsl:when test="$amount &lt; 25000000">GIR1504</xsl:when>
            <xsl:when test="$amount &lt; 50000000">GIR1505</xsl:when>
            <xsl:when test="$amount &lt; 75000000">GIR1506</xsl:when>
            <xsl:when test="$amount &lt; 100000000">GIR1507</xsl:when>
            <xsl:when test="$amount &lt; 250000000">GIR1508</xsl:when>
            <xsl:otherwise>GIR1509</xsl:otherwise>
        </xsl:choose>
    </xsl:template>
</xsl:stylesheet>
