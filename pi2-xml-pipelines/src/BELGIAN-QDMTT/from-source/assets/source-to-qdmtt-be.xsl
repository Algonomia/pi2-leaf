<?xml version="1.0" encoding="UTF-8"?>
<!--
________________________________________________________________________________
    BELGIAN QDMTT DECLARATION FORMAT TRANSFORMATION

    Transforms the flat QDMTT_BE source XML (3-level structure) into the
    Belgian domestic top-up tax return (Declaration_Pillar2, urn:oecd:ties:qdmtt:v1,
    XSD v1.0.3, assessment years 2024 and 2025).

SOURCE XML STRUCTURE (3 levels only):
________________________________________________________________________________

/qdmtt_be                                   [ROOT]
    |
    +.. /Meta                               [SEGMENTATION: single record]
    |       /start                        xsd:date   (fiscal year start)
    |       /end                          xsd:date   (fiscal year end)
    |       /currency                     iso:currencyCode (main = presentation currency)
    |       /exchange_rate                decimal, units of /currency per 1 EUR (1 when EUR)
    |       /timestamp                    xsd:dateTime
    |       /is_for_tests                 boolean (the return has no test indicator)
    |
    +.. /General                            [SEGMENTATION: single record]
    |       /mne_name                     string
    |       /pillar2_group_number         string (10 digits, Belgian Pillar 2 group number)
    |       /declarant_entity_unique_id   -> Entity
    |       /declarant_address_{street,building,suite,floor,district,pob,
    |                           post_code,city,country_subentity,country}
    |       /declarant_iban, /declarant_bic
    |       /gross_insufficient_prepayment_increase                  EUR
    |       /prepayment_q{1..4}_reduction, /corp_tax_surplus_q{1..4}_reduction   EUR
    |       /total_qdmtt_subgroups                                   EUR (7.1.1)
    |       /prepayment_q{1..4}_base, /corp_tax_surplus_q{1..4}_base             EUR (7.2.3-7.2.10)
    |       /net_insufficient_prepayment_increase                    EUR (7.2.11)
    |       /total_qdmtt_due, /total_pillar2_prepayments             EUR (7.3.1, 7.3.2)
    |       /final_qdmtt_payable_receivable                          EUR (7.3.3)
    |       /contact_last_name, /contact_first_name, /contact_function
    |       /contact_address_{street,building,suite,floor,district,pob,
    |                         post_code,city,country_subentity,country}
    |       /contact_phone_country_code, /contact_phone, /contact_email
    |       /exclude_substance_exclusion_total boolean (5.3.1.b left empty under GIR1205)
    |
    +.. /Entity                             [SEGMENTATION: by entity_unique_id]
    |       /entity_unique_id, /name, /jurisdiction
    |       /tin, /tin_issued_by, /tin_type (GIR3001-GIR3004)
    |       /ownership_type (GIR801-GIR806)
    |       /is_upe, /is_excluded_entity
    |       /excluded_upe_status (GIR601-GIR606), /excluded_entity_type (GIR1001-GIR1008)
    |       /globe_status (GIR301-GIR318, repeatable)
    |       /art_10_3_5                   jurisdiction
    |       /subgroup_unique_id           -> Subgroup_TUT
    |       /qdmtt_be_be_tin              string (Belgian identification number when /tin holds another one:
    |                                     used for Belgian entities and as box 2.1.1.4 of a foreign UPE)
    |
    +.. /Jurisdiction                       [SEGMENTATION: by name]
    |       /name
    |       /art3.2.6, /art4.1.5, /art4.6.1, /art5.3.1
    |       /art3.2.2{,_election_year,_revocation_year}
    |       /art3.2.5{,_election_year,_revocation_year}
    |       /art3.2.8{,_election_year,_revocation_year}
    |       /art4.5{,_election_year,_revocation_year}
    |       /art3.2.1.c{,_election_year,_revocation_year,
    |                   _qual_owner_intent_balance,_additions,_reductions,_outstanding_balance}
    |       /qdmtt_be_art13p7_included_gain_loss
    |
    +.. /Ownership                          [SEGMENTATION: by owned_unique_id + owner_unique_id]
    |       /owned_unique_id, /owner_unique_id
    |       /percentage                   fraction 0..1
    |
    +.. /Subgroup_TUT                       [SEGMENTATION: by subgroup_unique_id]
    |       /subgroup_unique_id, /shr_unique_id, /tut_parent_entity_unique_id, /jurisdiction
    |       /etr_type_of_subgroup (GIR1601-GIR1609)
    |       /fanil, /net_globe_income_total, /adjusted_covered_tax_total
    |       /substance_exclusion_total, /excess_profits
    |       /qdmtt_be_omit_section_5_4    boolean
    |       /qdmtt_be_current_tax_expense
    |       /qdmtt_be_art19_paragraph_1, _3, _4, _5
    |       /qdmtt_be_domestic_withholding_tax
    |       /qdmtt_be_art19_net_of_withholding
    |       /qdmtt_be_domestic_adjusted_covered_tax
    |       /qdmtt_be_domestic_rate       fraction, may be negative
    |       /qdmtt_be_top_up_tax_percentage   fraction
    |       /qdmtt_be_additional_top_up_tax
    |       /qdmtt_be_qdmtt_amount
    |
    +.. /SHR                                [SEGMENTATION: by shr_unique_id]
    |       /shr_unique_id
    |       /safe_harbour_code (GIR1201-GIR1209, repeatable)
    |
    +.. /ElectionScalars                    [SEG: entity_unique_id]
    |       /entity_unique_id
    |       /election_simpl_calculations, /election_art_3_2_1
    |       /election_art_1_5_3_{status,election_year,revocation_year}
    |       /election_art_3_2_1b_{status,election_year,revocation_year}
    |       /election_art_3_2_1c_{status,election_year,revocation_year}
    |       /election_art_4_4_7_{status,election_year,revocation_year}
    |       /election_art_4_5_6_{status,election_year,revocation_year}
    +.. /ElectionArt634                     [SEG: entity_unique_id + fy_trigger_event]
    |       /entity_unique_id, /fy_trigger_event
    |       /inclusion_kind (Art6.3.4.c.i|Art6.3.4.c.ii), /inclusion_value
    +.. /ElectionArt75                      [SEG: entity_unique_id + election_year]
    |       /entity_unique_id, /status, /election_year, /revocation_year
    +.. /ElectionArt75Owner                 [SEG: entity_unique_id + election_year + ce_owner_entity_unique_id]
    |       /entity_unique_id, /election_year, /ce_owner_entity_unique_id
    +.. /ElectionArt76                      [SEG: entity_unique_id + election_year + investment_entity_unique_id]
    |       /entity_unique_id, /status, /election_year, /revocation_year
    |       /actual_deemed_dist, /local_creditable_tax_gross
    |       /share_of_undist_net_globe_inc, /investment_entity_unique_id
    |
    +.. /QdmttBePrepayment                  [SEG: entity_unique_id]          EUR
    |       /entity_unique_id, /iban, /bic, /q1, /q2, /q3, /q4
    +.. /QdmttBeCorpTaxSurplus              [SEG: entity_unique_id]          EUR
    |       /entity_unique_id, /q1, /q2, /q3, /q4
    +.. /QdmttBeSuccession                  [SEG: dissolved_entity_unique_id + successor_entity_unique_id]
            /dissolved_entity_unique_id, /successor_entity_unique_id

    Amounts are written with 2 decimals, fractions of the "percentage" type with
    4 decimals and fractions of the "percentage2" type with 6 decimals.
________________________________________________________________________________
-->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns="urn:oecd:ties:qdmtt:v1">

    <xsl:output method="xml" indent="yes" encoding="UTF-8" version="1.0" omit-xml-declaration="no"/>

    <!-- ____________________ KEYS FOR LOOKUPS ____________________ -->

    <xsl:key name="entityByUniqueId" match="/qdmtt_be/Entity" use="entity_unique_id"/>
    <xsl:key name="jurisdictionByName" match="/qdmtt_be/Jurisdiction" use="name"/>
    <xsl:key name="tutByUniqueId" match="/qdmtt_be/Subgroup_TUT" use="subgroup_unique_id"/>
    <xsl:key name="shrByUniqueId" match="/qdmtt_be/SHR" use="shr_unique_id"/>
    <xsl:key name="ownershipByOwned" match="/qdmtt_be/Ownership" use="owned_unique_id"/>
    <xsl:key name="electionScalarsByEntity" match="/qdmtt_be/ElectionScalars" use="entity_unique_id"/>
    <xsl:key name="electionA634ByEntity" match="/qdmtt_be/ElectionArt634" use="entity_unique_id"/>
    <xsl:key name="electionA75ByEntity" match="/qdmtt_be/ElectionArt75" use="entity_unique_id"/>
    <xsl:key name="electionA75OwnerByEntityYear" match="/qdmtt_be/ElectionArt75Owner" use="concat(entity_unique_id, '|', election_year)"/>
    <xsl:key name="electionA76ByEntity" match="/qdmtt_be/ElectionArt76" use="entity_unique_id"/>

    <!-- ____________________ GLOBAL VARIABLES ____________________ -->

    <xsl:variable name="meta" select="/qdmtt_be/Meta"/>
    <xsl:variable name="general" select="/qdmtt_be/General"/>
    <xsl:variable name="isEuro" select="$meta/currency = 'EUR'"/>
    <xsl:variable name="exchangeRate" select="number($meta/exchange_rate)"/>
    <xsl:variable name="fiscalYearEndYear" select="number(substring($meta/end, 1, 4))"/>
    <xsl:variable name="belgianJurisdiction" select="key('jurisdictionByName', 'BE')"/>
    <xsl:variable name="belgianSubgroups" select="/qdmtt_be/Subgroup_TUT[jurisdiction = 'BE']"/>
    <xsl:variable name="dissolvedEntityIds" select="/qdmtt_be/QdmttBeSuccession/dissolved_entity_unique_id"/>

    <!-- Note p.10: the taxpayers of section 1.1 are derived. Every Belgian entity of the
         group, UPE included, except excluded entities and non-group members (GIR318). -->
    <xsl:variable name="belgianTaxpayers" select="/qdmtt_be/Entity[
            jurisdiction = 'BE'
            and not(is_excluded_entity = 'true')
            and not(globe_status = 'GIR318')]"/>
    <xsl:variable name="belgianConstituentEntities" select="$belgianTaxpayers[not(is_upe = 'true')]"/>

    <!-- ____________________ MAIN TEMPLATE ____________________ -->

    <xsl:template match="/">
        <Declaration_Pillar2>
            <xsl:call-template name="emit-message-spec"/>
            <QdmttBody>
                <xsl:call-template name="emit-identification"/>
                <xsl:call-template name="emit-group-structure"/>
                <xsl:for-each select="$belgianSubgroups">
                    <xsl:call-template name="emit-subgroup"/>
                </xsl:for-each>
                <xsl:call-template name="emit-prepayments"/>
                <xsl:call-template name="emit-computation-module"/>
                <xsl:call-template name="emit-point-of-contact"/>
            </QdmttBody>
        </Declaration_Pillar2>
    </xsl:template>

    <!-- ____________________ MESSAGE SPEC ____________________ -->

    <xsl:template name="emit-message-spec">
        <xsl:variable name="timestamp" select="string($meta/timestamp)"/>
        <MessageSpec>
            <MessageType>QDMTT</MessageType>
            <!-- QB001, QB003, QB095, QB096: <box 1.3.1.2>-<year of ReportingPeriod>-<timestamp as YYYYMMDDHHMM>. -->
            <MessageRefId>
                <xsl:value-of select="concat(
                    normalize-space($general/pillar2_group_number), '-',
                    substring($meta/end, 1, 4), '-',
                    substring($timestamp, 1, 4), substring($timestamp, 6, 2), substring($timestamp, 9, 2),
                    substring($timestamp, 12, 2), substring($timestamp, 15, 2))"/>
            </MessageRefId>
            <MessageTypeIndic>QDMTT101</MessageTypeIndic>
            <!-- ReportingPeriod is the fiscal year end (GIR convention). -->
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'ReportingPeriod'"/>
                <xsl:with-param name="value" select="$meta/end"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Timestamp'"/>
                <xsl:with-param name="value" select="$timestamp"/>
            </xsl:call-template>
        </MessageSpec>
    </xsl:template>

    <!-- ____________________ SECTION 1 - IDENTIFICATION ____________________ -->

    <xsl:template name="emit-identification">
        <Identification>
            <!-- Note p.10-12, QB005: a dissolved entity is not listed on its own; its successor is
                 listed once per dissolved entity with the dissolved BCE number in box 1.1.4, and once more on
                 its own when it is itself a taxpayer. -->
            <xsl:for-each select="$belgianTaxpayers[not(entity_unique_id = $dissolvedEntityIds)]">
                <TaxLiableBeEntities>
                    <xsl:call-template name="emit-taxpayer-identity">
                        <xsl:with-param name="entity" select="."/>
                    </xsl:call-template>
                </TaxLiableBeEntities>
            </xsl:for-each>
            <xsl:for-each select="/qdmtt_be/QdmttBeSuccession">
                <TaxLiableBeEntities>
                    <xsl:call-template name="emit-taxpayer-identity">
                        <xsl:with-param name="entity" select="key('entityByUniqueId', successor_entity_unique_id)"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-be-tin">
                        <xsl:with-param name="name" select="'TaxLiableBeEntitiesDisWithoutLiqTin'"/>
                        <xsl:with-param name="entity" select="key('entityByUniqueId', dissolved_entity_unique_id)"/>
                    </xsl:call-template>
                </TaxLiableBeEntities>
            </xsl:for-each>

            <!-- The declarant of section 1.2 is the entity referenced by General/declarant_entity_unique_id. -->
            <xsl:variable name="declarant" select="key('entityByUniqueId', $general/declarant_entity_unique_id)"/>
            <EntityBe>
                <xsl:call-template name="emit-text">
                    <xsl:with-param name="name" select="'EntityBeName'"/>
                    <xsl:with-param name="value" select="$declarant/name"/>
                </xsl:call-template>
                <xsl:call-template name="emit-be-tin">
                    <xsl:with-param name="name" select="'EntityBeTin'"/>
                    <xsl:with-param name="entity" select="$declarant"/>
                </xsl:call-template>
                <xsl:call-template name="emit-address">
                    <xsl:with-param name="name" select="'EntityBeAddress'"/>
                    <xsl:with-param name="prefix" select="'declarant_address_'"/>
                </xsl:call-template>
                <xsl:call-template name="emit-bank-information">
                    <xsl:with-param name="name" select="'EntityBeBankInformation'"/>
                    <xsl:with-param name="iban" select="$general/declarant_iban"/>
                    <xsl:with-param name="bic" select="$general/declarant_bic"/>
                </xsl:call-template>
            </EntityBe>

            <MneGroup>
                <xsl:call-template name="emit-text">
                    <xsl:with-param name="name" select="'MneGroupName'"/>
                    <xsl:with-param name="value" select="$general/mne_name"/>
                </xsl:call-template>
                <xsl:call-template name="emit-text">
                    <xsl:with-param name="name" select="'MnePillar2IdentificationNumber'"/>
                    <xsl:with-param name="value" select="$general/pillar2_group_number"/>
                </xsl:call-template>
                <xsl:call-template name="emit-text">
                    <xsl:with-param name="name" select="'MneStartFiscalYear'"/>
                    <xsl:with-param name="value" select="$meta/start"/>
                </xsl:call-template>
                <xsl:call-template name="emit-text">
                    <xsl:with-param name="name" select="'MneEndFiscalYear'"/>
                    <xsl:with-param name="value" select="$meta/end"/>
                </xsl:call-template>
            </MneGroup>

            <CFS>
                <!-- Boxes 1.3.2.1-1.3.2.2 (QB011, QB088): the euro branch carries no rate; otherwise the rate
                     (presentation currency per 1 EUR) is written unrounded, as published by the ECB. -->
                <xsl:choose>
                    <xsl:when test="$isEuro">
                        <CfsCurrencyEuro>
                            <CfsCurrency>EUR</CfsCurrency>
                        </CfsCurrencyEuro>
                    </xsl:when>
                    <xsl:otherwise>
                        <CfsCurrencyNotEuro>
                            <xsl:call-template name="emit-text">
                                <xsl:with-param name="name" select="'CfsCurrency'"/>
                                <xsl:with-param name="value" select="$meta/currency"/>
                            </xsl:call-template>
                            <xsl:call-template name="emit-text">
                                <xsl:with-param name="name" select="'CfsExchangeRate'"/>
                                <xsl:with-param name="value" select="$meta/exchange_rate"/>
                            </xsl:call-template>
                        </CfsCurrencyNotEuro>
                    </xsl:otherwise>
                </xsl:choose>
            </CFS>
        </Identification>
    </xsl:template>

    <xsl:template name="emit-taxpayer-identity">
        <xsl:param name="entity"/>
        <xsl:call-template name="emit-be-tin">
            <xsl:with-param name="name" select="'TaxLiableBeEntitiesTin'"/>
            <xsl:with-param name="entity" select="$entity"/>
        </xsl:call-template>
        <xsl:call-template name="emit-legal-name">
            <xsl:with-param name="name" select="'TaxLiableBeEntitiesName'"/>
            <xsl:with-param name="entity" select="$entity"/>
        </xsl:call-template>
        <xsl:if test="$entity">
            <!-- Box 1.1.3 (note p.11): a permanent establishment is an entity with GloBE status GIR305. -->
            <TaxLiableBeEntitiesPermanentEstablishment>
                <xsl:value-of select="boolean($entity/globe_status = 'GIR305')"/>
            </TaxLiableBeEntitiesPermanentEstablishment>
        </xsl:if>
    </xsl:template>

    <!-- ____________________ SECTION 2 - GROUP STRUCTURE ____________________ -->

    <xsl:template name="emit-group-structure">
        <GroupStructure>
            <xsl:for-each select="/qdmtt_be/Entity[is_upe = 'true']">
                <xsl:call-template name="emit-upe"/>
            </xsl:for-each>
            <xsl:for-each select="$belgianConstituentEntities">
                <xsl:call-template name="emit-belgian-entity"/>
            </xsl:for-each>
            <xsl:for-each select="/qdmtt_be/Entity[jurisdiction = 'BE' and is_excluded_entity = 'true' and not(is_upe = 'true')]">
                <xsl:call-template name="emit-belgian-excluded-entity"/>
            </xsl:for-each>
        </GroupStructure>
    </xsl:template>

    <!-- One Upe entry. Context node is the UPE Entity. -->
    <xsl:template name="emit-upe">
        <Upe>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Jurisdiction'"/>
                <xsl:with-param name="value" select="jurisdiction"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Name'"/>
                <xsl:with-param name="value" select="name"/>
            </xsl:call-template>
            <xsl:call-template name="emit-tin">
                <xsl:with-param name="name" select="'Tin'"/>
                <xsl:with-param name="entity" select="."/>
            </xsl:call-template>
            <!-- Box 2.1.1.4 (QB016): a Belgian UPE already carries its Belgian number in box 2.1.1.3. -->
            <xsl:if test="not(jurisdiction = 'BE')">
                <xsl:call-template name="emit-text">
                    <xsl:with-param name="name" select="'TinBe'"/>
                    <xsl:with-param name="value" select="qdmtt_be_be_tin"/>
                </xsl:call-template>
            </xsl:if>
            <xsl:for-each select="globe_status[normalize-space(.) != '']">
                <GlobeStatus><xsl:value-of select="."/></GlobeStatus>
            </xsl:for-each>
            <!-- Box 2.1.1.5 (QB015): an excluded UPE carries GIR316 even when its GloBE status omits it. -->
            <xsl:if test="is_excluded_entity = 'true' and not(globe_status = 'GIR316')">
                <GlobeStatus>GIR316</GlobeStatus>
            </xsl:if>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'ExcludedEntity'"/>
                <xsl:with-param name="value" select="excluded_upe_status"/>
            </xsl:call-template>
            <!-- Box 2.1.1.7 reuses the GIR Art. 10.3.5 jurisdiction. -->
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Art4Paragraph6Jurisdiction'"/>
                <xsl:with-param name="value" select="art_10_3_5"/>
            </xsl:call-template>
        </Upe>
    </xsl:template>

    <!-- One EntitiesBe entry. Context node is the Belgian constituent Entity. -->
    <xsl:template name="emit-belgian-entity">
        <EntitiesBe>
            <Jurisdiction>BE</Jurisdiction>
            <xsl:call-template name="emit-legal-name">
                <xsl:with-param name="name" select="'Name'"/>
                <xsl:with-param name="entity" select="."/>
            </xsl:call-template>
            <xsl:call-template name="emit-be-tin">
                <xsl:with-param name="name" select="'Tin'"/>
                <xsl:with-param name="entity" select="."/>
            </xsl:call-template>
            <xsl:call-template name="emit-main-entity-tin"/>
            <xsl:for-each select="globe_status[normalize-space(.) != '']">
                <GlobeStatus><xsl:value-of select="."/></GlobeStatus>
            </xsl:for-each>
            <xsl:call-template name="emit-subgroup-id">
                <xsl:with-param name="name" select="'SubGroup'"/>
                <xsl:with-param name="tut" select="key('tutByUniqueId', subgroup_unique_id)"/>
            </xsl:call-template>
            <xsl:call-template name="emit-ownerships"/>
        </EntitiesBe>
    </xsl:template>

    <!-- One ExcludedEntitiesBe entry. Context node is the Belgian excluded Entity. -->
    <xsl:template name="emit-belgian-excluded-entity">
        <ExcludedEntitiesBe>
            <Jurisdiction>BE</Jurisdiction>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Name'"/>
                <xsl:with-param name="value" select="name"/>
            </xsl:call-template>
            <xsl:call-template name="emit-be-tin">
                <xsl:with-param name="name" select="'Tin'"/>
                <xsl:with-param name="entity" select="."/>
            </xsl:call-template>
            <xsl:call-template name="emit-main-entity-tin"/>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'ExcludedEntityType'"/>
                <xsl:with-param name="value" select="excluded_entity_type"/>
            </xsl:call-template>
        </ExcludedEntitiesBe>
    </xsl:template>

    <!-- Note p.10 (box 1.1.2) and p.17 (box 2.1.2.2): a permanent establishment (GIR305) is named after its main
         entity, resolved as in the main-entity template; nothing is written when no main entity is found. -->
    <xsl:template name="emit-legal-name">
        <xsl:param name="name"/>
        <xsl:param name="entity"/>
        <xsl:choose>
            <xsl:when test="$entity/globe_status = 'GIR305'">
                <xsl:for-each select="key('ownershipByOwned', $entity/entity_unique_id)">
                    <xsl:call-template name="emit-text">
                        <xsl:with-param name="name" select="$name"/>
                        <xsl:with-param name="value" select="key('entityByUniqueId', owner_unique_id)/name"/>
                    </xsl:call-template>
                </xsl:for-each>
            </xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="emit-text">
                    <xsl:with-param name="name" select="$name"/>
                    <xsl:with-param name="value" select="$entity/name"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- Boxes 2.1.2.4 / 2.1.3.4, QB021, QB032: the main entity of a permanent establishment
         (GIR305) is its owner in Ownership. Context node is the Entity. -->
    <xsl:template name="emit-main-entity-tin">
        <xsl:if test="globe_status = 'GIR305'">
            <xsl:for-each select="key('ownershipByOwned', entity_unique_id)">
                <xsl:variable name="mainEntity" select="key('entityByUniqueId', owner_unique_id)"/>
                <xsl:if test="$mainEntity">
                    <xsl:call-template name="emit-tin">
                        <xsl:with-param name="name" select="'TinMainEntityJurisdiction'"/>
                        <xsl:with-param name="entity" select="$mainEntity"/>
                    </xsl:call-template>
                </xsl:if>
            </xsl:for-each>
        </xsl:if>
    </xsl:template>

    <!-- Boxes 2.1.2.7-2.1.2.9. Context node is the owned Entity. -->
    <xsl:template name="emit-ownerships">
        <xsl:variable name="holdings" select="key('ownershipByOwned', entity_unique_id)[percentage and number(percentage) != 0]"/>
        <xsl:for-each select="$holdings">
            <xsl:variable name="owner" select="key('entityByUniqueId', owner_unique_id)"/>
            <xsl:if test="$owner and not($owner/ownership_type = 'GIR805' or $owner/ownership_type = 'GIR806')">
                <Ownership>
                    <xsl:call-template name="emit-text">
                        <xsl:with-param name="name" select="'Type'"/>
                        <xsl:with-param name="value" select="$owner/ownership_type"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-tin">
                        <xsl:with-param name="name" select="'Tin'"/>
                        <xsl:with-param name="entity" select="$owner"/>
                    </xsl:call-template>
                    <OwnershipInterest>
                        <xsl:call-template name="format-percentage">
                            <xsl:with-param name="value" select="percentage"/>
                        </xsl:call-template>
                    </OwnershipInterest>
                </Ownership>
            </xsl:if>
        </xsl:for-each>
        <!-- Note p.18 (boxes 2.1.2.7-2.1.2.8, QB025, QB027): holdings of excluded entities and of non-group
             entities are aggregated into one line each, with a bare NOTIN. Owners absent from Entity are
             non-group entities. -->
        <xsl:call-template name="emit-aggregated-ownership">
            <xsl:with-param name="type" select="'GIR805'"/>
            <xsl:with-param name="holdings" select="$holdings[key('entityByUniqueId', owner_unique_id)/ownership_type = 'GIR805']"/>
        </xsl:call-template>
        <xsl:call-template name="emit-aggregated-ownership">
            <xsl:with-param name="type" select="'GIR806'"/>
            <xsl:with-param name="holdings" select="$holdings[
                    not(key('entityByUniqueId', owner_unique_id))
                    or key('entityByUniqueId', owner_unique_id)/ownership_type = 'GIR806']"/>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="emit-aggregated-ownership">
        <xsl:param name="type"/>
        <xsl:param name="holdings"/>
        <xsl:if test="$holdings">
            <Ownership>
                <Type><xsl:value-of select="$type"/></Type>
                <Tin>NOTIN</Tin>
                <OwnershipInterest>
                    <xsl:call-template name="format-percentage">
                        <xsl:with-param name="value" select="sum($holdings/percentage)"/>
                    </xsl:call-template>
                </OwnershipInterest>
            </Ownership>
        </xsl:if>
    </xsl:template>

    <!-- ____________________ SECTIONS 3-5 - ONE SUBGROUP PER BELGIAN Subgroup_TUT ____________________ -->

    <!-- Context node is the Belgian Subgroup_TUT. -->
    <xsl:template name="emit-subgroup">
        <xsl:variable name="tut" select="."/>
        <xsl:variable name="safeHarbourCodes" select="key('shrByUniqueId', shr_unique_id)/safe_harbour_code"/>
        <xsl:variable name="isCbcrSafeHarbour" select="boolean($safeHarbourCodes[. = 'GIR1203' or . = 'GIR1204' or . = 'GIR1205'])"/>

        <SubGroup>
            <SubGroupIdentification>
                <JurisdictionSubGroup>BE</JurisdictionSubGroup>
                <!-- QB034: GIR1606 and GIR1609 are written as is. -->
                <xsl:for-each select="etr_type_of_subgroup[normalize-space(.) != '']">
                    <TypeSubgroup><xsl:value-of select="."/></TypeSubgroup>
                </xsl:for-each>
                <xsl:call-template name="emit-subgroup-id">
                    <xsl:with-param name="name" select="'IdSubgroup'"/>
                    <xsl:with-param name="tut" select="$tut"/>
                </xsl:call-template>
            </SubGroupIdentification>

            <!-- Box 3.2.1.1-3.2.2.1, QB039: GIR1201 is the de minimis exclusion, GIR1202
                 and GIR1206 cannot be represented and are not written, GIR1207-GIR1209 are written as is. -->
            <xsl:variable name="safeHarbourElections" select="$safeHarbourCodes[
                    . = 'GIR1203' or . = 'GIR1204' or . = 'GIR1205' or . = 'GIR1207' or . = 'GIR1208' or . = 'GIR1209']"/>
            <xsl:if test="$safeHarbourElections or $safeHarbourCodes = 'GIR1201'">
                <SafeHarbours>
                    <JurisdictionExceptions>
                        <xsl:for-each select="$safeHarbourElections">
                            <JurisdictionSafeHarbourElection><xsl:value-of select="."/></JurisdictionSafeHarbourElection>
                        </xsl:for-each>
                        <xsl:if test="$safeHarbourCodes = 'GIR1201'">
                            <DeMinimisElection>true</DeMinimisElection>
                        </xsl:if>
                    </JurisdictionExceptions>
                </SafeHarbours>
            </xsl:if>

            <!-- Note p.23 (QB042): section 4 is not completed under a transitional CbCR safe harbour. -->
            <xsl:if test="not($isCbcrSafeHarbour)">
                <xsl:call-template name="emit-elections">
                    <xsl:with-param name="tut" select="$tut"/>
                </xsl:call-template>
            </xsl:if>

            <xsl:call-template name="emit-calculation">
                <xsl:with-param name="tut" select="$tut"/>
                <xsl:with-param name="safeHarbourCodes" select="$safeHarbourCodes"/>
                <xsl:with-param name="isCbcrSafeHarbour" select="$isCbcrSafeHarbour"/>
            </xsl:call-template>
        </SubGroup>
    </xsl:template>

    <!-- Boxes 2.1.2.6, 3.1.3 and 7.1.1.a.1 share this identifier: the TIN of the top entity of the subgroup,
         written as in emit-tin, so a Belgian top entity is identified by its Belgian number. Note p.21
         (box 3.1.3, QB023, QB035, QB037): a subgroup whose top entity has no TIN is numbered NOTIN1, NOTIN2...
         in subgroup order. -->
    <xsl:template name="emit-subgroup-id">
        <xsl:param name="name"/>
        <xsl:param name="tut"/>
        <xsl:if test="$tut">
            <xsl:variable name="topEntity" select="key('entityByUniqueId', $tut/tut_parent_entity_unique_id)"/>
            <xsl:choose>
                <xsl:when test="$topEntity[
                        (jurisdiction = 'BE' and normalize-space(qdmtt_be_be_tin) != '')
                        or (normalize-space(tin) != '' and tin != 'NOTIN' and not(tin_type = 'GIR3004'))]">
                    <xsl:call-template name="emit-tin">
                        <xsl:with-param name="name" select="$name"/>
                        <xsl:with-param name="entity" select="$topEntity"/>
                    </xsl:call-template>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:element name="{$name}">
                        <xsl:value-of select="concat('NOTIN', 1 + count($tut/preceding-sibling::Subgroup_TUT[
                                jurisdiction = 'BE'
                                and not(key('entityByUniqueId', tut_parent_entity_unique_id)[
                                    (jurisdiction = 'BE' and normalize-space(qdmtt_be_be_tin) != '')
                                    or (normalize-space(tin) != '' and tin != 'NOTIN' and not(tin_type = 'GIR3004'))])]))"/>
                    </xsl:element>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:if>
    </xsl:template>

    <!-- ____________________ SECTION 4 - ELECTIONS ____________________ -->

    <xsl:template name="emit-elections">
        <xsl:param name="tut"/>
        <xsl:variable name="content">
            <xsl:call-template name="emit-jurisdictional-elections"/>
            <!-- An entity election is written in the subgroup of its entity; elections of entities
                 in no Belgian subgroup are not written. -->
            <xsl:for-each select="/qdmtt_be/Entity[subgroup_unique_id = $tut/subgroup_unique_id]">
                <xsl:call-template name="emit-entity-elections"/>
            </xsl:for-each>
        </xsl:variable>
        <xsl:if test="string($content) != ''">
            <Elections>
                <xsl:copy-of select="$content"/>
            </Elections>
        </xsl:if>
    </xsl:template>

    <!-- QB045: the Belgian jurisdiction elections are repeated in every Belgian subgroup. -->
    <xsl:template name="emit-jurisdictional-elections">
        <xsl:variable name="jur" select="$belgianJurisdiction"/>
        <xsl:variable name="annual">
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Art13Paragraph3'"/>
                <xsl:with-param name="value" select="$jur/art3.2.6"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Art20Paragraph1'"/>
                <xsl:with-param name="value" select="$jur/art4.6.1"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Art23Paragraph1'"/>
                <xsl:with-param name="value" select="$jur/art5.3.1"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Art16Paragraph2'"/>
                <xsl:with-param name="value" select="$jur/art4.1.5"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="fiveYear">
            <!-- Box 4.2.a.2.e (QB043): the art. 13 §7 element requires the 4.2.b amounts, so it is written only
                 when the election is made. -->
            <xsl:if test="$jur/art3.2.1.c = 'true'">
                <Art13Paragraph7>
                    <Status>true</Status>
                    <xsl:call-template name="emit-text">
                        <xsl:with-param name="name" select="'ElectionYear'"/>
                        <xsl:with-param name="value" select="$jur/art3.2.1.c_election_year"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-text">
                        <xsl:with-param name="name" select="'RevocationYear'"/>
                        <xsl:with-param name="value" select="$jur/art3.2.1.c_revocation_year"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'IncludedEquityInvestmentGainLoss'"/>
                        <xsl:with-param name="value" select="$jur/qdmtt_be_art13p7_included_gain_loss"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'QualOwnerIntentBalance'"/>
                        <xsl:with-param name="value" select="$jur/art3.2.1.c_qual_owner_intent_balance"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'Additions'"/>
                        <xsl:with-param name="value" select="$jur/art3.2.1.c_additions"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'Reductions'"/>
                        <xsl:with-param name="value" select="$jur/art3.2.1.c_reductions"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'OutstandingBalance'"/>
                        <xsl:with-param name="value" select="$jur/art3.2.1.c_outstanding_balance"/>
                    </xsl:call-template>
                </Art13Paragraph7>
            </xsl:if>
            <xsl:call-template name="emit-election-with-years">
                <xsl:with-param name="name" select="'Art13Paragraph1'"/>
                <xsl:with-param name="status" select="$jur/art3.2.2"/>
                <xsl:with-param name="electionYear" select="$jur/art3.2.2_election_year"/>
                <xsl:with-param name="revocationYear" select="$jur/art3.2.2_revocation_year"/>
            </xsl:call-template>
            <xsl:call-template name="emit-election-with-years">
                <xsl:with-param name="name" select="'Art13Paragraph2'"/>
                <xsl:with-param name="status" select="$jur/art3.2.5"/>
                <xsl:with-param name="electionYear" select="$jur/art3.2.5_election_year"/>
                <xsl:with-param name="revocationYear" select="$jur/art3.2.5_revocation_year"/>
            </xsl:call-template>
            <xsl:call-template name="emit-election-with-years">
                <xsl:with-param name="name" select="'Art13Paragraph4'"/>
                <xsl:with-param name="status" select="$jur/art3.2.8"/>
                <xsl:with-param name="electionYear" select="$jur/art3.2.8_election_year"/>
                <xsl:with-param name="revocationYear" select="$jur/art3.2.8_revocation_year"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="other">
            <xsl:call-template name="emit-election-with-years">
                <xsl:with-param name="name" select="'Art18Paragraph1'"/>
                <xsl:with-param name="status" select="$jur/art4.5"/>
                <xsl:with-param name="electionYear" select="$jur/art4.5_election_year"/>
                <xsl:with-param name="revocationYear" select="$jur/art4.5_revocation_year"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:if test="string($annual) != '' or string($fiveYear) != '' or string($other) != ''">
            <JurisdictionalElections>
                <xsl:if test="string($annual) != ''">
                    <JurisdictionAnnualElections><xsl:copy-of select="$annual"/></JurisdictionAnnualElections>
                </xsl:if>
                <xsl:if test="string($fiveYear) != ''">
                    <JurisdictionFiveYearElections><xsl:copy-of select="$fiveYear"/></JurisdictionFiveYearElections>
                </xsl:if>
                <xsl:if test="string($other) != ''">
                    <JurisdictionOtherElections><xsl:copy-of select="$other"/></JurisdictionOtherElections>
                </xsl:if>
            </JurisdictionalElections>
        </xsl:if>
    </xsl:template>

    <!-- One EntityElections entry when the entity has elections. Context node is the Entity. -->
    <xsl:template name="emit-entity-elections">
        <xsl:variable name="entityId" select="entity_unique_id"/>
        <xsl:variable name="scalars" select="key('electionScalarsByEntity', $entityId)"/>
        <xsl:variable name="annual">
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Art62Slash2'"/>
                <xsl:with-param name="value" select="$scalars/election_simpl_calculations"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Art13Paragraph6'"/>
                <xsl:with-param name="value" select="$scalars/election_art_3_2_1"/>
            </xsl:call-template>
            <!-- Box 4.3.2.c: the annual election holds for the declared fiscal year when the GIR
                 Art. 4.4.7 election is made, elected no later than that year and not revoked by then. -->
            <xsl:if test="string($scalars/election_art_4_4_7_status) != ''">
                <Art17Paragraph1.b.Annual>
                    <xsl:value-of select="$scalars/election_art_4_4_7_status = 'true'
                        and number(substring($scalars/election_art_4_4_7_election_year, 1, 4)) &lt;= $fiscalYearEndYear
                        and (string($scalars/election_art_4_4_7_revocation_year) = ''
                            or number(substring($scalars/election_art_4_4_7_revocation_year, 1, 4)) &gt; $fiscalYearEndYear)"/>
                </Art17Paragraph1.b.Annual>
            </xsl:if>
        </xsl:variable>
        <xsl:variable name="fiveYear">
            <xsl:call-template name="emit-election-with-years">
                <xsl:with-param name="name" select="'Art6Indent2'"/>
                <xsl:with-param name="status" select="$scalars/election_art_1_5_3_status"/>
                <xsl:with-param name="electionYear" select="$scalars/election_art_1_5_3_election_year"/>
                <xsl:with-param name="revocationYear" select="$scalars/election_art_1_5_3_revocation_year"/>
            </xsl:call-template>
            <xsl:call-template name="emit-election-with-years">
                <xsl:with-param name="name" select="'Art3No49Indent2'"/>
                <xsl:with-param name="status" select="$scalars/election_art_3_2_1b_status"/>
                <xsl:with-param name="electionYear" select="$scalars/election_art_3_2_1b_election_year"/>
                <xsl:with-param name="revocationYear" select="$scalars/election_art_3_2_1b_revocation_year"/>
            </xsl:call-template>
            <xsl:call-template name="emit-election-with-years">
                <xsl:with-param name="name" select="'Art13Paragraph5'"/>
                <xsl:with-param name="status" select="$scalars/election_art_3_2_1c_status"/>
                <xsl:with-param name="electionYear" select="$scalars/election_art_3_2_1c_election_year"/>
                <xsl:with-param name="revocationYear" select="$scalars/election_art_3_2_1c_revocation_year"/>
            </xsl:call-template>
            <xsl:for-each select="key('electionA75ByEntity', $entityId)">
                <xsl:call-template name="emit-election-art45-paragraph2"/>
            </xsl:for-each>
            <!-- Box 4.3.3.h: the art. 46 element requires the 4.3.7 data, so it is written only when the
                 election is made. -->
            <xsl:for-each select="key('electionA76ByEntity', $entityId)[status = 'true']">
                <xsl:call-template name="emit-election-art46"/>
            </xsl:for-each>
        </xsl:variable>
        <xsl:variable name="other">
            <xsl:call-template name="emit-election-with-years">
                <xsl:with-param name="name" select="'Art18Paragraph6'"/>
                <xsl:with-param name="status" select="$scalars/election_art_4_5_6_status"/>
                <xsl:with-param name="electionYear" select="$scalars/election_art_4_5_6_election_year"/>
                <xsl:with-param name="revocationYear" select="$scalars/election_art_4_5_6_revocation_year"/>
            </xsl:call-template>
            <xsl:for-each select="key('electionA634ByEntity', $entityId)">
                <Art38Paragraph4>
                    <xsl:call-template name="emit-text">
                        <xsl:with-param name="name" select="'FYTriggerEvent'"/>
                        <xsl:with-param name="value" select="fy_trigger_event"/>
                    </xsl:call-template>
                    <Inclusion>
                        <xsl:if test="inclusion_kind = 'Art6.3.4.c.i'">
                            <Art38Paragraph4.c.i><xsl:value-of select="inclusion_value"/></Art38Paragraph4.c.i>
                        </xsl:if>
                        <xsl:if test="inclusion_kind = 'Art6.3.4.c.ii'">
                            <Art38Paragraph4.c.ii><xsl:value-of select="inclusion_value"/></Art38Paragraph4.c.ii>
                        </xsl:if>
                    </Inclusion>
                </Art38Paragraph4>
            </xsl:for-each>
        </xsl:variable>
        <xsl:if test="string($annual) != '' or string($fiveYear) != '' or string($other) != ''">
            <EntityElections>
                <xsl:call-template name="emit-tin">
                    <xsl:with-param name="name" select="'Entity'"/>
                    <xsl:with-param name="entity" select="."/>
                </xsl:call-template>
                <xsl:if test="string($annual) != ''">
                    <EntityAnnualElections><xsl:copy-of select="$annual"/></EntityAnnualElections>
                </xsl:if>
                <xsl:if test="string($fiveYear) != ''">
                    <EntityFiveYearElections><xsl:copy-of select="$fiveYear"/></EntityFiveYearElections>
                </xsl:if>
                <xsl:if test="string($other) != ''">
                    <EntityOtherElections><xsl:copy-of select="$other"/></EntityOtherElections>
                </xsl:if>
            </EntityElections>
        </xsl:if>
    </xsl:template>

    <!-- Context node is the ElectionArt75 row. -->
    <xsl:template name="emit-election-art45-paragraph2">
        <xsl:variable name="row" select="."/>
        <Art45Paragraph2>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'Status'"/>
                <xsl:with-param name="value" select="status"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'ElectionYear'"/>
                <xsl:with-param name="value" select="election_year"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'RevocationYear'"/>
                <xsl:with-param name="value" select="revocation_year"/>
            </xsl:call-template>
            <xsl:for-each select="key('electionA75OwnerByEntityYear', concat($row/entity_unique_id, '|', $row/election_year))">
                <xsl:call-template name="emit-tin">
                    <xsl:with-param name="name" select="'CeOwnerTin'"/>
                    <xsl:with-param name="entity" select="key('entityByUniqueId', ce_owner_entity_unique_id)"/>
                </xsl:call-template>
            </xsl:for-each>
        </Art45Paragraph2>
    </xsl:template>

    <!-- Context node is the ElectionArt76 row. -->
    <xsl:template name="emit-election-art46">
        <Art46>
            <Status>true</Status>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'ElectionYear'"/>
                <xsl:with-param name="value" select="election_year"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'RevocationYear'"/>
                <xsl:with-param name="value" select="revocation_year"/>
            </xsl:call-template>
            <xsl:call-template name="emit-tin">
                <xsl:with-param name="name" select="'InvestmentEntityTin'"/>
                <xsl:with-param name="entity" select="key('entityByUniqueId', investment_entity_unique_id)"/>
            </xsl:call-template>
            <xsl:call-template name="emit-amount">
                <xsl:with-param name="name" select="'ActualDeemedDist'"/>
                <xsl:with-param name="value" select="actual_deemed_dist"/>
            </xsl:call-template>
            <xsl:call-template name="emit-amount">
                <xsl:with-param name="name" select="'LocalCreditableTaxGross'"/>
                <xsl:with-param name="value" select="local_creditable_tax_gross"/>
            </xsl:call-template>
            <xsl:if test="string(share_of_undist_net_globe_inc) != ''">
                <ShareOfUndistNetGlobeInc>
                    <xsl:call-template name="format-percentage">
                        <xsl:with-param name="value" select="share_of_undist_net_globe_inc"/>
                    </xsl:call-template>
                </ShareOfUndistNetGlobeInc>
            </xsl:if>
        </Art46>
    </xsl:template>

    <xsl:template name="emit-election-with-years">
        <xsl:param name="name"/>
        <xsl:param name="status"/>
        <xsl:param name="electionYear"/>
        <xsl:param name="revocationYear"/>
        <xsl:if test="string($status) != ''">
            <xsl:element name="{$name}">
                <Status><xsl:value-of select="$status"/></Status>
                <xsl:call-template name="emit-text">
                    <xsl:with-param name="name" select="'ElectionYear'"/>
                    <xsl:with-param name="value" select="$electionYear"/>
                </xsl:call-template>
                <xsl:call-template name="emit-text">
                    <xsl:with-param name="name" select="'RevocationYear'"/>
                    <xsl:with-param name="value" select="$revocationYear"/>
                </xsl:call-template>
            </xsl:element>
        </xsl:if>
    </xsl:template>

    <!-- ____________________ SECTION 5 - CALCULATION ____________________ -->

    <xsl:template name="emit-calculation">
        <xsl:param name="tut"/>
        <xsl:param name="safeHarbourCodes"/>
        <xsl:param name="isCbcrSafeHarbour"/>

        <!-- Note p.25 (QB052, QB053): under GIR1203/GIR1204/GIR1205 only 5.3.1.e = 5.3.1.f = 0 are written,
             plus 5.3.1.b under GIR1205. -->
        <xsl:variable name="isRoutineProfitsSafeHarbour" select="$safeHarbourCodes = 'GIR1205'"/>
        <!-- Note p.25 (QB055): under the de minimis exclusion only 5.2.1.a, 5.2.1.b, 5.3.1.d-f are written. -->
        <xsl:variable name="isDeMinimis" select="$safeHarbourCodes = 'GIR1201'"/>
        <!-- Note p.26 (box 5.2.1.b, QB056): on a net qualifying loss 5.2.1.g and 5.3.1.a-c are not written. -->
        <xsl:variable name="isNetLoss" select="number($tut/net_globe_income_total) &lt; 0"/>
        <!-- Note p.25 (QB057): when art. 62/2 is elected for all Belgian entities of the subgroup, 5.2.1.a and
             5.2.1.c are not written. -->
        <xsl:variable name="members" select="$belgianConstituentEntities[subgroup_unique_id = $tut/subgroup_unique_id]"/>
        <xsl:variable name="isSimplifiedForAll" select="boolean($members) and not($members[
                not(key('electionScalarsByEntity', entity_unique_id)/election_simpl_calculations = 'true')])"/>
        <!-- Note p.27, QB067: the filer may omit 5.4 together with 5.2.1.d and 5.2.1.e. -->
        <xsl:variable name="isDetailOmitted" select="$tut/qdmtt_be_omit_section_5_4 = 'true'"/>

        <xsl:variable name="hasRateBoxes" select="not($isCbcrSafeHarbour)"/>
        <xsl:variable name="hasCoveredTaxBoxes" select="$hasRateBoxes and not($isDeMinimis)"/>
        <xsl:variable name="hasTopUpBoxes" select="$hasCoveredTaxBoxes and not($isNetLoss)"/>
        <xsl:variable name="hasDetailBoxes" select="$hasCoveredTaxBoxes and not($isDetailOmitted)"/>

        <Calculation>
            <xsl:if test="$hasRateBoxes">
                <xsl:variable name="rate">
                    <xsl:if test="not($isSimplifiedForAll)">
                        <xsl:call-template name="emit-amount">
                            <xsl:with-param name="name" select="'FANIL'"/>
                            <xsl:with-param name="value" select="$tut/fanil"/>
                        </xsl:call-template>
                    </xsl:if>
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'NetGlobeIncome'"/>
                        <xsl:with-param name="value" select="$tut/net_globe_income_total"/>
                    </xsl:call-template>
                    <xsl:if test="$hasCoveredTaxBoxes">
                        <xsl:if test="not($isSimplifiedForAll)">
                            <xsl:call-template name="emit-amount">
                                <xsl:with-param name="name" select="'IncomeTaxExpense'"/>
                                <xsl:with-param name="value" select="$tut/qdmtt_be_current_tax_expense"/>
                            </xsl:call-template>
                        </xsl:if>
                        <xsl:if test="not($isDetailOmitted)">
                            <xsl:call-template name="emit-amount">
                                <xsl:with-param name="name" select="'AdjustedCoveredTax'"/>
                                <xsl:with-param name="value" select="$tut/adjusted_covered_tax_total"/>
                            </xsl:call-template>
                            <xsl:call-template name="emit-amount">
                                <xsl:with-param name="name" select="'Art19Paragraph1.3.4.5MinusBEWHT'"/>
                                <xsl:with-param name="value" select="$tut/qdmtt_be_art19_net_of_withholding"/>
                            </xsl:call-template>
                        </xsl:if>
                        <xsl:call-template name="emit-amount">
                            <xsl:with-param name="name" select="'AdjustedCoveredTaxQdmtt'"/>
                            <xsl:with-param name="value" select="$tut/qdmtt_be_domestic_adjusted_covered_tax"/>
                        </xsl:call-template>
                    </xsl:if>
                    <xsl:if test="$hasTopUpBoxes and string($tut/qdmtt_be_domestic_rate) != ''">
                        <EtrQdmtt>
                            <!-- Note p.26 (box 5.2.1.g, QB059): a negative rate cannot be filed for AJ2025 (XSD
                                 error), 0 is written instead. -->
                            <xsl:call-template name="format-rate">
                                <xsl:with-param name="value">
                                    <xsl:choose>
                                        <xsl:when test="number($tut/qdmtt_be_domestic_rate) &lt; 0">0</xsl:when>
                                        <xsl:otherwise><xsl:value-of select="$tut/qdmtt_be_domestic_rate"/></xsl:otherwise>
                                    </xsl:choose>
                                </xsl:with-param>
                            </xsl:call-template>
                        </EtrQdmtt>
                    </xsl:if>
                </xsl:variable>
                <xsl:if test="string($rate) != ''">
                    <CalculationQdmttRate><xsl:copy-of select="$rate"/></CalculationQdmttRate>
                </xsl:if>
            </xsl:if>

            <CalculationQdmttAmount>
                <xsl:if test="$hasTopUpBoxes and string($tut/qdmtt_be_top_up_tax_percentage) != ''">
                    <TopUpTaxPercentageQdmtt>
                        <xsl:call-template name="format-rate">
                            <xsl:with-param name="value" select="$tut/qdmtt_be_top_up_tax_percentage"/>
                        </xsl:call-template>
                    </TopUpTaxPercentageQdmtt>
                </xsl:if>
                <!-- Note p.27 (box 5.3.1.b): under GIR1205 the box is not filled when the Group
                     declares no profit or a loss before income tax; the filer states it with the General flag. -->
                <xsl:if test="$hasTopUpBoxes or ($isRoutineProfitsSafeHarbour and not($general/exclude_substance_exclusion_total = 'true'))">
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'SubstanceExclusion'"/>
                        <xsl:with-param name="value" select="$tut/substance_exclusion_total"/>
                    </xsl:call-template>
                </xsl:if>
                <xsl:if test="$hasTopUpBoxes">
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'ExcessProfits'"/>
                        <xsl:with-param name="value" select="$tut/excess_profits"/>
                    </xsl:call-template>
                </xsl:if>
                <xsl:if test="$hasRateBoxes">
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'AdditionalTopUpTax'"/>
                        <xsl:with-param name="value" select="$tut/qdmtt_be_additional_top_up_tax"/>
                    </xsl:call-template>
                </xsl:if>
                <xsl:call-template name="emit-cents">
                    <xsl:with-param name="name" select="'QdmttSubGroup'"/>
                    <xsl:with-param name="cents">
                        <xsl:call-template name="subgroup-qdmtt-cents">
                            <xsl:with-param name="tut" select="$tut"/>
                        </xsl:call-template>
                    </xsl:with-param>
                </xsl:call-template>
                <xsl:call-template name="emit-cents">
                    <xsl:with-param name="name" select="'QdmttSubGroup_Euro'"/>
                    <xsl:with-param name="cents">
                        <xsl:call-template name="subgroup-qdmtt-euro-cents">
                            <xsl:with-param name="tut" select="$tut"/>
                        </xsl:call-template>
                    </xsl:with-param>
                </xsl:call-template>
            </CalculationQdmttAmount>

            <xsl:if test="$hasDetailBoxes">
                <xsl:variable name="detail">
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'Art19Paragraph1'"/>
                        <xsl:with-param name="value" select="$tut/qdmtt_be_art19_paragraph_1"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'Art19Paragraph3'"/>
                        <xsl:with-param name="value" select="$tut/qdmtt_be_art19_paragraph_3"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'Art19Paragraph4'"/>
                        <xsl:with-param name="value" select="$tut/qdmtt_be_art19_paragraph_4"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'Art19Paragraph5'"/>
                        <xsl:with-param name="value" select="$tut/qdmtt_be_art19_paragraph_5"/>
                    </xsl:call-template>
                    <xsl:call-template name="emit-amount">
                        <xsl:with-param name="name" select="'BeWithholdingTax'"/>
                        <xsl:with-param name="value" select="$tut/qdmtt_be_domestic_withholding_tax"/>
                    </xsl:call-template>
                </xsl:variable>
                <xsl:if test="string($detail) != ''">
                    <AdjustedCoveredTaxQdmttDetail><xsl:copy-of select="$detail"/></AdjustedCoveredTaxQdmttDetail>
                </xsl:if>
            </xsl:if>
        </Calculation>
    </xsl:template>

    <!-- Box 5.3.1.e in cents, as computed upstream (0 under a transitional CbCR safe harbour, QB052, QB053). -->
    <xsl:template name="subgroup-qdmtt-cents">
        <xsl:param name="tut"/>
        <xsl:value-of select="round(number($tut/qdmtt_be_qdmtt_amount) * 100)"/>
    </xsl:template>

    <!-- Box 5.3.1.f in cents. Note p.25 and p.27 (QB064): equal to 5.3.1.e in euro, otherwise 5.3.1.e divided
         by the exchange rate of box 1.3.2.2. -->
    <xsl:template name="subgroup-qdmtt-euro-cents">
        <xsl:param name="tut"/>
        <xsl:variable name="cents">
            <xsl:call-template name="subgroup-qdmtt-cents">
                <xsl:with-param name="tut" select="$tut"/>
            </xsl:call-template>
        </xsl:variable>
        <xsl:choose>
            <xsl:when test="$isEuro or number($cents) = 0"><xsl:value-of select="$cents"/></xsl:when>
            <xsl:when test="$exchangeRate &gt; 0"><xsl:value-of select="round(number($cents) div $exchangeRate)"/></xsl:when>
            <xsl:otherwise>NaN</xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- ____________________ SECTION 6 - PREPAYMENTS ____________________ -->

    <!-- Sections 6 and 7 are read and written in EUR, outside the currency conversion. -->
    <xsl:template name="emit-prepayments">
        <xsl:variable name="prepayments" select="/qdmtt_be/QdmttBePrepayment"/>
        <xsl:variable name="surpluses" select="/qdmtt_be/QdmttBeCorpTaxSurplus"/>
        <!-- QB073: section 6 is omitted without data; 6.2.1 is true iff a 6.2.2 row exists. -->
        <xsl:if test="$prepayments or $surpluses">
            <Prepayments>
                <xsl:for-each select="$prepayments">
                    <Pillar2Prepayments>
                        <xsl:call-template name="emit-be-tin">
                            <xsl:with-param name="name" select="'TinNumberPayingEntity'"/>
                            <xsl:with-param name="entity" select="key('entityByUniqueId', entity_unique_id)"/>
                        </xsl:call-template>
                        <xsl:call-template name="emit-bank-information">
                            <xsl:with-param name="name" select="'PrepaymentBankInformation'"/>
                            <xsl:with-param name="iban" select="iban"/>
                            <xsl:with-param name="bic" select="bic"/>
                        </xsl:call-template>
                        <xsl:call-template name="emit-quarter-amounts">
                            <xsl:with-param name="prefix" select="'PrepaymentQ'"/>
                        </xsl:call-template>
                    </Pillar2Prepayments>
                </xsl:for-each>
                <DecreaseApplicable><xsl:value-of select="boolean($surpluses)"/></DecreaseApplicable>
                <xsl:for-each select="$surpluses">
                    <CorpTaxPrepayments>
                        <xsl:call-template name="emit-be-tin">
                            <xsl:with-param name="name" select="'SurplusTinNumberPayingEntity'"/>
                            <xsl:with-param name="entity" select="key('entityByUniqueId', entity_unique_id)"/>
                        </xsl:call-template>
                        <xsl:call-template name="emit-quarter-amounts">
                            <xsl:with-param name="prefix" select="'ApplicableCorpTaxPrepaymentQ'"/>
                        </xsl:call-template>
                    </CorpTaxPrepayments>
                </xsl:for-each>
            </Prepayments>
        </xsl:if>
    </xsl:template>

    <!-- Context node is a QdmttBePrepayment or QdmttBeCorpTaxSurplus row. -->
    <xsl:template name="emit-quarter-amounts">
        <xsl:param name="prefix"/>
        <xsl:call-template name="emit-amount">
            <xsl:with-param name="name" select="concat($prefix, '1')"/>
            <xsl:with-param name="value" select="q1"/>
        </xsl:call-template>
        <xsl:call-template name="emit-amount">
            <xsl:with-param name="name" select="concat($prefix, '2')"/>
            <xsl:with-param name="value" select="q2"/>
        </xsl:call-template>
        <xsl:call-template name="emit-amount">
            <xsl:with-param name="name" select="concat($prefix, '3')"/>
            <xsl:with-param name="value" select="q3"/>
        </xsl:call-template>
        <xsl:call-template name="emit-amount">
            <xsl:with-param name="name" select="concat($prefix, '4')"/>
            <xsl:with-param name="value" select="q4"/>
        </xsl:call-template>
    </xsl:template>

    <!-- ____________________ SECTION 7 - COMPUTATION MODULE ____________________ -->

    <!-- Every figure of section 7 is computed upstream, in EUR, and only written here. 7.1.1.a.2
         repeats 5.3.1.f, the conversion of 5.3.1.e into euro. -->
    <xsl:template name="emit-computation-module">
        <ComputationModule>
            <QdmttSubGroups>
                <xsl:for-each select="$belgianSubgroups">
                    <QdmttSubgroup>
                        <xsl:call-template name="emit-subgroup-id">
                            <xsl:with-param name="name" select="'IdSubGroup'"/>
                            <xsl:with-param name="tut" select="."/>
                        </xsl:call-template>
                        <xsl:call-template name="emit-cents">
                            <xsl:with-param name="name" select="'QdmttSubGroup_Euro'"/>
                            <xsl:with-param name="cents">
                                <xsl:call-template name="subgroup-qdmtt-euro-cents">
                                    <xsl:with-param name="tut" select="."/>
                                </xsl:call-template>
                            </xsl:with-param>
                        </xsl:call-template>
                    </QdmttSubgroup>
                </xsl:for-each>
                <xsl:call-template name="emit-amount">
                    <xsl:with-param name="name" select="'TotalQdmttSubGroups'"/>
                    <xsl:with-param name="value" select="$general/total_qdmtt_subgroups"/>
                </xsl:call-template>
            </QdmttSubGroups>

            <InsufficientPrepaymentIncrease>
                <xsl:call-template name="emit-amount">
                    <xsl:with-param name="name" select="'GrossInsufPrepayIncr'"/>
                    <xsl:with-param name="value" select="$general/gross_insufficient_prepayment_increase"/>
                </xsl:call-template>
                <xsl:call-template name="emit-quarter-base">
                    <xsl:with-param name="name" select="'Pillar2PrepaymentQ1'"/>
                    <xsl:with-param name="base" select="$general/prepayment_q1_base"/>
                    <xsl:with-param name="reduction" select="$general/prepayment_q1_reduction"/>
                </xsl:call-template>
                <xsl:call-template name="emit-quarter-base">
                    <xsl:with-param name="name" select="'Pillar2PrepaymentQ2'"/>
                    <xsl:with-param name="base" select="$general/prepayment_q2_base"/>
                    <xsl:with-param name="reduction" select="$general/prepayment_q2_reduction"/>
                </xsl:call-template>
                <xsl:call-template name="emit-quarter-base">
                    <xsl:with-param name="name" select="'Pillar2PrepaymentQ3'"/>
                    <xsl:with-param name="base" select="$general/prepayment_q3_base"/>
                    <xsl:with-param name="reduction" select="$general/prepayment_q3_reduction"/>
                </xsl:call-template>
                <xsl:call-template name="emit-quarter-base">
                    <xsl:with-param name="name" select="'Pillar2PrepaymentQ4'"/>
                    <xsl:with-param name="base" select="$general/prepayment_q4_base"/>
                    <xsl:with-param name="reduction" select="$general/prepayment_q4_reduction"/>
                </xsl:call-template>
                <xsl:call-template name="emit-quarter-base">
                    <xsl:with-param name="name" select="'CorpTaxPrepaymentQ1'"/>
                    <xsl:with-param name="base" select="$general/corp_tax_surplus_q1_base"/>
                    <xsl:with-param name="reduction" select="$general/corp_tax_surplus_q1_reduction"/>
                </xsl:call-template>
                <xsl:call-template name="emit-quarter-base">
                    <xsl:with-param name="name" select="'CorpTaxPrepaymentQ2'"/>
                    <xsl:with-param name="base" select="$general/corp_tax_surplus_q2_base"/>
                    <xsl:with-param name="reduction" select="$general/corp_tax_surplus_q2_reduction"/>
                </xsl:call-template>
                <xsl:call-template name="emit-quarter-base">
                    <xsl:with-param name="name" select="'CorpTaxPrepaymentQ3'"/>
                    <xsl:with-param name="base" select="$general/corp_tax_surplus_q3_base"/>
                    <xsl:with-param name="reduction" select="$general/corp_tax_surplus_q3_reduction"/>
                </xsl:call-template>
                <xsl:call-template name="emit-quarter-base">
                    <xsl:with-param name="name" select="'CorpTaxPrepaymentQ4'"/>
                    <xsl:with-param name="base" select="$general/corp_tax_surplus_q4_base"/>
                    <xsl:with-param name="reduction" select="$general/corp_tax_surplus_q4_reduction"/>
                </xsl:call-template>
                <xsl:call-template name="emit-amount">
                    <xsl:with-param name="name" select="'NetInsufPrepayIncr'"/>
                    <xsl:with-param name="value" select="$general/net_insufficient_prepayment_increase"/>
                </xsl:call-template>
            </InsufficientPrepaymentIncrease>

            <FinalQdmttComp>
                <xsl:call-template name="emit-amount">
                    <xsl:with-param name="name" select="'TotalQdmttSubGroupsInclNetInsufPrepayIncr'"/>
                    <xsl:with-param name="value" select="$general/total_qdmtt_due"/>
                </xsl:call-template>
                <!-- Note p.30 (box 7.3.2, QB068): the total of boxes 7.2.3 to 7.2.6, so 0 without prepayment. -->
                <xsl:call-template name="emit-amount">
                    <xsl:with-param name="name" select="'TotalPillar2Prepayments'"/>
                    <xsl:with-param name="value" select="$general/total_pillar2_prepayments"/>
                </xsl:call-template>
                <xsl:call-template name="emit-amount">
                    <xsl:with-param name="name" select="'FinalQdmttPayableReceivable'"/>
                    <xsl:with-param name="value" select="$general/final_qdmtt_payable_receivable"/>
                </xsl:call-template>
            </FinalQdmttComp>
        </ComputationModule>
    </xsl:template>

    <!-- Boxes 7.2.3 to 7.2.10 (QB078, QB079): the quarter totals of sections 6.1 and 6.2 and their reductions, each
         computed upstream as a sum, 0 for a quarter without prepayment. The XSD requires both amounts of a written box. -->
    <xsl:template name="emit-quarter-base">
        <xsl:param name="name"/>
        <xsl:param name="base"/>
        <xsl:param name="reduction"/>
        <xsl:element name="{$name}">
            <xsl:call-template name="emit-amount">
                <xsl:with-param name="name" select="'BaseAmount'"/>
                <xsl:with-param name="value" select="$base"/>
            </xsl:call-template>
            <xsl:call-template name="emit-amount">
                <xsl:with-param name="name" select="'CalculatedAmount'"/>
                <xsl:with-param name="value" select="$reduction"/>
            </xsl:call-template>
        </xsl:element>
    </xsl:template>

    <!-- ____________________ SECTION 8 - POINT OF CONTACT ____________________ -->

    <xsl:template name="emit-point-of-contact">
        <PointOfContact>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'ContactFirstName'"/>
                <xsl:with-param name="value" select="$general/contact_first_name"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'ContactLastName'"/>
                <xsl:with-param name="value" select="$general/contact_last_name"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'ContactFunction'"/>
                <xsl:with-param name="value" select="$general/contact_function"/>
            </xsl:call-template>
            <xsl:call-template name="emit-address">
                <xsl:with-param name="name" select="'ContactAddress'"/>
                <xsl:with-param name="prefix" select="'contact_address_'"/>
            </xsl:call-template>
            <!-- Box 8.1.14, QB084: dial code and number are written as entered. -->
            <ContactPhoneNumber>
                <xsl:call-template name="emit-text">
                    <xsl:with-param name="name" select="'CountryCode'"/>
                    <xsl:with-param name="value" select="$general/contact_phone_country_code"/>
                </xsl:call-template>
                <xsl:call-template name="emit-text">
                    <xsl:with-param name="name" select="'PhoneNumber'"/>
                    <xsl:with-param name="value" select="$general/contact_phone"/>
                </xsl:call-template>
            </ContactPhoneNumber>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'ContactEmailAddress'"/>
                <xsl:with-param name="value" select="$general/contact_email"/>
            </xsl:call-template>
        </PointOfContact>
    </xsl:template>

    <!-- ____________________ SHARED EMITTERS ____________________ -->

    <xsl:template name="emit-address">
        <xsl:param name="name"/>
        <xsl:param name="prefix"/>
        <xsl:element name="{$name}">
            <xsl:call-template name="emit-general-text">
                <xsl:with-param name="name" select="'Street'"/>
                <xsl:with-param name="field" select="concat($prefix, 'street')"/>
            </xsl:call-template>
            <xsl:call-template name="emit-general-text">
                <xsl:with-param name="name" select="'BuildingIdentifier'"/>
                <xsl:with-param name="field" select="concat($prefix, 'building')"/>
            </xsl:call-template>
            <xsl:call-template name="emit-general-text">
                <xsl:with-param name="name" select="'SuiteIdentifier'"/>
                <xsl:with-param name="field" select="concat($prefix, 'suite')"/>
            </xsl:call-template>
            <xsl:call-template name="emit-general-text">
                <xsl:with-param name="name" select="'FloorIdentifier'"/>
                <xsl:with-param name="field" select="concat($prefix, 'floor')"/>
            </xsl:call-template>
            <xsl:call-template name="emit-general-text">
                <xsl:with-param name="name" select="'DistrictName'"/>
                <xsl:with-param name="field" select="concat($prefix, 'district')"/>
            </xsl:call-template>
            <xsl:call-template name="emit-general-text">
                <xsl:with-param name="name" select="'POB'"/>
                <xsl:with-param name="field" select="concat($prefix, 'pob')"/>
            </xsl:call-template>
            <xsl:call-template name="emit-general-text">
                <xsl:with-param name="name" select="'PostCode'"/>
                <xsl:with-param name="field" select="concat($prefix, 'post_code')"/>
            </xsl:call-template>
            <xsl:call-template name="emit-general-text">
                <xsl:with-param name="name" select="'City'"/>
                <xsl:with-param name="field" select="concat($prefix, 'city')"/>
            </xsl:call-template>
            <xsl:call-template name="emit-general-text">
                <xsl:with-param name="name" select="'CountrySubentity'"/>
                <xsl:with-param name="field" select="concat($prefix, 'country_subentity')"/>
            </xsl:call-template>
            <xsl:call-template name="emit-general-text">
                <xsl:with-param name="name" select="'CountryCode'"/>
                <xsl:with-param name="field" select="concat($prefix, 'country')"/>
            </xsl:call-template>
        </xsl:element>
    </xsl:template>

    <xsl:template name="emit-general-text">
        <xsl:param name="name"/>
        <xsl:param name="field"/>
        <xsl:call-template name="emit-text">
            <xsl:with-param name="name" select="$name"/>
            <xsl:with-param name="value" select="$general/*[local-name() = $field]"/>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="emit-bank-information">
        <xsl:param name="name"/>
        <xsl:param name="iban"/>
        <xsl:param name="bic"/>
        <xsl:element name="{$name}">
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'BankInformationIban'"/>
                <xsl:with-param name="value" select="$iban"/>
            </xsl:call-template>
            <xsl:call-template name="emit-text">
                <xsl:with-param name="name" select="'BankInformationBic'"/>
                <xsl:with-param name="value" select="$bic"/>
            </xsl:call-template>
        </xsl:element>
    </xsl:template>

    <!-- A TIN_Type element. A Belgian entity with a Belgian identification number is written with that number,
         issued by BE, so that it carries the same identifier as in its BeTin_Type boxes. Any other entity
         is written with its TIN: @issuedBy from tin_issued_by, @unknown on GIR3004. -->
    <xsl:template name="emit-tin">
        <xsl:param name="name"/>
        <xsl:param name="entity"/>
        <xsl:if test="$entity">
            <xsl:element name="{$name}">
                <xsl:choose>
                    <xsl:when test="$entity/jurisdiction = 'BE' and normalize-space($entity/qdmtt_be_be_tin) != ''">
                        <xsl:attribute name="issuedBy">BE</xsl:attribute>
                        <xsl:value-of select="normalize-space($entity/qdmtt_be_be_tin)"/>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:if test="normalize-space($entity/tin_issued_by) != ''">
                            <xsl:attribute name="issuedBy"><xsl:value-of select="normalize-space($entity/tin_issued_by)"/></xsl:attribute>
                        </xsl:if>
                        <xsl:if test="$entity/tin_type = 'GIR3004'">
                            <xsl:attribute name="unknown">true</xsl:attribute>
                        </xsl:if>
                        <xsl:value-of select="normalize-space($entity/tin)"/>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:element>
        </xsl:if>
    </xsl:template>

    <!-- A BeTin_Type element: the Belgian identification number of the entity, or its TIN when none is given. -->
    <xsl:template name="emit-be-tin">
        <xsl:param name="name"/>
        <xsl:param name="entity"/>
        <xsl:call-template name="emit-text">
            <xsl:with-param name="name" select="$name"/>
            <xsl:with-param name="value">
                <xsl:choose>
                    <xsl:when test="normalize-space($entity/qdmtt_be_be_tin) != ''">
                        <xsl:value-of select="$entity/qdmtt_be_be_tin"/>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:value-of select="$entity/tin"/>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:with-param>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="emit-text">
        <xsl:param name="name"/>
        <xsl:param name="value"/>
        <xsl:if test="normalize-space($value) != ''">
            <xsl:element name="{$name}"><xsl:value-of select="normalize-space($value)"/></xsl:element>
        </xsl:if>
    </xsl:template>

    <xsl:template name="emit-amount">
        <xsl:param name="name"/>
        <xsl:param name="value"/>
        <xsl:call-template name="emit-cents">
            <xsl:with-param name="name" select="$name"/>
            <xsl:with-param name="cents" select="round(number($value) * 100)"/>
        </xsl:call-template>
    </xsl:template>

    <xsl:template name="emit-cents">
        <xsl:param name="name"/>
        <xsl:param name="cents"/>
        <xsl:if test="number($cents) = number($cents)">
            <xsl:element name="{$name}"><xsl:value-of select="format-number(number($cents) div 100, '0.00')"/></xsl:element>
        </xsl:if>
    </xsl:template>

    <!-- Fraction of the "percentage" type: 4 decimals. -->
    <xsl:template name="format-percentage">
        <xsl:param name="value"/>
        <xsl:value-of select="format-number(round(number($value) * 10000) div 10000, '0.0000')"/>
    </xsl:template>

    <!-- Fraction of the "percentage2" type: 6 decimals. -->
    <xsl:template name="format-rate">
        <xsl:param name="value"/>
        <xsl:value-of select="format-number(round(number($value) * 1000000) div 1000000, '0.000000')"/>
    </xsl:template>
</xsl:stylesheet>
