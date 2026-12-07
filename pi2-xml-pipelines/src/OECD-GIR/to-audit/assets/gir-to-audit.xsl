<?xml version="1.0" encoding="UTF-8"?>
<!--
    gir-to-audit.xsl — projects a GLOBEXML document (urn:oecd:ties:globe:v2)
    onto the audit XML schema (audit-tables.xsd).

    Scope: Annex A1 chapters 1 (MNE Group Information), 2 (jurisdictional safe
    harbours and exclusions) and 3 (GloBE computations).

    Namespace strategy: every selector uses *[local-name()='X'] so the XSLT
    works against namespaced production input (urn:oecd:ties:globe:v2),
    non-namespaced test fixtures, and any future version of the source schema.
-->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:audit="urn:algoreg:audit:v1"
    xmlns:oecd="urn:oecd:ties:globe:v2"
    exclude-result-prefixes="audit oecd">

    <xsl:output method="xml" indent="yes" encoding="UTF-8"/>

    <!-- Muenchian grouping key: groups Summary elements by their jurisdiction name. -->
    <xsl:key name="summariesByJurisdiction"
             match="*[local-name()='Summary']"
             use="*[local-name()='Jurisdiction']/*[local-name()='JurisdictionName']"/>

    <!-- ============================================================ -->
    <!--                       TOP-LEVEL ACCESSORS                    -->
    <!-- ============================================================ -->

    <xsl:variable name="filingInfo"        select="//*[local-name()='FilingInfo']"/>
    <xsl:variable name="generalSection"    select="//*[local-name()='GeneralSection']"/>
    <xsl:variable name="corporateStructure" select="$generalSection/*[local-name()='CorporateStructure']"/>
    <xsl:variable name="otherUPEs"         select="$corporateStructure/*[local-name()='UPE']/*[local-name()='OtherUPE']"/>
    <xsl:variable name="excludedUPEs"      select="$corporateStructure/*[local-name()='UPE']/*[local-name()='ExcludedUPE']"/>
    <xsl:variable name="ces"               select="$corporateStructure/*[local-name()='CE']"/>
    <xsl:variable name="excludedEntities"  select="$corporateStructure/*[local-name()='ExcludedEntity']"/>
    <xsl:variable name="recJurCodes"       select="$generalSection/*[local-name()='RecJurCode']"/>
    <xsl:variable name="additionalDataPoints" select="$generalSection/*[local-name()='AdditionalDataPoint']"/>
    <xsl:variable name="summaries"         select="//*[local-name()='GLOBEBody']/*[local-name()='Summary']"/>
    <xsl:variable name="jurisdictions"     select="//*[local-name()='JurisdictionSection']"/>

    <xsl:template name="abs-path">
        <xsl:param name="node" select="."/>
        <xsl:for-each select="$node[1]/ancestor-or-self::*">
            <xsl:variable name="nm" select="local-name()"/>
            <xsl:value-of select="concat('/', $nm, '[', count(preceding-sibling::*[local-name()=$nm]) + 1, ']')"/>
        </xsl:for-each>
    </xsl:template>

    <xsl:template name="append-indexed">
        <xsl:param name="steps"/>
        <xsl:if test="$steps != ''">
            <xsl:variable name="step" select="substring-before(concat($steps, '/'), '/')"/>
            <xsl:value-of select="concat('/', $step)"/>
            <xsl:if test="not(contains($step, '[')) and not(starts-with($step, '@'))">[1]</xsl:if>
            <xsl:call-template name="append-indexed">
                <xsl:with-param name="steps" select="substring-after($steps, '/')"/>
            </xsl:call-template>
        </xsl:if>
    </xsl:template>

    <xsl:template name="put-xpath-node">
        <xsl:param name="node"/>
        <xsl:if test="$node">
            <xsl:variable name="p"><xsl:call-template name="abs-path"><xsl:with-param name="node" select="$node"/></xsl:call-template></xsl:variable>
            <xsl:attribute name="xpath"><xsl:value-of select="$p"/></xsl:attribute>
        </xsl:if>
    </xsl:template>

    <xsl:template name="put-xpath-rel">
        <xsl:param name="base" select="."/>
        <xsl:param name="tail" select="''"/>
        <xsl:variable name="b"><xsl:call-template name="abs-path"><xsl:with-param name="node" select="$base"/></xsl:call-template></xsl:variable>
        <xsl:variable name="t"><xsl:call-template name="append-indexed"><xsl:with-param name="steps" select="$tail"/></xsl:call-template></xsl:variable>
        <xsl:attribute name="xpath"><xsl:value-of select="concat($b, $t)"/></xsl:attribute>
    </xsl:template>

    <!-- Common enums (used in several sections) -->
    <xsl:template name="enum-globe-status">
        <audit:enum>
            <audit:allowed value="GIR301" viewValue="GIR301 - Constituent Entity"/>
            <audit:allowed value="GIR302" viewValue="GIR302 - Flow-Through Entity – Tax Transparent"/>
            <audit:allowed value="GIR303" viewValue="GIR303 - Flow-Through Entity – Reverse Hybrid"/>
            <audit:allowed value="GIR304" viewValue="GIR304 - Hybrid Entity"/>
            <audit:allowed value="GIR305" viewValue="GIR305 - Permanent Establishment"/>
            <audit:allowed value="GIR306" viewValue="GIR306 - Main Entity"/>
            <audit:allowed value="GIR307" viewValue="GIR307 - Minority-Owned Parent Entity"/>
            <audit:allowed value="GIR308" viewValue="GIR308 - Minority-Owned Subsidiary"/>
            <audit:allowed value="GIR309" viewValue="GIR309 - Minority-Owned Constituent Entity"/>
            <audit:allowed value="GIR310" viewValue="GIR310 - Investment Entity"/>
            <audit:allowed value="GIR311" viewValue="GIR311 - Insurance Investment Entity"/>
            <audit:allowed value="GIR312" viewValue="GIR312 - Securitisation Entity"/>
            <audit:allowed value="GIR313" viewValue="GIR313 - JV"/>
            <audit:allowed value="GIR314" viewValue="GIR314 - JV Subsidiary"/>
            <audit:allowed value="GIR315" viewValue="GIR315 - Non-Material Constituent Entity"/>
            <audit:allowed value="GIR316" viewValue="GIR316 - Excluded Entity"/>
            <audit:allowed value="GIR317" viewValue="GIR317 - Parent Entity required to apply a QIIR under Article 10.3.5"/>
            <audit:allowed value="GIR318" viewValue="GIR318 - Non-group Member"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-filing-ce-role">
        <audit:enum>
            <audit:allowed value="GIR401" viewValue="GIR401 - Ultimate Parent Entity"/>
            <audit:allowed value="GIR402" viewValue="GIR402 - Designated Filing Entity"/>
            <audit:allowed value="GIR403" viewValue="GIR403 - Designated Local Entity"/>
            <audit:allowed value="GIR404" viewValue="GIR404 - Constituent Entity"/>
            <audit:allowed value="GIR405" viewValue="GIR405 - Other"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-cfs-upe">
        <audit:enum>
            <audit:allowed value="GIR501" viewValue="GIR501 - Subparagraph a"/>
            <audit:allowed value="GIR502" viewValue="GIR502 - Subparagraph b"/>
            <audit:allowed value="GIR503" viewValue="GIR503 - Subparagraph c"/>
            <audit:allowed value="GIR504" viewValue="GIR504 - Subparagraph d"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-rules">
        <audit:enum>
            <audit:allowed value="GIR201" viewValue="GIR201 - QIIR applicable to Low-Taxed Constituent Entities located in other jurisdictions only"/>
            <audit:allowed value="GIR202" viewValue="GIR202 - QIIR applicable to both Low-Taxed Constituent Entities located in other jurisdictions and in the jurisdiction of the Parent Entity"/>
            <audit:allowed value="GIR203" viewValue="GIR203 - QUTPR"/>
            <audit:allowed value="GIR204" viewValue="GIR204 - QDMTT"/>
            <audit:allowed value="GIR205" viewValue="GIR205 - Not applicable"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-excluded-entity-type">
        <audit:enum>
            <audit:allowed value="GIR1001" viewValue="GIR1001 - Governmental Entity"/>
            <audit:allowed value="GIR1002" viewValue="GIR1002 - International Organisation"/>
            <audit:allowed value="GIR1003" viewValue="GIR1003 - Non-profit Organisation"/>
            <audit:allowed value="GIR1004" viewValue="GIR1004 - Pension Fund"/>
            <audit:allowed value="GIR1005" viewValue="GIR1005 - Investment Fund that is an UPE"/>
            <audit:allowed value="GIR1006" viewValue="GIR1006 - Real Estate Investment Vehicle that is an UPE"/>
            <audit:allowed value="GIR1007" viewValue="GIR1007 - Entity owned by Excluded Entities under Article 1.5.2(a)"/>
            <audit:allowed value="GIR1008" viewValue="GIR1008 - Entity owned by Excluded Entities under Article 1.5.2(b)"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-safe-harbour">
        <audit:enum>
            <audit:allowed value="GIR1201" viewValue="GIR1201 - De minimis Exclusion"/>
            <audit:allowed value="GIR1202" viewValue="GIR1202 - QDMTT safe harbour"/>
            <audit:allowed value="GIR1203" viewValue="GIR1203 - Transitional CbCR Safe Harbour – De minimis test"/>
            <audit:allowed value="GIR1204" viewValue="GIR1204 - Transitional CbCR Safe Harbour – ETR test"/>
            <audit:allowed value="GIR1205" viewValue="GIR1205 - Transitional CbCR Safe Harbour - Routine profit test"/>
            <audit:allowed value="GIR1206" viewValue="GIR1206 - Transitional UTPR Safe Harbour"/>
            <audit:allowed value="GIR1207" viewValue="GIR1207 - Permanent Safe Harbour – De minimis test"/>
            <audit:allowed value="GIR1208" viewValue="GIR1208 - Permanent Safe Harbour – ETR test"/>
            <audit:allowed value="GIR1209" viewValue="GIR1209 - Permanent Safe Harbour – Routine profit test"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-ownership-type">
        <audit:enum>
            <audit:allowed value="GIR801" viewValue="GIR801 - UPE"/>
            <audit:allowed value="GIR802" viewValue="GIR802 - Constituent Entities"/>
            <audit:allowed value="GIR803" viewValue="GIR803 - JVs"/>
            <audit:allowed value="GIR804" viewValue="GIR804 - JV Subsidiaries"/>
            <audit:allowed value="GIR805" viewValue="GIR805 - Excluded Entities (aggregate)"/>
            <audit:allowed value="GIR806" viewValue="GIR806 - Non-Group members (aggregate)"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-summary-type-of-subgroup">
        <audit:enum>
            <audit:allowed value="GIR1101" viewValue="GIR1101 - Constituent Entities"/>
            <audit:allowed value="GIR1102" viewValue="GIR1102 - Minority-Owned Subgroup"/>
            <audit:allowed value="GIR1103" viewValue="GIR1103 - Standalone MOCEs"/>
            <audit:allowed value="GIR1104" viewValue="GIR1104 - Investment Entities"/>
            <audit:allowed value="GIR1105" viewValue="GIR1105 - JV Group"/>
            <audit:allowed value="GIR1106" viewValue="GIR1106 - Stateless Constituent Entity"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-type-of-subgroup">
        <audit:enum>
            <audit:allowed value="GIR1601" viewValue="GIR1601 - Constituent Entities"/>
            <audit:allowed value="GIR1602" viewValue="GIR1602 - Minority-Owned Subgroup"/>
            <audit:allowed value="GIR1603" viewValue="GIR1603 - Standalone MOCEs"/>
            <audit:allowed value="GIR1604" viewValue="GIR1604 - Investment Entities"/>
            <audit:allowed value="GIR1605" viewValue="GIR1605 - JV Group"/>
            <audit:allowed value="GIR1606" viewValue="GIR1606 - Stateless Constituent Entity"/>
            <audit:allowed value="GIR1607" viewValue="GIR1607 - Transitional CbCR Safe Harbour-Constituent Entities"/>
            <audit:allowed value="GIR1608" viewValue="GIR1608 - Transitional CbCR Safe Harbour- JV Group (specify which JV Group)"/>
            <audit:allowed value="GIR1609" viewValue="GIR1609 - Transitional UTPR Safe Harbour"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-excluded-upe-status">
        <audit:enum>
            <audit:allowed value="GIR601" viewValue="GIR601 - Governmental Entity"/>
            <audit:allowed value="GIR602" viewValue="GIR602 - International Organisation"/>
            <audit:allowed value="GIR603" viewValue="GIR603 - Non-profit Organisation"/>
            <audit:allowed value="GIR604" viewValue="GIR604 - Pension Fund"/>
            <audit:allowed value="GIR605" viewValue="GIR605 - Investment Fund that is an UPE"/>
            <audit:allowed value="GIR606" viewValue="GIR606 - Real Estate Investment Vehicle that is an UPE"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-popeipe">
        <audit:enum>
            <audit:allowed value="GIR901" viewValue="GIR901 - POPE"/>
            <audit:allowed value="GIR902" viewValue="GIR902 - Intermediate Parent Entity"/>
            <audit:allowed value="GIR903" viewValue="GIR903 - Parent Entity required to apply a QIIR under Art. 10.3.5"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-deminimis-basis">
        <audit:enum>
            <audit:allowed value="GIR2901" viewValue="GIR2901 - De minimis election"/>
            <audit:allowed value="GIR2902" viewValue="GIR2902 - Simplified Calculation for Non-material Constituent Entities"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-nonart415">
        <audit:enum>
            <audit:allowed value="GIR2601" viewValue="GIR2601 - Article 3.2.6"/>
            <audit:allowed value="GIR2602" viewValue="GIR2602 - Article 4.4.4"/>
            <audit:allowed value="GIR2603" viewValue="GIR2603 - Article 4.6.1"/>
            <audit:allowed value="GIR2604" viewValue="GIR2604 - Article 4.6.4"/>
            <audit:allowed value="GIR2605" viewValue="GIR2605 - Article 7.3.5"/>
            <audit:allowed value="GIR2606" viewValue="GIR2606 - Article 7.3.7"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-main-entity-pe-fte-basis">
        <audit:enum>
            <audit:allowed value="GIR1701" viewValue="GIR1701 - Article 3.4"/>
            <audit:allowed value="GIR1702" viewValue="GIR1702 - Article 3.5.3"/>
            <audit:allowed value="GIR1703" viewValue="GIR1703 - Article 3.5.1(a)"/>
            <audit:allowed value="GIR1704" viewValue="GIR1704 - Article 3.5.1(b)"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-crossborder-adjustments">
        <audit:enum>
            <audit:allowed value="GIR1801" viewValue="GIR1801 - Article 3.2.3"/>
            <audit:allowed value="GIR1802" viewValue="GIR1802 - Article 3.2.7"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-adjusted-basis">
        <audit:enum>
            <audit:allowed value="GIR2301" viewValue="GIR2301 - Article 4.3.2 (a)"/>
            <audit:allowed value="GIR2302" viewValue="GIR2302 - Article 4.3.2 (b)"/>
            <audit:allowed value="GIR2303" viewValue="GIR2303 - Article 4.3.2 (c)"/>
            <audit:allowed value="GIR2304" viewValue="GIR2304 - Article 4.3.2 (d)"/>
            <audit:allowed value="GIR2305" viewValue="GIR2305 - Article 4.3.2 (e)"/>
            <audit:allowed value="GIR2306" viewValue="GIR2306 - Article 4.3.3 (a)"/>
            <audit:allowed value="GIR2307" viewValue="GIR2307 - Article 4.3.3 (b)"/>
            <audit:allowed value="GIR2308" viewValue="GIR2308 - Article 4.3.4"/>
            <audit:allowed value="GIR2309" viewValue="GIR2309 - Article 4.3.2(c) – Blended CFC regime"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-intship-category">
        <audit:enum>
            <audit:allowed value="GIR2101" viewValue="GIR2101 - Article 3.3.2.a"/>
            <audit:allowed value="GIR2102" viewValue="GIR2102 - Article 3.3.2.b"/>
            <audit:allowed value="GIR2103" viewValue="GIR2103 - Article 3.3.2.c"/>
            <audit:allowed value="GIR2104" viewValue="GIR2104 - Article 3.3.2.d"/>
            <audit:allowed value="GIR2105" viewValue="GIR2105 - Article 3.3.2.e"/>
            <audit:allowed value="GIR2106" viewValue="GIR2106 - Article 3.3.2.f"/>
        </audit:enum>
    </xsl:template>
    <xsl:template name="enum-ancship-category">
        <audit:enum>
            <audit:allowed value="GIR2201" viewValue="GIR2201 - Article 3.3.3.a"/>
            <audit:allowed value="GIR2202" viewValue="GIR2202 - Article 3.3.3.b"/>
            <audit:allowed value="GIR2203" viewValue="GIR2203 - Article 3.3.3.c"/>
            <audit:allowed value="GIR2204" viewValue="GIR2204 - Article 3.3.3.d"/>
            <audit:allowed value="GIR2205" viewValue="GIR2205 - Article 3.3.3.e"/>
        </audit:enum>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                          ROOT                                 -->
    <!-- ============================================================ -->
    <xsl:template match="/">
        <audit:document>
            <audit:meta>
                <audit:title>GloBE Information Return</audit:title>
                <audit:source-doc>doc-gir.pdf §A1</audit:source-doc>
                <audit:source-schema>GLOBEXML_v1.0.xsd</audit:source-schema>
            </audit:meta>

            <!-- §1 — MNE Group Information -->
            <xsl:if test="$filingInfo or $corporateStructure or $summaries">
            <audit:section id="1" title="MNE Group Information">

                <xsl:if test="$filingInfo/*[local-name()='FilingCE'] or $recJurCodes">
                <audit:section id="1.1" title="Identification of the Filing Constituent Entity">
                    <xsl:call-template name="section-1-1"/>
                </audit:section>
                </xsl:if>

                <xsl:if test="$filingInfo or $additionalDataPoints">
                <audit:section id="1.2" title="MNE Group General Information">
                    <xsl:if test="$filingInfo">
                    <audit:section id="1.2.1" title="MNE Group and Reporting Fiscal Year">
                        <xsl:call-template name="section-1-2-1"/>
                    </audit:section>
                    </xsl:if>
                    <xsl:if test="$filingInfo/*[local-name()='AccountingInfo']">
                    <audit:section id="1.2.2" title="MNE General accounting information">
                        <xsl:call-template name="section-1-2-2"/>
                    </audit:section>
                    </xsl:if>
                    <xsl:if test="$additionalDataPoints">
                    <audit:section id="1.2.3" title="Additional data">
                        <xsl:call-template name="section-1-2-3"/>
                    </audit:section>
                    </xsl:if>
                </audit:section>
                </xsl:if>

                <xsl:if test="$otherUPEs or $excludedUPEs or $ces or $excludedEntities or $ces/*[local-name()='OwnershipChange'] or $corporateStructure/*[local-name()='UnreportChangeCorpStr']">
                <audit:section id="1.3" title="Corporate Structure">

                    <xsl:if test="$otherUPEs or $excludedUPEs">
                    <audit:section id="1.3.1" title="Ultimate Parent Entity">
                        <xsl:for-each select="$otherUPEs">
                            <xsl:variable name="upePos" select="position()"/>
                            <xsl:variable name="upeName" select="*[local-name()='ID']/*[local-name()='Name']"/>
                            <audit:instance kind="upe"
                                            key="{normalize-space($upeName)}"
                                            label="{normalize-space($upeName)}"
                                           ><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <xsl:call-template name="section-1-3-1">
                                    <xsl:with-param name="upe"      select="."/>
                                    <xsl:with-param name="excluded" select="false()"/>
                                </xsl:call-template>
                            </audit:instance>
                        </xsl:for-each>
                        <xsl:for-each select="$excludedUPEs">
                            <xsl:variable name="upePos" select="position()"/>
                            <xsl:variable name="upeName" select="*[local-name()='ID']/*[local-name()='Name']"/>
                            <audit:instance kind="upe-excluded"
                                            key="{normalize-space($upeName)}"
                                            label="{normalize-space($upeName)} (Excluded)"
                                           ><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <xsl:call-template name="section-1-3-1">
                                    <xsl:with-param name="upe"      select="."/>
                                    <xsl:with-param name="excluded" select="true()"/>
                                </xsl:call-template>
                            </audit:instance>
                        </xsl:for-each>
                    </audit:section>
                    </xsl:if>

                    <xsl:if test="$ces or $excludedEntities">
                    <audit:section id="1.3.2" title="Group Entities (other than the UPE) and members of JV Groups">

                        <xsl:if test="$ces">
                        <audit:section id="1.3.2.1" title="Constituent Entities and members of JV Groups">
                            <xsl:for-each select="$ces">
                                <xsl:variable name="cePos" select="position()"/>
                                <xsl:variable name="ceName" select="*[local-name()='ID']/*[local-name()='Name']"/>
                                <audit:instance kind="ce"
                                                key="{normalize-space($ceName)}"
                                                label="{normalize-space($ceName)}"
                                               ><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                    <xsl:call-template name="section-1-3-2-1">
                                        <xsl:with-param name="ce" select="."/>
                                    </xsl:call-template>
                                </audit:instance>
                            </xsl:for-each>
                        </audit:section>
                        </xsl:if>

                        <xsl:if test="$excludedEntities">
                        <audit:section id="1.3.2.2" title="Excluded Entities">
                            <xsl:for-each select="$excludedEntities">
                                <xsl:variable name="eePos"  select="position()"/>
                                <xsl:variable name="eeName" select="*[local-name()='Name']"/>
                                <audit:instance kind="excluded-entity"
                                                key="{normalize-space($eeName)}"
                                                label="{normalize-space($eeName)}"
                                               ><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                    <xsl:call-template name="section-1-3-2-2">
                                        <xsl:with-param name="ee" select="."/>
                                    </xsl:call-template>
                                </audit:instance>
                            </xsl:for-each>
                        </audit:section>
                        </xsl:if>

                    </audit:section>
                    </xsl:if>

                    <xsl:if test="$ces/*[local-name()='OwnershipChange'] or $corporateStructure/*[local-name()='UnreportChangeCorpStr']">
                    <audit:section id="1.3.3" title="Changes in the corporate structure that occurred during the Reporting Fiscal Year">
                        <xsl:call-template name="section-1-3-3"/>
                    </audit:section>
                    </xsl:if>

                </audit:section>
                </xsl:if>

                <xsl:if test="$summaries">
                <audit:section id="1.4" title="High-level summary of GloBE Information">
                    <xsl:call-template name="section-1-4"/>
                </audit:section>
                </xsl:if>

            </audit:section>
            </xsl:if>

            <!-- §2 — Jurisdictional safe harbours and exclusions -->
            <xsl:if test="$jurisdictions">
            <audit:section id="2" title="Jurisdictional safe harbours and exclusions">
                <xsl:call-template name="section-2-emit"/>
            </audit:section>
            </xsl:if>

            <!-- §3 — GloBE Computations (per jurisdiction × subgroup).
                 Shown only when at least one jurisdiction has a populated OverallComputation. -->
            <xsl:if test="$jurisdictions/*[local-name()='GLoBETax']/*[local-name()='ETR']/*[local-name()='ETRStatus']/*[local-name()='ETRComputation']/*[local-name()='OverallComputation']/* or //*[local-name()='UTPRAttribution']">
            <audit:section id="3" title="GloBE Computations">
                <xsl:call-template name="section-3-emit"/>
                <xsl:call-template name="section-3-4-3-emit"/>
            </audit:section>
            </xsl:if>

        </audit:document>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                  §1.1  Filing CE identification               -->
    <!-- ============================================================ -->
    <xsl:template name="section-1-1">
        <xsl:variable name="filingCE" select="$filingInfo/*[local-name()='FilingCE']"/>
        <xsl:if test="$filingCE or $recJurCodes">
        <audit:table shape="kv">
            <audit:row label="UPE is the Filing Constituent Entity">
                <audit:cell>
                    <audit:type><audit:boolean/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="boolean($filingCE/*[local-name()='TIN'] = ($otherUPEs | $excludedUPEs)/*[local-name()='ID']/*[local-name()='TIN'])"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Name of the Filing Constituent Entity">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$filingCE/*[local-name()='Name']"/></xsl:call-template>
                    <audit:type><audit:string minLength="1" maxLength="200"/></audit:type>
                    <audit:value><xsl:value-of select="$filingCE/*[local-name()='Name']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Tax identification number">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$filingCE/*[local-name()='TIN']"/></xsl:call-template>
                    <audit:type><audit:string maxLength="50"/></audit:type>
                    <audit:value><xsl:value-of select="$filingCE/*[local-name()='TIN']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Role of the Filing CE">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$filingCE/*[local-name()='Role']"/></xsl:call-template>
                    <audit:type><xsl:call-template name="enum-filing-ce-role"/></audit:type>
                    <audit:value><xsl:value-of select="$filingCE/*[local-name()='Role']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Jurisdiction where the Filing CE is located">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$filingCE/*[local-name()='ResCountryCode']"/></xsl:call-template>
                    <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                    <audit:value><xsl:value-of select="$filingCE/*[local-name()='ResCountryCode']"/></audit:value>
                </audit:cell>
            </audit:row>
            <xsl:for-each select="$recJurCodes">
                <audit:row label="Recipient Jurisdictions for Exchange of Information"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                    <audit:cell><xsl:call-template name="put-xpath-rel"/>
                        <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="."/></audit:value>
                    </audit:cell>
                </audit:row>
            </xsl:for-each>
        </audit:table>
        </xsl:if>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                  §1.2.1  MNE Group + RFY                      -->
    <!-- ============================================================ -->
    <xsl:template name="section-1-2-1">
        <xsl:if test="$filingInfo">
        <audit:table shape="kv">
            <audit:row label="Name of the MNE Group">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$filingInfo/*[local-name()='NameMNE']"/></xsl:call-template>
                    <audit:type><audit:string minLength="1" maxLength="200"/></audit:type>
                    <audit:value><xsl:value-of select="$filingInfo/*[local-name()='NameMNE']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Start date of the Reporting Fiscal Year">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$filingInfo/*[local-name()='Period']/*[local-name()='Start']"/></xsl:call-template>
                    <audit:type><audit:date/></audit:type>
                    <audit:value><xsl:value-of select="$filingInfo/*[local-name()='Period']/*[local-name()='Start']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="End date of the Reporting Fiscal Year">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$filingInfo/*[local-name()='Period']/*[local-name()='End']"/></xsl:call-template>
                    <audit:type><audit:date/></audit:type>
                    <audit:value><xsl:value-of select="$filingInfo/*[local-name()='Period']/*[local-name()='End']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Amended Return">
                <audit:cell>
                    <audit:type><audit:boolean/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="boolean(//*[local-name()='MessageSpec']/*[local-name()='MessageTypeIndic']='GIR102')"/></audit:value>
                </audit:cell>
            </audit:row>
        </audit:table>
        </xsl:if>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                  §1.2.2  MNE General accounting info          -->
    <!-- ============================================================ -->
    <xsl:template name="section-1-2-2">
        <xsl:variable name="acct" select="$filingInfo/*[local-name()='AccountingInfo']"/>
        <xsl:if test="$acct">
        <audit:table shape="kv">
            <audit:row label="Consolidated Financial Statements of the UPE (type)">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$acct/*[local-name()='CFSofUPE']"/></xsl:call-template>
                    <audit:type><xsl:call-template name="enum-cfs-upe"/></audit:type>
                    <audit:value><xsl:value-of select="$acct/*[local-name()='CFSofUPE']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Financial Accounting standard used for the CFS of the UPE">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$acct/*[local-name()='FAS']"/></xsl:call-template>
                    <audit:type><audit:string maxLength="200"/></audit:type>
                    <audit:value><xsl:value-of select="$acct/*[local-name()='FAS']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Presentation currency used for the CFS of the UPE (ISO code)">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$acct/*[local-name()='Currency']"/></xsl:call-template>
                    <audit:type><audit:string minLength="3" maxLength="3" pattern="[A-Z]{{3}}"/></audit:type>
                    <audit:value><xsl:value-of select="$acct/*[local-name()='Currency']"/></audit:value>
                </audit:cell>
            </audit:row>
        </audit:table>
        </xsl:if>
    </xsl:template>

    <xsl:template name="section-1-2-3">
        <audit:table shape="kv">
            <xsl:for-each select="$additionalDataPoints">
                <audit:row label="{normalize-space(*[local-name()='Description'])}"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                    <xsl:choose>
                        <xsl:when test="*[local-name()='Amount']">
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Amount'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='Amount']"/></audit:value>
                            </audit:cell>
                        </xsl:when>
                        <xsl:when test="*[local-name()='Percentage']">
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Percentage'"/></xsl:call-template>
                                <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='Percentage']"/></audit:value>
                            </audit:cell>
                        </xsl:when>
                        <xsl:when test="*[local-name()='Boolean']">
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Boolean'"/></xsl:call-template>
                                <audit:type><audit:boolean/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='Boolean']"/></audit:value>
                            </audit:cell>
                        </xsl:when>
                        <xsl:otherwise>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Text'"/></xsl:call-template>
                                <audit:type><audit:string maxLength="4000"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='Text']"/></audit:value>
                            </audit:cell>
                        </xsl:otherwise>
                    </xsl:choose>
                </audit:row>
            </xsl:for-each>
        </audit:table>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                  §1.3.1  Ultimate Parent Entity               -->
    <!-- ============================================================ -->
    <xsl:template name="section-1-3-1">
        <xsl:param name="upe"/>
        <xsl:param name="excluded"/>
        <xsl:variable name="id" select="$upe/*[local-name()='ID']"/>
        <audit:table shape="kv">
            <audit:row label="UPE Jurisdiction">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$id/*[local-name()='ResCountryCode']"/></xsl:call-template>
                    <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                    <audit:value><xsl:value-of select="$id/*[local-name()='ResCountryCode']"/></audit:value>
                </audit:cell>
            </audit:row>
            <xsl:for-each select="$id/*[local-name()='Rules']">
                <audit:row label="Applicable rules"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                    <audit:cell><xsl:call-template name="put-xpath-rel"/>
                        <audit:type><xsl:call-template name="enum-rules"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="."/></audit:value>
                    </audit:cell>
                </audit:row>
            </xsl:for-each>
            <audit:row label="Name of the UPE">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$id/*[local-name()='Name']"/></xsl:call-template>
                    <audit:type><audit:string minLength="1" maxLength="200"/></audit:type>
                    <audit:value><xsl:value-of select="$id/*[local-name()='Name']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="TIN of the UPE">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$id/*[local-name()='TIN']"/></xsl:call-template>
                    <audit:type><audit:string maxLength="50"/></audit:type>
                    <audit:value><xsl:value-of select="$id/*[local-name()='TIN']"/></audit:value>
                </audit:cell>
            </audit:row>
            <xsl:for-each select="$id/*[local-name()='GlobeStatus']">
                <audit:row label="Status for GloBE purposes"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                    <audit:cell><xsl:call-template name="put-xpath-rel"/>
                        <audit:type><xsl:call-template name="enum-globe-status"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="."/></audit:value>
                    </audit:cell>
                </audit:row>
            </xsl:for-each>
            <xsl:if test="$excluded">
                <audit:row label="If the UPE is an Excluded Entity - Type">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$upe/*[local-name()='ExcludedUPEStatus']"/></xsl:call-template>
                        <audit:type><xsl:call-template name="enum-excluded-upe-status"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$upe/*[local-name()='ExcludedUPEStatus']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </xsl:if>
            <audit:row label="Art. 10.3.5 Jurisdiction (if any)">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$upe/*[local-name()='Art10.3.5']"/></xsl:call-template>
                    <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="$upe/*[local-name()='Art10.3.5']"/></audit:value>
                </audit:cell>
            </audit:row>
        </audit:table>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                  §1.3.2.1  Constituent Entities                -->
    <!--   Two tables per CE: identification, then ownership (list).    -->
    <!-- ============================================================ -->
    <xsl:template name="section-1-3-2-1">
        <xsl:param name="ce"/>
        <xsl:variable name="id"        select="$ce/*[local-name()='ID']"/>
        <xsl:variable name="ownerships" select="$ce/*[local-name()='Ownership']"/>

        <audit:table shape="kv" title="Identification of the Constituent Entity">
            <audit:row label="Jurisdiction">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$id/*[local-name()='ResCountryCode']"/></xsl:call-template>
                    <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                    <audit:value><xsl:value-of select="$id/*[local-name()='ResCountryCode']"/></audit:value>
                </audit:cell>
            </audit:row>
            <xsl:for-each select="$id/*[local-name()='Rules']">
                <audit:row label="Applicable rules"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                    <audit:cell><xsl:call-template name="put-xpath-rel"/>
                        <audit:type><xsl:call-template name="enum-rules"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="."/></audit:value>
                    </audit:cell>
                </audit:row>
            </xsl:for-each>
            <audit:row label="Name of Constituent Entity">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$id/*[local-name()='Name']"/></xsl:call-template>
                    <audit:type><audit:string minLength="1" maxLength="200"/></audit:type>
                    <audit:value><xsl:value-of select="$id/*[local-name()='Name']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="TIN">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$id/*[local-name()='TIN']"/></xsl:call-template>
                    <audit:type><audit:string maxLength="50"/></audit:type>
                    <audit:value><xsl:value-of select="$id/*[local-name()='TIN']"/></audit:value>
                </audit:cell>
            </audit:row>
            <xsl:for-each select="$id/*[local-name()='GlobeStatus']">
                <audit:row label="Status for GloBE purposes"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                    <audit:cell><xsl:call-template name="put-xpath-rel"/>
                        <audit:type><xsl:call-template name="enum-globe-status"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="."/></audit:value>
                    </audit:cell>
                </audit:row>
            </xsl:for-each>
        </audit:table>

        <audit:table shape="list" title="Ownership structure">
            <audit:cols>
                <audit:col label="Type"/>
                <audit:col label="TIN (for CEs or JV Group members)"/>
                <audit:col label="Ownership interest held (%)"/>
            </audit:cols>
            <xsl:for-each select="$ownerships">
                <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'OwnershipType'"/></xsl:call-template>
                        <audit:type><xsl:call-template name="enum-ownership-type"/></audit:type>
                        <audit:value><xsl:value-of select="*[local-name()='OwnershipType']"/></audit:value>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                        <audit:type><audit:string maxLength="50"/></audit:type>
                        <audit:value><xsl:value-of select="*[local-name()='TIN']"/></audit:value>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'OwnershipPercentage'"/></xsl:call-template>
                        <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                        <audit:value><xsl:value-of select="*[local-name()='OwnershipPercentage']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </xsl:for-each>
        </audit:table>

        <xsl:variable name="qiir" select="$ce/*[local-name()='QIIR']"/>
        <xsl:variable name="qutpr" select="$ce/*[local-name()='QUTPR']"/>
        <xsl:if test="$qiir or $qutpr">
        <audit:table shape="kv" title="QIIR / QUTPR">
            <audit:row label="Parent Entity Status">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$qiir/*[local-name()='POPE-IPE']"/></xsl:call-template>
                    <audit:type><xsl:call-template name="enum-popeipe"/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="$qiir/*[local-name()='POPE-IPE']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Exception in Article 2.1.3 shall apply">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$qiir/*[local-name()='Exception']/*[local-name()='ExceptionRule']/*[local-name()='Art2.1.3']"/></xsl:call-template>
                    <audit:type><audit:boolean/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="$qiir/*[local-name()='Exception']/*[local-name()='ExceptionRule']/*[local-name()='Art2.1.3']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Exception in Article 2.1.5 shall apply">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$qiir/*[local-name()='Exception']/*[local-name()='ExceptionRule']/*[local-name()='Art2.1.5']"/></xsl:call-template>
                    <audit:type><audit:boolean/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="$qiir/*[local-name()='Exception']/*[local-name()='ExceptionRule']/*[local-name()='Art2.1.5']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Identification of the other UPE/POPE required to apply a QIIR (TIN)">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$qiir/*[local-name()='Exception']/*[local-name()='TIN']"/></xsl:call-template>
                    <audit:type><audit:string maxLength="50"/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="$qiir/*[local-name()='Exception']/*[local-name()='TIN']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Initial phase of International Activity (Art. 9.3.1 or 9.3.5(a)) applicable">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$qutpr/*[local-name()='Art9.3']"/></xsl:call-template>
                    <audit:type><audit:boolean/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="$qutpr/*[local-name()='Art9.3']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Aggregate Ownership Interests held by Parent Entities (%)">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$qutpr/*[local-name()='AggOwnership']"/></xsl:call-template>
                    <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="$qutpr/*[local-name()='AggOwnership']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="UPE's Ownership Interests in the CE greater than aggregate Ownership Interests of Parent Entities">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$qutpr/*[local-name()='UPEOwnership']"/></xsl:call-template>
                    <audit:type><audit:boolean/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="$qutpr/*[local-name()='UPEOwnership']"/></audit:value>
                </audit:cell>
            </audit:row>
        </audit:table>
        </xsl:if>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                  §1.3.2.2  Excluded Entities                  -->
    <!-- ============================================================ -->
    <xsl:template name="section-1-3-2-2">
        <xsl:param name="ee"/>
        <audit:table shape="kv">
            <audit:row label="Changes from previous Reporting Fiscal Year">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$ee/*[local-name()='Change']"/></xsl:call-template>
                    <audit:type><audit:boolean/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="$ee/*[local-name()='Change']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Name of the Excluded Entity">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$ee/*[local-name()='Name']"/></xsl:call-template>
                    <audit:type><audit:string minLength="1" maxLength="200"/></audit:type>
                    <audit:value><xsl:value-of select="$ee/*[local-name()='Name']"/></audit:value>
                </audit:cell>
            </audit:row>
            <audit:row label="Type of the Excluded Entity">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$ee/*[local-name()='Type']"/></xsl:call-template>
                    <audit:type><xsl:call-template name="enum-excluded-entity-type"/></audit:type>
                    <audit:value><xsl:value-of select="$ee/*[local-name()='Type']"/></audit:value>
                </audit:cell>
            </audit:row>
        </audit:table>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                  §1.3.3  Changes in corporate structure       -->
    <!--   List shape: one row per OwnershipChange across all CEs.     -->
    <!-- ============================================================ -->
    <xsl:template name="section-1-3-3">
        <xsl:variable name="anyChange" select="$ces/*[local-name()='OwnershipChange']"/>
        <xsl:variable name="unreported" select="$corporateStructure/*[local-name()='UnreportChangeCorpStr']"/>
        <xsl:if test="$anyChange or $unreported">
        <audit:table shape="kv">
            <audit:row label="Changes not reported because they did not affect ETR/Top-up Tax">
                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$corporateStructure/*[local-name()='UnreportChangeCorpStr']"/></xsl:call-template>
                    <audit:type><audit:boolean/></audit:type>
                    <audit:groupType occurrence="1" optional="true"/>
                    <audit:value><xsl:value-of select="$corporateStructure/*[local-name()='UnreportChangeCorpStr']"/></audit:value>
                </audit:cell>
            </audit:row>
        </audit:table>

        <audit:table shape="list" title="Reported changes">
            <audit:cols>
                <audit:col label="Name of the CE (or other Entity / JV)"/>
                <audit:col label="TIN"/>
                <audit:col label="Effective Date of the change"/>
                <audit:col label="GloBE status before change"/>
                <audit:col label="Ownership type before"/>
                <audit:col label="Ownership TIN before"/>
                <audit:col label="Ownership % before"/>
            </audit:cols>
            <xsl:for-each select="$ces/*[local-name()='OwnershipChange']">
                <xsl:variable name="ce"  select=".."/>
                <xsl:variable name="ceP" select="count($ce/preceding-sibling::*[local-name()='CE']) + 1"/>
                <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select=".."/><xsl:with-param name="tail" select="'ID/Name'"/></xsl:call-template>
                        <audit:type><audit:string maxLength="200"/></audit:type>
                        <audit:value><xsl:value-of select="$ce/*[local-name()='ID']/*[local-name()='Name']"/></audit:value>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select=".."/><xsl:with-param name="tail" select="'ID/TIN'"/></xsl:call-template>
                        <audit:type><audit:string maxLength="50"/></audit:type>
                        <audit:value><xsl:value-of select="$ce/*[local-name()='ID']/*[local-name()='TIN']"/></audit:value>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ChangeDate'"/></xsl:call-template>
                        <audit:type><audit:date/></audit:type>
                        <audit:value><xsl:value-of select="*[local-name()='ChangeDate']"/></audit:value>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'PreGlobeStatus'"/></xsl:call-template>
                        <audit:type><xsl:call-template name="enum-globe-status"/></audit:type>
                        <audit:groupType occurrence="unbounded" optional="true"/>
                        <xsl:for-each select="*[local-name()='PreGlobeStatus']">
                            <audit:value><xsl:value-of select="."/></audit:value>
                        </xsl:for-each>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'PreOwnership/OwnershipType'"/></xsl:call-template>
                        <audit:type><xsl:call-template name="enum-ownership-type"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="*[local-name()='PreOwnership']/*[local-name()='OwnershipType']"/></audit:value>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'PreOwnership/TIN'"/></xsl:call-template>
                        <audit:type><audit:string maxLength="50"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="*[local-name()='PreOwnership']/*[local-name()='TIN']"/></audit:value>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'PreOwnership/PreOwnershipPercentage'"/></xsl:call-template>
                        <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="*[local-name()='PreOwnership']/*[local-name()='PreOwnershipPercentage']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </xsl:for-each>
        </audit:table>
        </xsl:if>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                  §1.4  High-level summary                     -->
    <!--   Imbricated breadcrumb: jurisdiction → subgroup? → kv table. -->
    <!--   Each Summary entry becomes one leaf kv table; multiple      -->
    <!--   Summary entries per jurisdiction group under one            -->
    <!--   jurisdiction-instance (Muenchian grouping).                 -->
    <!-- ============================================================ -->
    <xsl:template name="section-1-4">
        <!-- Group by jurisdiction: iterate one Summary per unique jurisdiction name. -->
        <xsl:for-each select="$summaries[generate-id() =
                              generate-id(key('summariesByJurisdiction',
                                              *[local-name()='Jurisdiction']/*[local-name()='JurisdictionName'])[1])]">
            <xsl:variable name="jurName" select="*[local-name()='Jurisdiction']/*[local-name()='JurisdictionName']"/>
            <audit:instance kind="jurisdiction" key="{$jurName}" label="{$jurName}">
                <xsl:for-each select="key('summariesByJurisdiction', $jurName)">
                    <xsl:variable name="sumPos" select="count(preceding-sibling::*[local-name()='Summary']) + 1"/>
                    <xsl:variable name="subgroupEl" select="*[local-name()='Jurisdiction']/*[local-name()='Subgroup']"/>
                    <xsl:choose>
                        <xsl:when test="$subgroupEl">
                            <audit:instance kind="subgroup"
                                            key="{$subgroupEl/*[local-name()='TIN']}"
                                            label="{$subgroupEl/*[local-name()='TIN']}"
                                           ><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <xsl:call-template name="section-1-4-table">
                                    <xsl:with-param name="summary"     select="."/>
                                    <xsl:with-param name="subgroupEl" select="$subgroupEl"/>
                                </xsl:call-template>
                            </audit:instance>
                        </xsl:when>
                        <xsl:otherwise>
                            <audit:instance kind="summary"
                                            key="{$jurName}"
                                            label="{$jurName}"
                                           ><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <xsl:call-template name="section-1-4-table">
                                    <xsl:with-param name="summary"     select="."/>
                                    <xsl:with-param name="subgroupEl" select="/.."/>
                                </xsl:call-template>
                            </audit:instance>
                        </xsl:otherwise>
                    </xsl:choose>
                </xsl:for-each>
            </audit:instance>
        </xsl:for-each>
    </xsl:template>

    <!-- One §1.4 kv table per Summary entry; jurisdiction and subgroup TIN are in
         the surrounding breadcrumb, so they are NOT repeated as rows here. The
         table sits directly under the surrounding <audit:instance> — no inner
         section wrapper — so the user clicks the breadcrumb leaf to see it. -->
    <xsl:template name="section-1-4-table">
        <xsl:param name="summary"/>
        <xsl:param name="subgroupEl"/>
        <audit:table shape="kv">
                <xsl:if test="$subgroupEl">
                    <audit:row label="Type of subgroup">
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Jurisdiction/Subgroup/TypeofSubGroup'"/></xsl:call-template>
                            <audit:type><xsl:call-template name="enum-summary-type-of-subgroup"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$subgroupEl/*[local-name()='TypeofSubGroup']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:if>
                <xsl:for-each select="$summary/*[local-name()='JurWithTaxingRights']">
                    <audit:row label="Jurisdiction(s) with taxing rights"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'JurisdictionName'"/></xsl:call-template>
                            <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='JurisdictionName']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:for-each>
                <audit:row label="Safe harbour or exclusion">
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'SafeHarbour'"/></xsl:call-template>
                        <audit:type><xsl:call-template name="enum-safe-harbour"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$summary/*[local-name()='SafeHarbour']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="ETR range">
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ETRRange'"/></xsl:call-template>
                        <audit:type><audit:string maxLength="50"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$summary/*[local-name()='ETRRange']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Application of SBIE resulted in no Top-up Tax arising">
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'SBIE/NoTut'"/></xsl:call-template>
                        <audit:type><audit:boolean/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$summary/*[local-name()='SBIE']/*[local-name()='NoTut']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Top-up Tax payable (QDMTT)">
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'QDMTTut'"/></xsl:call-template>
                        <audit:type><audit:string maxLength="50"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$summary/*[local-name()='QDMTTut']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Top-up Tax payable (GloBE Rules)">
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'GLoBETut'"/></xsl:call-template>
                        <audit:type><audit:string maxLength="50"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$summary/*[local-name()='GLoBETut']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
    </xsl:template>

    <!-- ============================================================ -->
    <!--           §2  Jurisdictional safe harbours and exclusions     -->
    <!--   Emits an instance per JurisdictionSection (and per SubGroup -->
    <!--   when present). Each leaf instance hosts §2.1, §2.2.1.x,     -->
    <!--   §2.2.2, §2.3.                                                -->
    <!-- ============================================================ -->
    <xsl:template name="section-2-emit">
        <xsl:for-each select="$jurisdictions">
            <xsl:variable name="jurPos"         select="count(preceding-sibling::*[local-name()='JurisdictionSection']) + 1"/>
            <xsl:variable name="jurisdictionEl" select="*[local-name()='Jurisdiction']"/>
            <!-- SubGroup lives at JurisdictionSection/GLoBETax/ETR/SubGroup, not as a direct child. -->
            <xsl:variable name="subgroupEls"    select="*[local-name()='GLoBETax']/*[local-name()='ETR']/*[local-name()='SubGroup']"/>
            <xsl:variable name="globeTax"       select="*[local-name()='GLoBETax']"/>
            <xsl:variable name="jurSection"     select="."/>
            <audit:instance kind="jurisdiction"
                            key="{$jurisdictionEl}"
                            label="{$jurisdictionEl}"
                           ><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                <xsl:choose>
                    <xsl:when test="$subgroupEls">
                        <xsl:for-each select="$subgroupEls">
                            <xsl:variable name="etrPos" select="count(../preceding-sibling::*[local-name()='ETR']) + 1"/>
                            <xsl:variable name="tinEl" select="*[local-name()='TIN']"/>
                            <audit:instance kind="subgroup"
                                            key="{$tinEl}"
                                            label="{$tinEl}"
                                           ><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <xsl:call-template name="section-2-body">
                                    <xsl:with-param name="jurisdiction"  select="$jurisdictionEl"/>
                                    <xsl:with-param name="subgroup"      select="."/>
                                    <xsl:with-param name="jurSection"    select="$jurSection"/>
                                </xsl:call-template>
                            </audit:instance>
                        </xsl:for-each>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:call-template name="section-2-body">
                            <xsl:with-param name="jurisdiction" select="$jurisdictionEl"/>
                            <xsl:with-param name="subgroup"     select="/.."/>
                            <xsl:with-param name="jurSection"   select="$jurSection"/>
                        </xsl:call-template>
                    </xsl:otherwise>
                </xsl:choose>
            </audit:instance>
        </xsl:for-each>

    </xsl:template>

    <!-- Body shared by jurisdiction-level and subgroup-level branches. -->
    <xsl:template name="section-2-body">
        <xsl:param name="jurisdiction"/>
        <xsl:param name="subgroup"/>
        <xsl:param name="jurSection"/>
        <xsl:variable name="matchingSummary"
                      select="$summaries[*[local-name()='Jurisdiction']/*[local-name()='JurisdictionName']=$jurisdiction]"/>
        <xsl:variable name="etrException"
                      select="$jurSection/*[local-name()='GLoBETax']/*[local-name()='ETR']/*[local-name()='ETRStatus']/*[local-name()='ETRException']"/>
        <xsl:variable name="etrComputation"
                      select="$jurSection/*[local-name()='GLoBETax']/*[local-name()='ETR']/*[local-name()='ETRStatus']/*[local-name()='ETRComputation']"/>

        <xsl:call-template name="section-2-1">
            <xsl:with-param name="jurisdiction" select="$jurisdiction"/>
            <xsl:with-param name="subgroup"     select="$subgroup"/>
            <xsl:with-param name="jurSection"   select="$jurSection"/>
        </xsl:call-template>
        <xsl:call-template name="section-2-2-1-1">
            <xsl:with-param name="summary" select="$matchingSummary"/>
        </xsl:call-template>
        <xsl:call-template name="section-2-2-1-2-a">
            <xsl:with-param name="etrComputation" select="$etrComputation"/>
        </xsl:call-template>
        <xsl:call-template name="section-2-2-1-3-a">
            <xsl:with-param name="etrException" select="$etrException"/>
        </xsl:call-template>
        <xsl:call-template name="section-2-2-1-3-b">
            <xsl:with-param name="etrException" select="$etrException"/>
        </xsl:call-template>
        <xsl:call-template name="section-2-2-2">
            <xsl:with-param name="etrException" select="$etrException"/>
        </xsl:call-template>
        <xsl:call-template name="section-2-3">
            <xsl:with-param name="jurSection" select="$jurSection"/>
        </xsl:call-template>
    </xsl:template>

    <!-- §2.1 — Characteristics of the jurisdiction -->
    <xsl:template name="section-2-1">
        <xsl:param name="jurisdiction"/>
        <xsl:param name="subgroup"/>
        <xsl:param name="jurSection"/>
        <audit:section id="2.1" title="Characteristics of the jurisdiction">
            <audit:table shape="kv">
                <audit:row label="Name of the jurisdiction">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$jurisdiction"/></xsl:call-template>
                        <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                        <audit:value><xsl:value-of select="$jurisdiction"/></audit:value>
                    </audit:cell>
                </audit:row>
                <xsl:if test="$subgroup">
                    <xsl:for-each select="$subgroup/*[local-name()='TypeofSubGroup']">
                        <audit:row label="Type of subgroup"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                            <audit:cell><xsl:call-template name="put-xpath-rel"/>
                                <audit:type><xsl:call-template name="enum-type-of-subgroup"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="."/></audit:value>
                            </audit:cell>
                        </audit:row>
                    </xsl:for-each>
                    <audit:row label="Identification of subgroup (TIN)">
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                            <audit:type><audit:string maxLength="50"/></audit:type>
                            <audit:value><xsl:value-of select="$subgroup/*[local-name()='TIN']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:if>
                <xsl:for-each select="$jurSection/*[local-name()='JurWithTaxingRights']">
                    <audit:row label="Jurisdiction(s) with taxing rights"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'JurisdictionName'"/></xsl:call-template>
                            <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='JurisdictionName']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="Existence of reportable differences"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ReportDifference'"/></xsl:call-template>
                            <audit:type><audit:boolean/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="boolean(*[local-name()='ReportDifference'])"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:for-each>
            </audit:table>
        </audit:section>
    </xsl:template>

    <!-- §2.2.1.1 — Safe harbour election -->
    <xsl:template name="section-2-2-1-1">
        <xsl:param name="summary"/>
        <xsl:if test="$summary/*[local-name()='SafeHarbour']">
        <xsl:variable name="sumPos" select="count($summary[1]/preceding-sibling::*[local-name()='Summary']) + 1"/>
        <audit:section id="2.2.1.1" title="Safe harbour election">
            <audit:table shape="kv">
                <audit:row label="Safe Harbour elected">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$summary/*[local-name()='SafeHarbour']"/></xsl:call-template>
                        <audit:type><xsl:call-template name="enum-safe-harbour"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$summary/*[local-name()='SafeHarbour']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §2.2.1.2.a — Simplified Calculation for Non-material Constituent Entities
         (grid shape: 4 year rows × 2 metric cols) -->
    <xsl:template name="section-2-2-1-2-a">
        <xsl:param name="etrComputation"/>
        <xsl:variable name="nmce"   select="$etrComputation/*[local-name()='Non-MaterialCE']"/>
        <xsl:variable name="rfy"    select="$nmce/*[local-name()='RFY']"/>
        <xsl:variable name="rfy1"   select="$nmce/*[local-name()='RFY-1']"/>
        <xsl:variable name="rfy2"   select="$nmce/*[local-name()='RFY-2']"/>
        <xsl:variable name="avg"    select="$nmce/*[local-name()='Average']"/>
        <xsl:if test="$nmce">
        <audit:section id="2.2.1.2.a" title="Simplified Calculation for Non-material Constituent Entities">
            <audit:table shape="grid">
                <audit:cols>
                    <audit:col label="Total Revenue of all NMCEs in the jurisdiction"/>
                    <audit:col label="Aggregate Simplified Tax of all NMCEs in the jurisdiction"/>
                </audit:cols>
                <audit:row label="Reporting Fiscal Year">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$rfy/*[local-name()='TotalRevenue']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$rfy/*[local-name()='TotalRevenue']"/></audit:value>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$rfy/*[local-name()='AggregateSimplified']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$rfy/*[local-name()='AggregateSimplified']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="1st preceding Fiscal Year (if applicable)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$rfy1/*[local-name()='TotalRevenue']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$rfy1/*[local-name()='TotalRevenue']"/></audit:value>
                    </audit:cell>
                    <audit:fixed>n.a.</audit:fixed>
                </audit:row>
                <audit:row label="2nd preceding Fiscal Year (if applicable)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$rfy2/*[local-name()='TotalRevenue']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$rfy2/*[local-name()='TotalRevenue']"/></audit:value>
                    </audit:cell>
                    <audit:fixed>n.a.</audit:fixed>
                </audit:row>
                <audit:row label="Average of the three Fiscal Years (if applicable)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$avg/*[local-name()='TotalRevenue']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$avg/*[local-name()='TotalRevenue']"/></audit:value>
                    </audit:cell>
                    <audit:fixed>n.a.</audit:fixed>
                </audit:row>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §2.2.1.3.a — Transitional CbCR safe harbour -->
    <xsl:template name="section-2-2-1-3-a">
        <xsl:param name="etrException"/>
        <xsl:variable name="cbcr" select="$etrException/*[local-name()='TransitionalCbCRSafeHarbour']"/>
        <xsl:if test="$cbcr">
        <audit:section id="2.2.1.3.a" title="Transitional CbCR safe harbour">
            <audit:table shape="kv">
                <audit:row label="Total Revenue">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$cbcr/*[local-name()='Revenue']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$cbcr/*[local-name()='Revenue']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Profit (Loss) before Income Tax">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$cbcr/*[local-name()='Profit']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$cbcr/*[local-name()='Profit']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Simplified Covered Taxes">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$cbcr/*[local-name()='IncomeTax']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$cbcr/*[local-name()='IncomeTax']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §2.2.1.3.b — Transitional UTPR safe harbour -->
    <xsl:template name="section-2-2-1-3-b">
        <xsl:param name="etrException"/>
        <xsl:variable name="utpr" select="$etrException/*[local-name()='UTPRSafeHarbour']"/>
        <xsl:if test="$utpr">
        <audit:section id="2.2.1.3.b" title="Transitional UTPR safe harbour">
            <audit:table shape="kv">
                <audit:row label="Corporate income tax rate">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$utpr/*[local-name()='CITRate']"/></xsl:call-template>
                        <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$utpr/*[local-name()='CITRate']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §2.2.2 — Election for de minimis exclusion (stub) -->
    <xsl:template name="section-2-2-2">
        <xsl:param name="etrException"/>
        <xsl:variable name="deminimis" select="$etrException/*[local-name()='Deminimis-SimplifiedNMCECalc']"/>
        <xsl:variable name="fd"  select="$deminimis/*[local-name()='FinancialData']"/>
        <xsl:variable name="avg" select="$deminimis/*[local-name()='Average']"/>
        <xsl:if test="$deminimis">
        <audit:section id="2.2.2" title="Election for de minimis exclusion">
            <audit:table shape="kv">
                <audit:row label="Basis of the election">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$deminimis/*[local-name()='Basis']"/></xsl:call-template>
                        <audit:type><xsl:call-template name="enum-deminimis-basis"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$deminimis/*[local-name()='Basis']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
            <audit:table shape="grid" title="De minimis computation">
                <audit:cols>
                    <audit:col label="Revenue (Financial Accounts)" optional="true"/>
                    <audit:col label="GloBE Revenue"/>
                    <audit:col label="Financial Accounting Net Income (or Loss)"/>
                    <audit:col label="GloBE Income (or Loss)"/>
                </audit:cols>
                <xsl:variable name="fdLabels" select="'Reporting Fiscal Year|1st preceding Fiscal Year (if applicable)|2nd preceding Fiscal Year (if applicable)'"/>
                <xsl:for-each select="$fd">
                    <xsl:variable name="pos" select="position()"/>
                    <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <xsl:attribute name="label">
                            <xsl:choose>
                                <xsl:when test="$pos=1">Reporting Fiscal Year</xsl:when>
                                <xsl:when test="$pos=2">1st preceding Fiscal Year (if applicable)</xsl:when>
                                <xsl:otherwise>2nd preceding Fiscal Year (if applicable)</xsl:otherwise>
                            </xsl:choose>
                        </xsl:attribute>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Revenue'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='Revenue']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'GlobeRevenue'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='GlobeRevenue']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'FANIL'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='FANIL']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'NetGlobeIncome'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='NetGlobeIncome']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:for-each>
                <xsl:if test="$avg">
                <audit:row label="Average of the three Fiscal Years (if applicable)"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"><xsl:with-param name="node" select="$avg"/></xsl:call-template></xsl:attribute>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="$avg"/><xsl:with-param name="tail" select="'Revenue'"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$avg/*[local-name()='Revenue']"/></audit:value>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="$avg"/><xsl:with-param name="tail" select="'GlobeRevenue'"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:value><xsl:value-of select="$avg/*[local-name()='GlobeRevenue']"/></audit:value>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="$avg"/><xsl:with-param name="tail" select="'FANIL'"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:value><xsl:value-of select="$avg/*[local-name()='FANIL']"/></audit:value>
                    </audit:cell>
                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="$avg"/><xsl:with-param name="tail" select="'NetGlobeIncome'"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:value><xsl:value-of select="$avg/*[local-name()='NetGlobeIncome']"/></audit:value>
                    </audit:cell>
                </audit:row>
                </xsl:if>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §2.3 — MNE Group in the initial phase of international activity (stub) -->
    <xsl:template name="section-2-3">
        <xsl:param name="jurSection"/>
        <xsl:variable name="initial" select="$jurSection/*[local-name()='GLoBETax']/*[local-name()='InitialIntActivity']"/>
        <xsl:variable name="refJur"  select="$initial/*[local-name()='ReferenceJurisdiction']"/>
        <xsl:if test="$initial">
        <audit:section id="2.3" title="MNE Group in the initial phase of international activity">
            <audit:table shape="kv">
                <audit:row label="First day of the First Fiscal Year in which the MNE Group originally came within the scope of GloBE">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$initial/*[local-name()='StartDate']"/></xsl:call-template>
                        <audit:type><audit:date/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$initial/*[local-name()='StartDate']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Reference Jurisdiction">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$refJur/*[local-name()='ResCountryCode']"/></xsl:call-template>
                        <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$refJur/*[local-name()='ResCountryCode']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Net Book Value of Tangible Assets in Reference Jurisdiction (Fiscal Year of original entry)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$refJur/*[local-name()='TangibleAssetValue']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$refJur/*[local-name()='TangibleAssetValue']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>

            <audit:table shape="list" title="Tangible Assets of Constituent Entities located outside the Reference Jurisdiction (Fiscal Year of original entry)">
                <audit:cols>
                    <audit:col label="Jurisdiction"/>
                    <audit:col label="Net Book Value of Tangible Assets"/>
                </audit:cols>
                <xsl:for-each select="$initial/*[local-name()='OtherJurisdiction']">
                    <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ResCountryCode'"/></xsl:call-template>
                            <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                            <audit:groupType occurrence="5" optional="false"/>
                            <xsl:for-each select="*[local-name()='ResCountryCode']">
                                <audit:value><xsl:value-of select="."/></audit:value>
                            </xsl:for-each>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TangibleAssetValue'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='TangibleAssetValue']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:for-each>
            </audit:table>

            <audit:table shape="kv">
                <audit:row label="Number of jurisdictions where the MNE Group has Constituent Entities during the Reporting Fiscal Year">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$initial/*[local-name()='RFYNumberOfJurisdictions']"/></xsl:call-template>
                        <audit:type><audit:integer/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$initial/*[local-name()='RFYNumberOfJurisdictions']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Sum of the Net Book Values of Tangible Assets of all Constituent Entities located in other jurisdictions (Reporting Fiscal Year)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$initial/*[local-name()='RFYSumTangibleAssetValue']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$initial/*[local-name()='RFYSumTangibleAssetValue']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- ============================================================ -->
    <!--           §3  GloBE Computations                              -->
    <!--   One instance per jurisdiction × subgroup. Each instance     -->
    <!--   hosts §3.1, §3.2.1, §3.2.1.1, §3.2.1.2 (a, b, c),           -->
    <!--   §3.2.2, §3.2.3, §3.2.4, §3.3.1, §3.3.2.                    -->
    <!-- ============================================================ -->
    <xsl:template name="section-3-emit">
        <xsl:for-each select="$jurisdictions[*[local-name()='GLoBETax']/*[local-name()='ETR']/*[local-name()='ETRStatus']/*[local-name()='ETRComputation']/*[local-name()='OverallComputation']/*]">
            <xsl:variable name="jurPos"         select="count(preceding-sibling::*[local-name()='JurisdictionSection']) + 1"/>
            <xsl:variable name="jurisdictionEl" select="*[local-name()='Jurisdiction']"/>
            <!-- SubGroup lives at JurisdictionSection/GLoBETax/ETR/SubGroup, not as a direct child. -->
            <xsl:variable name="subgroupEls"    select="*[local-name()='GLoBETax']/*[local-name()='ETR']/*[local-name()='SubGroup']"/>
            <xsl:variable name="jurSection"     select="."/>
            <audit:instance kind="jurisdiction"
                            key="{$jurisdictionEl}"
                            label="{$jurisdictionEl}"
                           ><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                <xsl:choose>
                    <xsl:when test="$subgroupEls">
                        <xsl:for-each select="$subgroupEls">
                            <xsl:variable name="etrPos" select="count(../preceding-sibling::*[local-name()='ETR']) + 1"/>
                            <xsl:variable name="tinEl" select="*[local-name()='TIN']"/>
                            <audit:instance kind="subgroup"
                                            key="{$tinEl}"
                                            label="{$tinEl}"
                                           ><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <xsl:call-template name="section-3-body">
                                    <xsl:with-param name="jurisdiction" select="$jurisdictionEl"/>
                                    <xsl:with-param name="subgroup"     select="."/>
                                    <xsl:with-param name="jurSection"   select="$jurSection"/>
                                </xsl:call-template>
                            </audit:instance>
                        </xsl:for-each>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:call-template name="section-3-body">
                            <xsl:with-param name="jurisdiction" select="$jurisdictionEl"/>
                            <xsl:with-param name="subgroup"     select="/.."/>
                            <xsl:with-param name="jurSection"   select="$jurSection"/>
                        </xsl:call-template>
                    </xsl:otherwise>
                </xsl:choose>
            </audit:instance>
        </xsl:for-each>
    </xsl:template>

    <xsl:template name="section-3-body">
        <xsl:param name="jurisdiction"/>
        <xsl:param name="subgroup"/>
        <xsl:param name="jurSection"/>
        <xsl:variable name="etr"
                      select="$jurSection/*[local-name()='GLoBETax']/*[local-name()='ETR'][*[local-name()='ETRStatus']/*[local-name()='ETRComputation']/*[local-name()='OverallComputation']/*][1]"/>
        <xsl:variable name="etrComputation"
                      select="$etr/*[local-name()='ETRStatus']/*[local-name()='ETRComputation']"/>
        <xsl:variable name="overall" select="$etrComputation/*[local-name()='OverallComputation']"/>
        <xsl:variable name="jurElection" select="$etr/*[local-name()='Election']"/>
        <xsl:variable name="lowTax" select="$jurSection/*[local-name()='LowTaxJurisdiction']"/>

        <xsl:call-template name="section-3-1">
            <xsl:with-param name="jurisdiction" select="$jurisdiction"/>
            <xsl:with-param name="subgroup"     select="$subgroup"/>
            <xsl:with-param name="overall"      select="$overall"/>
            <xsl:with-param name="jurSection"   select="$jurSection"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-2-1">
            <xsl:with-param name="overall" select="$overall"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-2-1-1">
            <xsl:with-param name="overall" select="$overall"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-2-1-2-a">
            <xsl:with-param name="overall" select="$overall"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-2-1-2-b">
            <xsl:with-param name="overall" select="$overall"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-2-1-2-c">
            <xsl:with-param name="overall" select="$overall"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-2-2">
            <xsl:with-param name="overall" select="$overall"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-2-3">
            <xsl:with-param name="jurElection" select="$jurElection"/>
            <xsl:with-param name="overall"     select="$overall"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-2-4">
            <xsl:with-param name="etrComputation" select="$etrComputation"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-3-1">
            <xsl:with-param name="overall" select="$overall"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-3-2">
            <xsl:with-param name="overall" select="$overall"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-3-3">
            <xsl:with-param name="overall" select="$overall"/>
        </xsl:call-template>
        <xsl:call-template name="section-3-4">
            <xsl:with-param name="lowTax"     select="$lowTax"/>
            <xsl:with-param name="jurisdiction" select="$jurisdiction"/>
        </xsl:call-template>
    </xsl:template>

    <!-- §3.1 — Characteristics of the jurisdiction (high-level numbers) -->
    <xsl:template name="section-3-1">
        <xsl:param name="jurisdiction"/>
        <xsl:param name="subgroup"/>
        <xsl:param name="overall"/>
        <xsl:param name="jurSection"/>
        <xsl:variable name="repDiff" select="$jurSection/*[local-name()='JurWithTaxingRights']/*[local-name()='ReportDifference'][1]"/>
        <xsl:variable name="adjCtDiff" select="$repDiff/*[local-name()='AdjCoveredTaxDifference']"/>
        <audit:section id="3.1" title="Characteristics of the jurisdiction">
            <audit:table shape="kv">
                <audit:row label="Name of the jurisdiction">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$jurisdiction"/></xsl:call-template>
                        <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                        <audit:value><xsl:value-of select="$jurisdiction"/></audit:value>
                    </audit:cell>
                </audit:row>
                <xsl:if test="$subgroup">
                    <xsl:for-each select="$subgroup/*[local-name()='TypeofSubGroup']">
                        <audit:row label="Type of subgroup"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                            <audit:cell><xsl:call-template name="put-xpath-rel"/>
                                <audit:type><xsl:call-template name="enum-type-of-subgroup"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="."/></audit:value>
                            </audit:cell>
                        </audit:row>
                    </xsl:for-each>
                    <audit:row label="Identification of subgroup (TIN)">
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                            <audit:type><audit:string maxLength="50"/></audit:type>
                            <audit:value><xsl:value-of select="$subgroup/*[local-name()='TIN']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:if>
                <xsl:for-each select="$jurSection/*[local-name()='JurWithTaxingRights']">
                    <audit:row label="Jurisdictions with taxing rights"><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'JurisdictionName'"/></xsl:call-template>
                            <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='JurisdictionName']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:for-each>
                <audit:row label="ETR (effective tax rate)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='ETRRate']"/></xsl:call-template>
                        <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='ETRRate']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Adjusted Covered Taxes">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='AdjustedCoveredTax']/*[local-name()='Total']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='AdjustedCoveredTax']/*[local-name()='Total']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Net GloBE Income or Loss">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='NetGlobeIncome']/*[local-name()='Total']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='NetGlobeIncome']/*[local-name()='Total']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Substance-based Income Exclusion">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='SubstanceExclusion']/*[local-name()='Total']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='SubstanceExclusion']/*[local-name()='Total']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Additional Current Top-up Tax">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$repDiff/*[local-name()='AddCurrentTuTDifference']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$repDiff/*[local-name()='AddCurrentTuTDifference']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Top-up Tax amount under domestic legislation">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='QDMTT']/*[local-name()='Amount']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='QDMTT']/*[local-name()='Amount']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Elections (reportable difference)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$repDiff/*[local-name()='ElectionsDifference']"/></xsl:call-template>
                        <audit:type><audit:string maxLength="4000"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$repDiff/*[local-name()='ElectionsDifference']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Aggregate current tax expense (after Article 4.3 allocations)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$adjCtDiff/*[local-name()='AggCurrentTaxExpense']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$adjCtDiff/*[local-name()='AggCurrentTaxExpense']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Qualified Refundable / Marketable Transferable Tax Credits (tax expense)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$adjCtDiff/*[local-name()='QRTCExpense']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$adjCtDiff/*[local-name()='QRTCExpense']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Other tax credits (tax expense)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$adjCtDiff/*[local-name()='OtherTaxCredits']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$adjCtDiff/*[local-name()='OtherTaxCredits']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Deferred tax expense amount">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$adjCtDiff/*[local-name()='DeferTaxExpense']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$adjCtDiff/*[local-name()='DeferTaxExpense']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Qualified Refundable / Marketable Transferable Tax Credits (income)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$repDiff/*[local-name()='QRTCIncome']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$repDiff/*[local-name()='QRTCIncome']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Excess Negative Tax Expense Carry Forward">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$repDiff/*[local-name()='ExcessNegTaxCarryForw']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$repDiff/*[local-name()='ExcessNegTaxCarryForw']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Transition Rules">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$repDiff/*[local-name()='TransitionDifference']"/></xsl:call-template>
                        <audit:type><audit:boolean/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$repDiff/*[local-name()='TransitionDifference']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
        </audit:section>
    </xsl:template>

    <!-- §3.2.1 — ETR (grid 1×5: FANIL · Net GloBE Income · Income tax expense · Adjusted Covered Taxes · ETR) -->
    <xsl:template name="section-3-2-1">
        <xsl:param name="overall"/>
        <xsl:if test="$overall">
        <audit:section id="3.2.1" title="ETR">
            <audit:table shape="kv">
                <audit:row label="a. Financial Accounting Net Income or Loss">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='FANIL']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='FANIL']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="b. Net GloBE Income or Loss [A]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='NetGlobeIncome']/*[local-name()='Total']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='NetGlobeIncome']/*[local-name()='Total']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="c. Income tax expense">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='IncomeTaxExpense']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='IncomeTaxExpense']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="d. Adjusted Covered Taxes [B]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='AdjustedCoveredTax']/*[local-name()='Total']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='AdjustedCoveredTax']/*[local-name()='Total']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="e. ETR [C]=[B]/[A]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='ETRRate']"/></xsl:call-template>
                        <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='ETRRate']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §3.2.1.1 — Computation of GloBE Income (Loss) -->
    <xsl:template name="section-3-2-1-1">
        <xsl:param name="overall"/>
        <xsl:variable name="netGI" select="$overall/*[local-name()='NetGlobeIncome']"/>
        <xsl:if test="$netGI or $overall/*[local-name()='AdjustedFANIL']">
        <audit:section id="3.2.1.1" title="Computation of GloBE Income (Loss)">
            <audit:table shape="kv">
                <audit:row label="Aggregate FANIL (after allocations in Articles 3.4 and 3.5)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='AdjustedFANIL']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='AdjustedFANIL']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Net GloBE Income (Loss) of the Jurisdiction">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$netGI/*[local-name()='Total']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$netGI/*[local-name()='Total']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>

            <audit:table shape="list" title="Adjustments (Article 3.2.1 and 3.2.x)">
                <audit:cols>
                    <audit:col label="Adjustment item code"/>
                    <audit:col label="Net amount"/>
                </audit:cols>
                <xsl:for-each select="$netGI/*[local-name()='Adjustments']">
                    <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AdjustmentItem'"/></xsl:call-template>
                            <audit:type><audit:string maxLength="20"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='AdjustmentItem']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Amount'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='Amount']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:for-each>
            </audit:table>

            <xsl:variable name="shipping" select="$netGI/*[local-name()='IntShippingIncome']"/>
            <xsl:if test="$shipping">
            <audit:table shape="kv" title="International Shipping Income exclusion (Article 3.3)">
                <audit:row label="Total International Shipping Income exclusion">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$shipping/*[local-name()='Total']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$shipping/*[local-name()='Total']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="International Shipping Income (net)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$shipping/*[local-name()='TotalIntShipIncome']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$shipping/*[local-name()='TotalIntShipIncome']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="50% cap on Qualified Ancillary Shipping Income">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$shipping/*[local-name()='FiftyPercentCap']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$shipping/*[local-name()='FiftyPercentCap']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Total Qualified Ancillary Shipping Income">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$shipping/*[local-name()='TotalQualifiedAncIncome']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$shipping/*[local-name()='TotalQualifiedAncIncome']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Excess over the cap (if any)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$shipping/*[local-name()='ExcessOfCap']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$shipping/*[local-name()='ExcessOfCap']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
            </xsl:if>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §3.2.1.2 (a) — Total amount of Adjusted Covered Taxes -->
    <xsl:template name="section-3-2-1-2-a">
        <xsl:param name="overall"/>
        <xsl:variable name="act" select="$overall/*[local-name()='AdjustedCoveredTax']"/>
        <xsl:if test="$act">
        <audit:section id="3.2.1.2.a" title="Total amount of Adjusted Covered Taxes">
            <audit:table shape="kv">
                <audit:row label="Aggregate Current tax expense (after Article 4.3 allocations)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='IncomeTaxExpense']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='IncomeTaxExpense']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Aggregate Current Tax expense (Adjusted Covered Tax basis)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$act/*[local-name()='AggregrateCurrentTax']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$act/*[local-name()='AggregrateCurrentTax']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Adjusted Covered Taxes (Total)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$act/*[local-name()='Total']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$act/*[local-name()='Total']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>

            <audit:table shape="list" title="Adjustments to Covered Taxes">
                <audit:cols>
                    <audit:col label="Adjustment item code"/>
                    <audit:col label="Net amount"/>
                </audit:cols>
                <xsl:for-each select="$act/*[local-name()='Adjustments']">
                    <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AdjustmentItem'"/></xsl:call-template>
                            <audit:type><audit:string maxLength="20"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='AdjustmentItem']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Amount'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='Amount']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:for-each>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §3.2.1.2 (b) — Excess Negative Tax Expense Carry-forward -->
    <xsl:template name="section-3-2-1-2-b">
        <xsl:param name="overall"/>
        <xsl:variable name="ent" select="$overall/*[local-name()='ExcessNegTaxExpense']"/>
        <xsl:if test="$ent">
        <audit:section id="3.2.1.2.b" title="Excess Negative Tax Expense Carry-forward">
            <audit:table shape="kv">
                <audit:row label="Balance from prior years [A]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$ent/*[local-name()='PriorYearBalance']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$ent/*[local-name()='PriorYearBalance']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Generated in the Reporting Fiscal Year [B]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$ent/*[local-name()='GeneratedInRFY']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$ent/*[local-name()='GeneratedInRFY']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Utilised for the Reporting Fiscal Year [C]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$ent/*[local-name()='UtilizedInRFY']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$ent/*[local-name()='UtilizedInRFY']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Remaining for subsequent years [D]=[A]+[B]-[C]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$ent/*[local-name()='Remaining']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$ent/*[local-name()='Remaining']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §3.2.1.2 (c) — Transitional Blended CFC Regime calculation -->
    <xsl:template name="section-3-2-1-2-c">
        <xsl:param name="overall"/>
        <xsl:variable name="cfc" select="$overall/*[local-name()='AdjustedCoveredTax']/*[local-name()='TransBlendCFC']"/>
        <xsl:if test="$cfc">
        <audit:section id="3.2.1.2.c" title="Transitional Blended CFC Regime">
            <audit:table shape="list">
                <audit:cols>
                    <audit:col label="CFC Jurisdiction" rowKey="true"/>
                    <audit:col label="Country code"/>
                    <audit:col label="Subgroup TIN"/>
                    <audit:col label="Aggregated taxes allocated"/>
                </audit:cols>
                <xsl:for-each select="$cfc/*[local-name()='CFCJur']">
                    <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <audit:fixed><xsl:if test="normalize-space(*[local-name()='Jurisdiction']) != ''"><xsl:value-of select="concat('country:', normalize-space(*[local-name()='Jurisdiction']))"/></xsl:if></audit:fixed>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Jurisdiction'"/></xsl:call-template>
                            <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='Jurisdiction']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Allocation/SubGroupTIN'"/></xsl:call-template>
                            <audit:type><audit:string maxLength="50"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='Allocation']/*[local-name()='SubGroupTIN']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Allocation/AggAllocTax'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='Allocation']/*[local-name()='AggAllocTax']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:for-each>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §3.2.2 — Deferred Tax adjustments (high-level summary) -->
    <xsl:template name="section-3-2-2">
        <xsl:param name="overall"/>
        <xsl:variable name="dta" select="$overall/*[local-name()='AdjustedCoveredTax']/*[local-name()='DeferTaxAdjustAmt']"/>
        <xsl:variable name="recast" select="$dta/*[local-name()='Recast']"/>
        <xsl:variable name="recapture" select="$dta/*[local-name()='Adjustments']/*[local-name()='RecaptureDeferred'][1]"/>
        <xsl:variable name="aggDTL" select="$recapture/*[local-name()='AggregateDTL']"/>
        <xsl:if test="$dta">
        <audit:section id="3.2.2" title="Jurisdictional computations relating to deferred tax accounting">
            <audit:section id="3.2.2.1" title="Deferred Tax adjustments">
            <audit:table shape="kv">
                <audit:row label="Deferred tax expense in financial accounts [A]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$dta/*[local-name()='DefTaxAmt']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$dta/*[local-name()='DefTaxAmt']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="DT expense related to assets with different GloBE carrying value [B]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$dta/*[local-name()='DiffCarryValue']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$dta/*[local-name()='DiffCarryValue']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="DT expense based on GloBE carrying value [C]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$dta/*[local-name()='GLoBEValue']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$dta/*[local-name()='GLoBEValue']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Before-recast deferred tax expense [D]=[A]-[B]+[C]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$dta/*[local-name()='BefRecastAdjust']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$dta/*[local-name()='BefRecastAdjust']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Total amount of adjustments [E]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$dta/*[local-name()='TotalAdjust']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$dta/*[local-name()='TotalAdjust']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Pre-recast deferred tax expense [F]=[D]+[E]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$dta/*[local-name()='PreRecast']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$dta/*[local-name()='PreRecast']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Recast adjustment – higher of values [G]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$recast/*[local-name()='Higher']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$recast/*[local-name()='Higher']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Recast adjustment – lower of values [H]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$recast/*[local-name()='Lower']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$recast/*[local-name()='Lower']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Total Deferred Tax Adjustment Amount [I]">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$dta/*[local-name()='Total']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$dta/*[local-name()='Total']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>

            <xsl:if test="$dta/*[local-name()='Adjustments']/*[local-name()='AdjustmentItem']">
            <audit:table shape="list" title="Breakdown of the adjustments to deferred tax expense">
                <audit:cols>
                    <audit:col label="Adjustment item code"/>
                    <audit:col label="Net amount"/>
                </audit:cols>
                <xsl:for-each select="$dta/*[local-name()='Adjustments'][*[local-name()='AdjustmentItem']]">
                    <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AdjustmentItem'"/></xsl:call-template>
                            <audit:type><audit:string maxLength="20"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='AdjustmentItem']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Amount'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='Amount']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:for-each>
            </audit:table>
            </xsl:if>
            </audit:section>

            <xsl:if test="$recapture">
            <audit:section id="3.2.2.2" title="Recapture mechanism">
                <audit:table shape="kv" title="Annual amount of DTLs subject to recapture rule">
                    <audit:row label="Amount of DTLs subject to recapture rule claimed in the fifth Fiscal Year preceding the RFY">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$recapture/*[local-name()='DTLRFYMinus5']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$recapture/*[local-name()='DTLRFYMinus5']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="Amount of Recaptured Deferred Tax Liability determined in the RFY in relation to the fifth preceding FY">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$recapture/*[local-name()='RecapDTLRFYMinus5']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$recapture/*[local-name()='RecapDTLRFYMinus5']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="Amount of DTLs subject to recapture rule claimed for the Reporting Fiscal Year">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$recapture/*[local-name()='DTLRFY']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$recapture/*[local-name()='DTLRFY']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </audit:table>
                <audit:table shape="grid" title="Aggregate DTL recapture accounts">
                    <audit:cols>
                        <audit:col label="Amount of pre-Transition Year DTLs"/>
                        <audit:col label="Amount of Outstanding Balance"/>
                        <audit:col label="Amount of Unjustified Balance"/>
                    </audit:cols>
                    <audit:row label="Reporting Fiscal Year">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$aggDTL/*[local-name()='ReportingFiscalYear']/*[local-name()='AmountPreTransition']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$aggDTL/*[local-name()='ReportingFiscalYear']/*[local-name()='AmountPreTransition']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$aggDTL/*[local-name()='ReportingFiscalYear']/*[local-name()='AmountOutBalance']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$aggDTL/*[local-name()='ReportingFiscalYear']/*[local-name()='AmountOutBalance']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$aggDTL/*[local-name()='ReportingFiscalYear']/*[local-name()='AmountUnjustified']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$aggDTL/*[local-name()='ReportingFiscalYear']/*[local-name()='AmountUnjustified']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="Prior Fiscal Year">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$aggDTL/*[local-name()='PriorFiscalYear']/*[local-name()='AmountPreTransition']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$aggDTL/*[local-name()='PriorFiscalYear']/*[local-name()='AmountPreTransition']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$aggDTL/*[local-name()='PriorFiscalYear']/*[local-name()='AmountOutBalance']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$aggDTL/*[local-name()='PriorFiscalYear']/*[local-name()='AmountOutBalance']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$aggDTL/*[local-name()='PriorFiscalYear']/*[local-name()='AmountUnjustified']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$aggDTL/*[local-name()='PriorFiscalYear']/*[local-name()='AmountUnjustified']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </audit:table>
            </audit:section>
            </xsl:if>

            <xsl:if test="$dta/*[local-name()='Transition']">
            <audit:section id="3.2.2.3" title="Transition rules">
                <audit:table shape="list" title="Application of Articles 9.1.1, 9.1.2 and 9.1.3">
                    <audit:cols>
                        <audit:col label="Transition Year"/>
                        <audit:col label="DT liabilities at beginning of Transition Year" optional="true"/>
                        <audit:col label="DT liabilities recast at the Minimum Rate" optional="true"/>
                        <audit:col label="DT assets at beginning of Transition Year" optional="true"/>
                        <audit:col label="DT assets recast at the Minimum Rate" optional="true"/>
                        <audit:col label="DT assets arising from excluded items (Art 9.1.2)" optional="true"/>
                        <audit:col label="DT assets taken into account for GloBE [Total]" optional="true"/>
                        <audit:col label="Disposal: jurisdiction" optional="true"/>
                        <audit:col label="Disposal: tax paid" optional="true"/>
                        <audit:col label="Disposal: net DTA/DTL in accounts" optional="true"/>
                        <audit:col label="Disposal: carrying value for GloBE" optional="true"/>
                        <audit:col label="Disposal: net DTA/DTL for GloBE" optional="true"/>
                    </audit:cols>
                    <xsl:for-each select="$dta/*[local-name()='Transition']">
                        <xsl:variable name="dtAssets" select="*[local-name()='DeferredTaxAssets']"/>
                        <xsl:variable name="disp" select="*[local-name()='Disposal']"/>
                        <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Year'"/></xsl:call-template>
                                <audit:type><audit:date/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='Year']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'DeferredTaxLiabilityStart'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="*[local-name()='DeferredTaxLiabilityStart']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'DeferredTaxLiabilityRecast'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="*[local-name()='DeferredTaxLiabilityRecast']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'DeferredTaxAssets/DeferredTaxAssetStart'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$dtAssets/*[local-name()='DeferredTaxAssetStart']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'DeferredTaxAssets/DeferredTaxAssetRecast'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$dtAssets/*[local-name()='DeferredTaxAssetRecast']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'DeferredTaxAssets/DeferredTaxAssetExcluded'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$dtAssets/*[local-name()='DeferredTaxAssetExcluded']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'DeferredTaxAssets/Total'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$dtAssets/*[local-name()='Total']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Disposal/ResCountryCode'"/></xsl:call-template>
                                <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$disp/*[local-name()='ResCountryCode']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Disposal/TaxPaid'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$disp/*[local-name()='TaxPaid']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Disposal/NetDTADTL'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$disp/*[local-name()='NetDTADTL']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Disposal/CarryingValue'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$disp/*[local-name()='CarryingValue']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Disposal/DTADTL'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$disp/*[local-name()='DTADTL']"/></audit:value>
                            </audit:cell>
                        </audit:row>
                    </xsl:for-each>
                </audit:table>
            </audit:section>
            </xsl:if>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §3.2.3 — Jurisdictional elections. §3.2.3.1 reads the jurisdiction-level
         Election block (ETR/Election); §3.2.3.2 the Article 7.3.1 Deemed Distribution
         Tax election. Per-CE elections live in §3.2.4.3. -->
    <xsl:template name="section-3-2-3">
        <xsl:param name="jurElection"/>
        <xsl:param name="overall"/>
        <xsl:variable name="ddt" select="$overall/*[local-name()='AdjustedCoveredTax']/*[local-name()='DeemedDistTax']"/>
        <xsl:variable name="ddtElection" select="$ddt/*[local-name()='Election']"/>
        <xsl:variable name="eii" select="$jurElection/*[local-name()='Art3.2.1.c']"/>
        <xsl:if test="$jurElection/* or $ddt">
        <audit:section id="3.2.3" title="Jurisdictional elections (if any)">

            <xsl:if test="$jurElection/*">
            <audit:section id="3.2.3.1" title="Jurisdictional elections (other than Article 7.3.1)">
                <audit:table shape="list">
                    <audit:cols>
                        <audit:col label="Election article"/>
                        <audit:col label="Status"/>
                        <audit:col label="Election Year" optional="true"/>
                        <audit:col label="Revocation Year (if any)" optional="true"/>
                    </audit:cols>
                    <xsl:for-each select="$jurElection/*">
                        <!-- These elections are a boolean of their own, with no Status child and no years. -->
                        <xsl:variable name="isFlag"
                            select="contains('|Art3.2.6|Art4.1.5|Art4.6.1|Art5.3.1|SimplifiedReporting|', concat('|', local-name(), '|'))"/>
                        <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'@name'"/></xsl:call-template>
                                <audit:type><audit:string maxLength="50"/></audit:type>
                                <audit:value><xsl:value-of select="local-name()"/></audit:value>
                            </audit:cell>
                            <xsl:choose>
                                <xsl:when test="$isFlag">
                                    <audit:cell><xsl:call-template name="put-xpath-rel"/>
                                        <audit:type><audit:boolean/></audit:type>
                                        <audit:value><xsl:value-of select="."/></audit:value>
                                    </audit:cell>
                                    <audit:fixed/>
                                    <audit:fixed/>
                                </xsl:when>
                                <xsl:otherwise>
                                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Status'"/></xsl:call-template>
                                        <audit:type><audit:boolean/></audit:type>
                                        <audit:value><xsl:value-of select="*[local-name()='Status']"/></audit:value>
                                    </audit:cell>
                                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ElectionYear'"/></xsl:call-template>
                                        <audit:type><audit:date/></audit:type>
                                        <audit:groupType occurrence="1" optional="true"/>
                                        <audit:value><xsl:value-of select="*[local-name()='ElectionYear']"/></audit:value>
                                    </audit:cell>
                                    <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'RevocationYear'"/></xsl:call-template>
                                        <audit:type><audit:date/></audit:type>
                                        <audit:groupType occurrence="1" optional="true"/>
                                        <audit:value><xsl:value-of select="*[local-name()='RevocationYear']"/></audit:value>
                                    </audit:cell>
                                </xsl:otherwise>
                            </xsl:choose>
                        </audit:row>
                    </xsl:for-each>
                </audit:table>

                <xsl:if test="$eii">
                <audit:table shape="kv" title="Information related to the Equity Investment Inclusion Election (Article 3.2.1(c))">
                    <audit:row label="Balance of the owner's investment in a Qualified Ownership Interest from prior years [A]">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$eii/*[local-name()='QualOwnerIntentBalance']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$eii/*[local-name()='QualOwnerIntentBalance']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="Additions to the owner's investment in a Qualified Ownership Interest [B]">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$eii/*[local-name()='Additions']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$eii/*[local-name()='Additions']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="Reductions to the owner's investment in a Qualified Ownership Interest [C]">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$eii/*[local-name()='Reductions']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$eii/*[local-name()='Reductions']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="Outstanding balance of the owner's investment [D]=[A]+[B]-[C]">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$eii/*[local-name()='OutstandingBalance']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$eii/*[local-name()='OutstandingBalance']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </audit:table>
                </xsl:if>
            </audit:section>
            </xsl:if>

            <xsl:if test="$ddt">
            <audit:section id="3.2.3.2" title="Election for Article 7.3.1 (Deemed Distribution Tax)">
                <audit:table shape="kv">
                    <audit:row label="Total Deemed Distribution Tax">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$ddt/*[local-name()='Total']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$ddt/*[local-name()='Total']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </audit:table>
                <xsl:if test="$ddtElection/*[local-name()='Recapture']">
                <audit:table shape="list" title="Recapture mechanism for Article 7.3">
                    <audit:cols>
                        <audit:col label="Fiscal Year"/>
                        <audit:col label="Outstanding balance at start"/>
                        <audit:col label="DDT used – 3rd preceding FY"/>
                        <audit:col label="DDT used – 2nd preceding FY"/>
                        <audit:col label="DDT used – 1st preceding FY"/>
                        <audit:col label="DDT used – Reporting FY"/>
                        <audit:col label="Total Deemed Distribution Tax"/>
                        <audit:col label="Outstanding balance at end"/>
                    </audit:cols>
                    <xsl:for-each select="$ddtElection/*[local-name()='Recapture']">
                        <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Year'"/></xsl:call-template>
                                <audit:type><audit:date/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='Year']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'StartAmount'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='StartAmount']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'DDTYear-3'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='DDTYear-3']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'DDTYear-2'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='DDTYear-2']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'DDTYear-1'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='DDTYear-1']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'DDTYear-0'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='DDTYear-0']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TotalDDT'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='TotalDDT']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'EndAmount'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='EndAmount']"/></audit:value>
                            </audit:cell>
                        </audit:row>
                    </xsl:for-each>
                </audit:table>
                </xsl:if>
                <xsl:if test="$ddtElection">
                <audit:table shape="kv" title="Application of Article 7.3.7">
                    <audit:row label="Reduction to the Adjusted Covered Taxes for a prior Fiscal Year [A]">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$ddtElection/*[local-name()='Reduction']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$ddtElection/*[local-name()='Reduction']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="Incremental Top-up tax [B]">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$ddtElection/*[local-name()='IncrementalTopUpTax']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$ddtElection/*[local-name()='IncrementalTopUpTax']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="Disposition Recapture Ratio [C]">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$ddtElection/*[local-name()='Ratio']"/></xsl:call-template>
                            <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$ddtElection/*[local-name()='Ratio']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </audit:table>
                </xsl:if>
            </audit:section>
            </xsl:if>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §3.2.4 — Constituent Entity Computations -->
    <xsl:template name="section-3-2-4">
        <xsl:param name="etrComputation"/>
        <xsl:if test="$etrComputation/*[local-name()='CEComputation']">
        <audit:section id="3.2.4" title="Constituent Entity Computations">
            <audit:table shape="list">
                <audit:cols>
                    <audit:col label="CE TIN"/>
                    <audit:col label="Adjusted FANIL"/>
                    <audit:col label="Net GloBE Income (Total)"/>
                    <audit:col label="Adjusted Income Tax"/>
                    <audit:col label="Adjusted Covered Taxes"/>
                </audit:cols>
                <xsl:for-each select="$etrComputation/*[local-name()='CEComputation']">
                    <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                            <audit:type><audit:string maxLength="50"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='TIN']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AdjustedFANIL/Total'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='AdjustedFANIL']/*[local-name()='Total']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'NetGlobeIncome/Total'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='NetGlobeIncome']/*[local-name()='Total']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AdjustedIncomeTax/Total'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='AdjustedIncomeTax']/*[local-name()='Total']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AdjustedCoveredTax/Total'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='AdjustedCoveredTax']/*[local-name()='Total']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:for-each>
            </audit:table>

            <xsl:variable name="ces" select="$etrComputation/*[local-name()='CEComputation']"/>

            <!-- §3.2.4.1 GloBE Income or Loss (per CE) -->
            <audit:section id="3.2.4.1" title="GloBE Income or Loss">
                <audit:table shape="list" title="Adjustments to the Financial Accounts Net Income or Loss">
                    <audit:cols>
                        <audit:col label="CE (TIN)"/>
                        <audit:col label="Adjustment item code"/>
                        <audit:col label="Additions"/>
                        <audit:col label="Reductions" optional="true"/>
                    </audit:cols>
                    <xsl:for-each select="$ces">
                        <xsl:variable name="ceTin" select="*[local-name()='TIN']"/>
                        <xsl:for-each select="*[local-name()='NetGlobeIncome']/*[local-name()='Adjustments']">
                            <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="../.."/><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:value><xsl:value-of select="$ceTin"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AdjustmentItem'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="20"/></audit:type>
                                    <audit:value><xsl:value-of select="*[local-name()='AdjustmentItem']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Amount[1]'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='Amount'][1]"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Amount[2]'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='Amount'][2]"/></audit:value>
                                </audit:cell>
                            </audit:row>
                        </xsl:for-each>
                    </xsl:for-each>
                </audit:table>

                <audit:table shape="list" title="Cross-border allocation between Main Entity, PE and Flow-through Entity (Articles 3.4 and 3.5)">
                    <audit:cols>
                        <audit:col label="CE (TIN)"/>
                        <audit:col label="Basis for the adjustment"/>
                        <audit:col label="Other CE / JV member (TIN)"/>
                        <audit:col label="Jurisdiction of other CE (ISO)" optional="true"/>
                        <audit:col label="Additions"/>
                        <audit:col label="Reductions"/>
                    </audit:cols>
                    <xsl:for-each select="$ces">
                        <xsl:variable name="ceTin" select="*[local-name()='TIN']"/>
                        <xsl:for-each select="*[local-name()='AdjustedFANIL']/*[local-name()='Adjustment']/*[local-name()='MainEntityPEandFTE']">
                            <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="../../.."/><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:value><xsl:value-of select="$ceTin"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Basis'"/></xsl:call-template>
                                    <audit:type><xsl:call-template name="enum-main-entity-pe-fte-basis"/></audit:type>
                                    <audit:value><xsl:value-of select="*[local-name()='Basis']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'OtherTIN'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:value><xsl:value-of select="*[local-name()='OtherTIN']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ResCountryCode'"/></xsl:call-template>
                                    <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='ResCountryCode']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Additions'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:value><xsl:value-of select="*[local-name()='Additions']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Reductions'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:value><xsl:value-of select="*[local-name()='Reductions']"/></audit:value>
                                </audit:cell>
                            </audit:row>
                        </xsl:for-each>
                    </xsl:for-each>
                </audit:table>

                <audit:table shape="list" title="Cross-border adjustments">
                    <audit:cols>
                        <audit:col label="CE (TIN)"/>
                        <audit:col label="Basis for the adjustment"/>
                        <audit:col label="Other CE / JV member (TIN)"/>
                        <audit:col label="Jurisdiction of other CE (ISO)" optional="true"/>
                        <audit:col label="Additions" optional="true"/>
                        <audit:col label="Reductions" optional="true"/>
                    </audit:cols>
                    <xsl:for-each select="$ces">
                        <xsl:variable name="ceTin" select="*[local-name()='TIN']"/>
                        <xsl:for-each select="*[local-name()='AdjustedFANIL']/*[local-name()='Adjustment']/*[local-name()='CrossBorderAdjustments']">
                            <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="../../.."/><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:value><xsl:value-of select="$ceTin"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Basis'"/></xsl:call-template>
                                    <audit:type><xsl:call-template name="enum-crossborder-adjustments"/></audit:type>
                                    <audit:value><xsl:value-of select="*[local-name()='Basis']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'OtherTIN'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:value><xsl:value-of select="*[local-name()='OtherTIN']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ResCountryCode'"/></xsl:call-template>
                                    <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='ResCountryCode']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Additions'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='Additions']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Reductions'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='Reductions']"/></audit:value>
                                </audit:cell>
                            </audit:row>
                        </xsl:for-each>
                    </xsl:for-each>
                </audit:table>
            </audit:section>

            <!-- §3.2.4.2 Adjusted Covered taxes (per CE) -->
            <audit:section id="3.2.4.2" title="Adjusted Covered taxes">
                <audit:table shape="list" title="Adjustments to the Current tax expense">
                    <audit:cols>
                        <audit:col label="CE (TIN)"/>
                        <audit:col label="Adjustment item code"/>
                        <audit:col label="Additions"/>
                        <audit:col label="Reductions" optional="true"/>
                    </audit:cols>
                    <xsl:for-each select="$ces">
                        <xsl:variable name="ceTin" select="*[local-name()='TIN']"/>
                        <xsl:for-each select="*[local-name()='AdjustedCoveredTax']/*[local-name()='Adjustments']">
                            <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="../.."/><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:value><xsl:value-of select="$ceTin"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AdjustmentItem'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="20"/></audit:type>
                                    <audit:value><xsl:value-of select="*[local-name()='AdjustmentItem']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Amount[1]'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='Amount'][1]"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Amount[2]'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='Amount'][2]"/></audit:value>
                                </audit:cell>
                            </audit:row>
                        </xsl:for-each>
                    </xsl:for-each>
                </audit:table>

                <audit:table shape="list" title="Cross allocation of taxes">
                    <audit:cols>
                        <audit:col label="CE (TIN)"/>
                        <audit:col label="Basis for the adjustment"/>
                        <audit:col label="Other CE (TIN)"/>
                        <audit:col label="Jurisdiction of other CE (ISO)"/>
                        <audit:col label="Additions" optional="true"/>
                        <audit:col label="Reductions" optional="true"/>
                    </audit:cols>
                    <xsl:for-each select="$ces">
                        <xsl:variable name="ceTin" select="*[local-name()='TIN']"/>
                        <xsl:for-each select="*[local-name()='AdjustedIncomeTax']/*[local-name()='CrossAllocation']">
                            <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="../.."/><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:value><xsl:value-of select="$ceTin"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Basis'"/></xsl:call-template>
                                    <audit:type><xsl:call-template name="enum-adjusted-basis"/></audit:type>
                                    <audit:groupType occurrence="unbounded" optional="true"/>
                                    <xsl:for-each select="*[local-name()='Basis']">
                                        <audit:value><xsl:value-of select="."/></audit:value>
                                    </xsl:for-each>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'OtherTIN'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:value><xsl:value-of select="*[local-name()='OtherTIN']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ResCountryCode'"/></xsl:call-template>
                                    <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                                    <audit:value><xsl:value-of select="*[local-name()='ResCountryCode']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Additions'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='Additions']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Reductions'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='Reductions']"/></audit:value>
                                </audit:cell>
                            </audit:row>
                        </xsl:for-each>
                    </xsl:for-each>
                </audit:table>

                <audit:table shape="list" title="Deferred tax expense (per CE)">
                    <audit:cols>
                        <audit:col label="CE (TIN)"/>
                        <audit:col label="Deferred tax expense amount for GloBE purposes"/>
                        <audit:col label="Total Deferred Tax Adjustment Amount"/>
                    </audit:cols>
                    <xsl:for-each select="$ces[*[local-name()='AdjustedCoveredTax']/*[local-name()='DeferTaxAdjustAmt']]">
                        <xsl:variable name="cedta" select="*[local-name()='AdjustedCoveredTax']/*[local-name()='DeferTaxAdjustAmt']"/>
                        <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"><xsl:with-param name="node" select="$cedta"/></xsl:call-template></xsl:attribute>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                <audit:type><audit:string maxLength="50"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='TIN']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AdjustedCoveredTax/DeferTaxAdjustAmt/DeferTaxExpense'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$cedta/*[local-name()='DeferTaxExpense']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AdjustedCoveredTax/DeferTaxAdjustAmt/Total'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$cedta/*[local-name()='Total']"/></audit:value>
                            </audit:cell>
                        </audit:row>
                    </xsl:for-each>
                </audit:table>
            </audit:section>

            <!-- §3.2.4.3 Constituent Entity elections -->
            <xsl:if test="$ces/*[local-name()='Elections']/*">
            <audit:section id="3.2.4.3" title="Constituent Entity elections (or elections that apply to a JV Group)">
                <audit:table shape="list">
                    <audit:cols>
                        <audit:col label="Constituent Entity (TIN)"/>
                        <audit:col label="Election article"/>
                        <audit:col label="Status"/>
                        <audit:col label="Election Year"/>
                        <audit:col label="Revocation Year (if any)"/>
                    </audit:cols>
                    <xsl:for-each select="$ces">
                        <xsl:variable name="ceTin" select="*[local-name()='TIN']"/>
                        <xsl:for-each select="*[local-name()='Elections']/*">
                            <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="../.."/><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="$ceTin"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'@name'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:value><xsl:value-of select="local-name()"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Status'"/></xsl:call-template>
                                    <audit:type><audit:boolean/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='Status'] | self::*[not(*)]"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ElectionYear'"/></xsl:call-template>
                                    <audit:type><audit:date/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='ElectionYear']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'RevocationYear'"/></xsl:call-template>
                                    <audit:type><audit:date/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='RevocationYear']"/></audit:value>
                                </audit:cell>
                            </audit:row>
                        </xsl:for-each>
                    </xsl:for-each>
                </audit:table>
            </audit:section>
            </xsl:if>

            <!-- §3.2.4.4 International shipping income exclusion (per CE) -->
            <xsl:if test="$ces/*[local-name()='NetGlobeIncome']/*[local-name()='IntShippingIncome']">
            <audit:section id="3.2.4.4" title="International shipping income exclusion">
                <audit:table shape="list">
                    <audit:cols>
                        <audit:col label="CE (TIN)"/>
                        <audit:col label="International Shipping Income"/>
                        <audit:col label="Qualified Ancillary International Shipping Income"/>
                        <audit:col label="SBIE effect: Payroll costs"/>
                        <audit:col label="SBIE effect: Tangible assets"/>
                        <audit:col label="Covered Taxes"/>
                    </audit:cols>
                    <xsl:for-each select="$ces[*[local-name()='NetGlobeIncome']/*[local-name()='IntShippingIncome']]">
                        <xsl:variable name="isi" select="*[local-name()='NetGlobeIncome']/*[local-name()='IntShippingIncome']"/>
                        <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"><xsl:with-param name="node" select="$isi"/></xsl:call-template></xsl:attribute>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                <audit:type><audit:string maxLength="50"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='TIN']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'IntShippingIncome/InternationalShipIncome/Total'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$isi/*[local-name()='InternationalShipIncome']/*[local-name()='Total']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'IntShippingIncome/QualifiedAncShipIncome/Total'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$isi/*[local-name()='QualifiedAncShipIncome']/*[local-name()='Total']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'IntShippingIncome/SubstanceExclusion/PayrollCosts'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$isi/*[local-name()='SubstanceExclusion']/*[local-name()='PayrollCosts']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'IntShippingIncome/SubstanceExclusion/TangibleAssets'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$isi/*[local-name()='SubstanceExclusion']/*[local-name()='TangibleAssets']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'IntShippingIncome/CoveredTaxes'"/></xsl:call-template>
                                <audit:type><audit:decimal precision="0"/></audit:type>
                                <audit:groupType occurrence="1" optional="true"/>
                                <audit:value><xsl:value-of select="$isi/*[local-name()='CoveredTaxes']"/></audit:value>
                            </audit:cell>
                        </audit:row>
                    </xsl:for-each>
                </audit:table>
            </audit:section>
            </xsl:if>

            <!-- §3.2.4.5 Information for purposes of Article 7.6 -->
            <xsl:if test="$ces/*[local-name()='Elections']/*[local-name()='Art7.6']">
            <audit:section id="3.2.4.5" title="Information for purposes of Article 7.6">
                <audit:table shape="list" title="Taxable Distribution Method Election">
                    <audit:cols>
                        <audit:col label="Constituent Entity-owner (TIN)"/>
                        <audit:col label="Investment Entity (TIN)"/>
                        <audit:col label="Actual and deemed distributions received"/>
                        <audit:col label="Local Creditable Tax Gross-up"/>
                        <audit:col label="Share of Undistributed Net GloBE Income (%)"/>
                    </audit:cols>
                    <xsl:for-each select="$ces">
                        <xsl:variable name="ceTin" select="*[local-name()='TIN']"/>
                        <xsl:for-each select="*[local-name()='Elections']/*[local-name()='Art7.6']">
                            <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="../.."/><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:value><xsl:value-of select="$ceTin"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'InvestmentEntityTIN'"/></xsl:call-template>
                                    <audit:type><audit:string maxLength="50"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='InvestmentEntityTIN']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ActualDeemedDist'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='ActualDeemedDist']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'LocalCreditableTaxGross'"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='LocalCreditableTaxGross']"/></audit:value>
                                </audit:cell>
                                <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ShareOfUndistNetGlobeInc'"/></xsl:call-template>
                                    <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="*[local-name()='ShareOfUndistNetGlobeInc']"/></audit:value>
                                </audit:cell>
                            </audit:row>
                        </xsl:for-each>
                    </xsl:for-each>
                </audit:table>
            </audit:section>
            </xsl:if>

            <!-- §3.2.4.6 Other Accounting Standard -->
            <xsl:if test="$ces/*[local-name()='OtherFAS']">
            <audit:section id="3.2.4.6" title="Other Accounting Standard">
                <audit:table shape="list">
                    <audit:cols>
                        <audit:col label="Constituent Entity (TIN)"/>
                        <audit:col label="Acceptable or Authorised Financial Accounting Standard"/>
                    </audit:cols>
                    <xsl:for-each select="$ces[*[local-name()='OtherFAS']]">
                        <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"><xsl:with-param name="node" select="*[local-name()='OtherFAS']"/></xsl:call-template></xsl:attribute>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                <audit:type><audit:string maxLength="50"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='TIN']"/></audit:value>
                            </audit:cell>
                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'OtherFAS'"/></xsl:call-template>
                                <audit:type><audit:string minLength="1" maxLength="200"/></audit:type>
                                <audit:value><xsl:value-of select="*[local-name()='OtherFAS']"/></audit:value>
                            </audit:cell>
                        </audit:row>
                    </xsl:for-each>
                </audit:table>
            </audit:section>
            </xsl:if>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §3.3.1 — Top-up Tax -->
    <xsl:template name="section-3-3-1">
        <xsl:param name="overall"/>
        <xsl:if test="$overall/*[local-name()='ExcessProfits'] or $overall/*[local-name()='TopUpTaxPercentage'] or $overall/*[local-name()='TopUpTax'] or $overall/*[local-name()='AdditionalTopUpTax']">
        <audit:section id="3.3.1" title="Top-up Tax">
            <audit:table shape="kv">
                <audit:row label="Excess Profits">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='ExcessProfits']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='ExcessProfits']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Top-up Tax Percentage">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='TopUpTaxPercentage']"/></xsl:call-template>
                        <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='TopUpTaxPercentage']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Top-up Tax payable (QDMTT)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='QDMTT']/*[local-name()='Amount']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='QDMTT']/*[local-name()='Amount']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Top-up Tax (total)">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$overall/*[local-name()='TopUpTax']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$overall/*[local-name()='TopUpTax']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §3.3.2 — Computation of Substance-based Income Exclusion -->
    <xsl:template name="section-3-3-2">
        <xsl:param name="overall"/>
        <xsl:variable name="sbie" select="$overall/*[local-name()='SubstanceExclusion']"/>
        <xsl:if test="$sbie">
        <audit:section id="3.3.2" title="Computation of Substance-based Income Exclusion">
            <audit:section id="3.3.2.1" title="Total amount of the Substance Based Income Exclusion">
            <audit:table shape="kv">
                <audit:row label="Payroll Cost">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$sbie/*[local-name()='PayrollCost']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$sbie/*[local-name()='PayrollCost']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Payroll mark-up rate">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$sbie/*[local-name()='PayrollMarkUp']"/></xsl:call-template>
                        <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$sbie/*[local-name()='PayrollMarkUp']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Tangible Asset Value">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$sbie/*[local-name()='TangibleAssetValue']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$sbie/*[local-name()='TangibleAssetValue']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="Tangible Asset mark-up rate">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$sbie/*[local-name()='TangibleAssetMarkup']"/></xsl:call-template>
                        <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$sbie/*[local-name()='TangibleAssetMarkup']"/></audit:value>
                    </audit:cell>
                </audit:row>
                <audit:row label="SBIE Total">
                    <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$sbie/*[local-name()='Total']"/></xsl:call-template>
                        <audit:type><audit:decimal precision="0"/></audit:type>
                        <audit:groupType occurrence="1" optional="true"/>
                        <audit:value><xsl:value-of select="$sbie/*[local-name()='Total']"/></audit:value>
                    </audit:cell>
                </audit:row>
            </audit:table>
            </audit:section>

            <xsl:if test="$sbie/*[local-name()='PEAllocation']">
            <audit:section id="3.3.2.2" title="Allocation of Eligible Payroll Costs and Eligible Tangible Assets to Permanent Establishments">
                <audit:table shape="list">
                    <audit:cols>
                        <audit:col label="Jurisdiction of PEs"/>
                        <audit:col label="Relevant Eligible Payroll Costs (Total)"/>
                        <audit:col label="Eligible Payroll Costs allocated to PEs"/>
                        <audit:col label="Carrying value of relevant Eligible Tangible Assets (Total)"/>
                        <audit:col label="Eligible Tangible Assets allocated to PEs"/>
                    </audit:cols>
                    <xsl:for-each select="$sbie/*[local-name()='PEAllocation']">
                        <xsl:call-template name="sbie-allocation-row">
                            <xsl:with-param name="alloc" select="."/>
                            <xsl:with-param name="pos" select="position()"/>
                            <xsl:with-param name="container" select="'PEAllocation'"/>
                        </xsl:call-template>
                    </xsl:for-each>
                </audit:table>
            </audit:section>
            </xsl:if>

            <xsl:if test="$sbie/*[local-name()='FTEAllocation']">
            <audit:section id="3.3.2.3" title="Allocation of Eligible Payroll Costs and Eligible Tangible Assets of a Flow-through Entity">
                <audit:table shape="list">
                    <audit:cols>
                        <audit:col label="Jurisdiction of CE owners"/>
                        <audit:col label="Relevant Eligible Payroll Costs (Total)"/>
                        <audit:col label="Eligible Payroll Costs allocated to CE owner"/>
                        <audit:col label="Carrying value of relevant Eligible Tangible Assets (Total)"/>
                        <audit:col label="Eligible Tangible Assets allocated to CE owner"/>
                    </audit:cols>
                    <xsl:for-each select="$sbie/*[local-name()='FTEAllocation']">
                        <xsl:call-template name="sbie-allocation-row">
                            <xsl:with-param name="alloc" select="."/>
                            <xsl:with-param name="pos" select="position()"/>
                            <xsl:with-param name="container" select="'FTEAllocation'"/>
                        </xsl:call-template>
                    </xsl:for-each>
                </audit:table>
            </audit:section>
            </xsl:if>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- Shared row for §3.3.2.2 / §3.3.2.3 SBIE allocation tables. -->
    <xsl:template name="sbie-allocation-row">
        <xsl:param name="alloc"/>
        <xsl:param name="pos"/>
        <xsl:param name="container"/>
        <xsl:variable name="jur" select="$alloc/*[local-name()='JurOfOwners']"/>
        <xsl:variable name="pay" select="$alloc/*[local-name()='PayrollCost']"/>
        <xsl:variable name="tan" select="$alloc/*[local-name()='TangibleAssetValue']"/>
        <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"><xsl:with-param name="node" select="$alloc"/></xsl:call-template></xsl:attribute>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'JurOfOwners'"/></xsl:call-template>
                <audit:type><audit:string maxLength="50"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value>
                    <xsl:choose>
                        <xsl:when test="$jur/*[local-name()='ResCountryCode']"><xsl:value-of select="$jur/*[local-name()='ResCountryCode']"/></xsl:when>
                        <xsl:when test="$jur/*[local-name()='UPE']">UPE</xsl:when>
                        <xsl:otherwise>n.a.</xsl:otherwise>
                    </xsl:choose>
                </audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'PayrollCost/Total'"/></xsl:call-template>
                <audit:type><audit:decimal precision="0"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$pay/*[local-name()='Total']"/></audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'PayrollCost/Allocation'"/></xsl:call-template>
                <audit:type><audit:decimal precision="0"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$pay/*[local-name()='Allocation']"/></audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TangibleAssetValue/Total'"/></xsl:call-template>
                <audit:type><audit:decimal precision="0"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$tan/*[local-name()='Total']"/></audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TangibleAssetValue/Allocation'"/></xsl:call-template>
                <audit:type><audit:decimal precision="0"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$tan/*[local-name()='Allocation']"/></audit:value>
            </audit:cell>
        </audit:row>
    </xsl:template>

    <!-- §3.3.3 — Additional Current Top-up Tax -->
    <xsl:template name="section-3-3-3">
        <xsl:param name="overall"/>
        <xsl:variable name="atut" select="$overall/*[local-name()='AdditionalTopUpTax']"/>
        <xsl:variable name="art415" select="$atut/*[local-name()='Art4.1.5']"/>
        <xsl:if test="$atut">
        <audit:section id="3.3.3" title="Additional Current Top-up Tax">

            <xsl:if test="$atut/*[local-name()='NONArt4.1.5']">
            <audit:section id="3.3.3.1" title="Additional Current Top-up Tax for purposes other than Article 4.1.5">
                <audit:table shape="list">
                    <audit:cols>
                        <audit:col label="Relevant Articles"/>
                        <audit:col label="Relevant year"/>
                        <audit:col label="Basis"/>
                        <audit:col label="Net GloBE Income/Loss"/>
                        <audit:col label="Adjusted Covered Taxes"/>
                        <audit:col label="ETR"/>
                        <audit:col label="Excess Profit"/>
                        <audit:col label="Top-up Tax Percentage"/>
                        <audit:col label="Top-up Tax"/>
                        <audit:col label="Additional Current Top-up Tax"/>
                    </audit:cols>
                    <xsl:for-each select="$atut/*[local-name()='NONArt4.1.5']">
                        <xsl:variable name="entry" select="."/>
                        <xsl:for-each select="*[local-name()='Previous'] | *[local-name()='Recalculated']">
                            <xsl:call-template name="nonart415-row">
                                <xsl:with-param name="entry" select="$entry"/>
                                <xsl:with-param name="block" select="."/>
                            </xsl:call-template>
                        </xsl:for-each>
                    </xsl:for-each>
                </audit:table>
            </audit:section>
            </xsl:if>

            <xsl:if test="$art415">
            <audit:section id="3.3.3.2" title="Additional Current Top-up Tax for purposes of Article 4.1.5">
                <audit:table shape="kv">
                    <audit:row label="Adjusted Covered Taxes for the jurisdiction (if negative) [A]">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$art415/*[local-name()='AdjustedCoveredTax']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$art415/*[local-name()='AdjustedCoveredTax']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="GloBE Loss for the Jurisdiction [B]">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$art415/*[local-name()='GlobeLoss']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$art415/*[local-name()='GlobeLoss']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="Expected Adjusted Covered Taxes [C]=[B]×15%">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$art415/*[local-name()='ExpectedAdjustedCoveredTax']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$art415/*[local-name()='ExpectedAdjustedCoveredTax']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                    <audit:row label="Additional Current Top-up Tax [D]=[C]-[A]">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$art415/*[local-name()='AdditionalTopUpTax']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$art415/*[local-name()='AdditionalTopUpTax']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </audit:table>
            </audit:section>
            </xsl:if>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- One row of the §3.3.3.1 table (Previous or Recalculated block). -->
    <xsl:template name="nonart415-row">
        <xsl:param name="entry"/>
        <xsl:param name="block"/>
        <xsl:variable name="entryPos" select="count($entry/preceding-sibling::*[local-name()='NONArt4.1.5']) + 1"/>
        <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"><xsl:with-param name="node" select="$block"/></xsl:call-template></xsl:attribute>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select=".."/><xsl:with-param name="tail" select="'Articles'"/></xsl:call-template>
                <audit:type><xsl:call-template name="enum-nonart415"/></audit:type>
                <audit:groupType occurrence="unbounded" optional="true"/>
                <xsl:for-each select="$entry/*[local-name()='Articles']">
                    <audit:value><xsl:value-of select="."/></audit:value>
                </xsl:for-each>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select=".."/><xsl:with-param name="tail" select="'Year'"/></xsl:call-template>
                <audit:type><audit:date/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$entry/*[local-name()='Year']"/></audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'@block'"/></xsl:call-template>
                <audit:type><audit:enum><audit:allowed value="Previous"/><audit:allowed value="Recalculated"/></audit:enum></audit:type>
                <audit:value><xsl:value-of select="local-name($block)"/></audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'NetGlobeIncome'"/></xsl:call-template>
                <audit:type><audit:decimal precision="0"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$block/*[local-name()='NetGlobeIncome']"/></audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AdjustedCoveredTax'"/></xsl:call-template>
                <audit:type><audit:decimal precision="0"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$block/*[local-name()='AdjustedCoveredTax']"/></audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ETRRate'"/></xsl:call-template>
                <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$block/*[local-name()='ETRRate']"/></audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ExcessProfits'"/></xsl:call-template>
                <audit:type><audit:decimal precision="0"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$block/*[local-name()='ExcessProfits']"/></audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TopUpTaxPercentage'"/></xsl:call-template>
                <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$block/*[local-name()='TopUpTaxPercentage']"/></audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TopUpTax'"/></xsl:call-template>
                <audit:type><audit:decimal precision="0"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$block/*[local-name()='TopUpTax']"/></audit:value>
            </audit:cell>
            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select=".."/><xsl:with-param name="tail" select="'AdditionalTopUpTax'"/></xsl:call-template>
                <audit:type><audit:decimal precision="0"/></audit:type>
                <audit:groupType occurrence="1" optional="true"/>
                <audit:value><xsl:value-of select="$entry/*[local-name()='AdditionalTopUpTax']"/></audit:value>
            </audit:cell>
        </audit:row>
    </xsl:template>

    <!-- §3.4 — Top-up Tax allocation and attribution -->
    <xsl:template name="section-3-4">
        <xsl:param name="lowTax"/>
        <xsl:param name="jurisdiction"/>
        <xsl:variable name="utpr" select="$lowTax/*[local-name()='UTPR']"/>
        <xsl:if test="$lowTax">
        <audit:section id="3.4" title="Top-up Tax allocation and attribution">

            <audit:section id="3.4.1" title="Application of the IIR in respect of this jurisdiction">
                <audit:table shape="kv">
                    <audit:row label="Top-up Tax amount of the jurisdiction">
                        <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$lowTax/*[local-name()='TopUpTaxAmount']"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="$lowTax/*[local-name()='TopUpTaxAmount']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </audit:table>
                <xsl:if test="$lowTax/*[local-name()='LTCE']">
                <audit:table shape="list" title="Allocation of Top-up Tax to Parent Entities (IIR)">
                    <audit:cols>
                        <audit:col label="LTCE / JV member (TIN)"/>
                        <audit:col label="GloBE Income of the LTCE [A]" optional="true"/>
                        <audit:col label="Top-up Tax of the LTCE"/>
                        <audit:col label="Parent Entity (TIN)"/>
                        <audit:col label="Parent Entity jurisdiction (ISO)"/>
                        <audit:col label="Ownership allocated to other owners"/>
                        <audit:col label="Inclusion Ratio"/>
                        <audit:col label="Parent Entity's Allocable Share of the Top-up Tax [B]"/>
                        <audit:col label="IIR Offset [C]"/>
                        <audit:col label="Top-up Tax payable to Parent Entity [D]"/>
                    </audit:cols>
                    <xsl:for-each select="$lowTax/*[local-name()='LTCE']">
                        <xsl:variable name="ltcePos" select="position()"/>
                        <xsl:variable name="ltceTin" select="*[local-name()='TIN']"/>
                        <xsl:for-each select="*[local-name()='IIR']">
                            <xsl:variable name="iirPos" select="position()"/>
                            <xsl:variable name="iir" select="."/>
                            <xsl:choose>
                                <xsl:when test="*[local-name()='ParentEntity']">
                                    <xsl:for-each select="*[local-name()='ParentEntity']">
                                        <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select="../.."/><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                                <audit:type><audit:string maxLength="50"/></audit:type>
                                                <audit:value><xsl:value-of select="$ltceTin"/></audit:value>
                                            </audit:cell>
                                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select=".."/><xsl:with-param name="tail" select="'NetGlobeIncome'"/></xsl:call-template>
                                                <audit:type><audit:decimal precision="0"/></audit:type>
                                                <audit:groupType occurrence="1" optional="true"/>
                                                <audit:value><xsl:value-of select="$iir/*[local-name()='NetGlobeIncome']"/></audit:value>
                                            </audit:cell>
                                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select=".."/><xsl:with-param name="tail" select="'TopUpTax'"/></xsl:call-template>
                                                <audit:type><audit:decimal precision="0"/></audit:type>
                                                <audit:groupType occurrence="1" optional="true"/>
                                                <audit:value><xsl:value-of select="$iir/*[local-name()='TopUpTax']"/></audit:value>
                                            </audit:cell>
                                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                                <audit:type><audit:string maxLength="50"/></audit:type>
                                                <audit:value><xsl:value-of select="*[local-name()='TIN']"/></audit:value>
                                            </audit:cell>
                                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ResCountryCode'"/></xsl:call-template>
                                                <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                                                <audit:value><xsl:value-of select="*[local-name()='ResCountryCode']"/></audit:value>
                                            </audit:cell>
                                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'OtherOwnershipAllocation'"/></xsl:call-template>
                                                <audit:type><audit:decimal precision="0"/></audit:type>
                                                <audit:groupType occurrence="1" optional="true"/>
                                                <audit:value><xsl:value-of select="*[local-name()='OtherOwnershipAllocation']"/></audit:value>
                                            </audit:cell>
                                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'InclusionRatio'"/></xsl:call-template>
                                                <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                                                <audit:groupType occurrence="1" optional="true"/>
                                                <audit:value><xsl:value-of select="*[local-name()='InclusionRatio']"/></audit:value>
                                            </audit:cell>
                                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TopUpTaxShare'"/></xsl:call-template>
                                                <audit:type><audit:decimal precision="0"/></audit:type>
                                                <audit:groupType occurrence="1" optional="true"/>
                                                <audit:value><xsl:value-of select="*[local-name()='TopUpTaxShare']"/></audit:value>
                                            </audit:cell>
                                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'IIROffSet'"/></xsl:call-template>
                                                <audit:type><audit:decimal precision="0"/></audit:type>
                                                <audit:groupType occurrence="1" optional="true"/>
                                                <audit:value><xsl:value-of select="*[local-name()='IIROffSet']"/></audit:value>
                                            </audit:cell>
                                            <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TopUpTax'"/></xsl:call-template>
                                                <audit:type><audit:decimal precision="0"/></audit:type>
                                                <audit:groupType occurrence="1" optional="true"/>
                                                <audit:value><xsl:value-of select="*[local-name()='TopUpTax']"/></audit:value>
                                            </audit:cell>
                                        </audit:row>
                                    </xsl:for-each>
                                </xsl:when>
                                <xsl:otherwise>
                                    <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="base" select=".."/><xsl:with-param name="tail" select="'TIN'"/></xsl:call-template>
                                            <audit:type><audit:string maxLength="50"/></audit:type>
                                            <audit:value><xsl:value-of select="$ltceTin"/></audit:value>
                                        </audit:cell>
                                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'NetGlobeIncome'"/></xsl:call-template>
                                            <audit:type><audit:decimal precision="0"/></audit:type>
                                            <audit:groupType occurrence="1" optional="true"/>
                                            <audit:value><xsl:value-of select="$iir/*[local-name()='NetGlobeIncome']"/></audit:value>
                                        </audit:cell>
                                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TopUpTax'"/></xsl:call-template>
                                            <audit:type><audit:decimal precision="0"/></audit:type>
                                            <audit:groupType occurrence="1" optional="true"/>
                                            <audit:value><xsl:value-of select="$iir/*[local-name()='TopUpTax']"/></audit:value>
                                        </audit:cell>
                                    </audit:row>
                                </xsl:otherwise>
                            </xsl:choose>
                        </xsl:for-each>
                    </xsl:for-each>
                </audit:table>
                </xsl:if>
            </audit:section>

            <xsl:if test="$utpr">
            <audit:section id="3.4.2" title="Total UTPR Top-up Tax amount in respect of this jurisdiction">
                <audit:table shape="kv">
                    <xsl:choose>
                        <xsl:when test="$utpr/*[local-name()='UTPRSafeHarbour']">
                            <audit:row label="UTPR Safe Harbour – Corporate income tax rate">
                                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$utpr/*[local-name()='UTPRSafeHarbour']/*[local-name()='CITRate']"/></xsl:call-template>
                                    <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="$utpr/*[local-name()='UTPRSafeHarbour']/*[local-name()='CITRate']"/></audit:value>
                                </audit:cell>
                            </audit:row>
                        </xsl:when>
                        <xsl:otherwise>
                            <audit:row label="Top-up Tax taken into account for Article 2.5">
                                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$utpr/*[local-name()='UTPRCalculation']/*[local-name()='Article2.5.1TopUpTax']"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="$utpr/*[local-name()='UTPRCalculation']/*[local-name()='Article2.5.1TopUpTax']"/></audit:value>
                                </audit:cell>
                            </audit:row>
                            <audit:row label="Total UTPR Top-up Tax amount for this jurisdiction">
                                <audit:cell><xsl:call-template name="put-xpath-node"><xsl:with-param name="node" select="$utpr/*[local-name()='UTPRCalculation']/*[local-name()='TotalUTPRTopUpTax']"/></xsl:call-template>
                                    <audit:type><audit:decimal precision="0"/></audit:type>
                                    <audit:groupType occurrence="1" optional="true"/>
                                    <audit:value><xsl:value-of select="$utpr/*[local-name()='UTPRCalculation']/*[local-name()='TotalUTPRTopUpTax']"/></audit:value>
                                </audit:cell>
                            </audit:row>
                        </xsl:otherwise>
                    </xsl:choose>
                </audit:table>
            </audit:section>
            </xsl:if>
        </audit:section>
        </xsl:if>
    </xsl:template>

    <!-- §3.4.3 — Attribution of Top-up Tax under the UTPR.
         Lives at GLOBEBody level (UTPRAttribution), not per JurisdictionSection,
         so it is emitted once under §3. -->
    <xsl:template name="section-3-4-3-emit">
        <xsl:variable name="attribs" select="//*[local-name()='UTPRAttribution']"/>
        <xsl:if test="$attribs">
        <audit:section id="3.4.3" title="Attribution of Top-up Tax under the UTPR">
            <audit:table shape="list">
                <audit:cols>
                    <audit:col label="UTPR Jurisdiction" rowKey="true"/>
                    <audit:col label="Country code"/>
                    <audit:col label="UTPR Top-up Tax (carry-forward in)"/>
                    <audit:col label="Number of Employees"/>
                    <audit:col label="Net Book Value of Tangible Assets"/>
                    <audit:col label="UTPR Percentage"/>
                    <audit:col label="UTPR Top-up Tax Amount attributed"/>
                    <audit:col label="Additional cash tax expense"/>
                    <audit:col label="UTPR Top-up tax carried forward"/>
                </audit:cols>
                <xsl:for-each select="$attribs/*[local-name()='Attribution']">
                    <audit:row><xsl:attribute name="source-xpath"><xsl:call-template name="abs-path"/></xsl:attribute>
                        <audit:fixed><xsl:if test="normalize-space(*[local-name()='ResCountryCode']) != ''"><xsl:value-of select="concat('country:', normalize-space(*[local-name()='ResCountryCode']))"/></xsl:if></audit:fixed>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'ResCountryCode'"/></xsl:call-template>
                            <audit:type><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='ResCountryCode']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'UTPRTopUpTaxCarryForward'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:value><xsl:value-of select="*[local-name()='UTPRTopUpTaxCarryForward']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'Employees'"/></xsl:call-template>
                            <audit:type><audit:integer/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='Employees']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'TangibleAssetValue'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='TangibleAssetValue']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'UTPRPercentage'"/></xsl:call-template>
                            <audit:type><audit:decimal min="0" max="1" precision="4" multiplicator="100"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='UTPRPercentage']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'UTPRTopUpTaxAttributed'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='UTPRTopUpTaxAttributed']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'AddCashTaxExpense'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='AddCashTaxExpense']"/></audit:value>
                        </audit:cell>
                        <audit:cell><xsl:call-template name="put-xpath-rel"><xsl:with-param name="tail" select="'UTPRTopUpTaxCarriedForward'"/></xsl:call-template>
                            <audit:type><audit:decimal precision="0"/></audit:type>
                            <audit:groupType occurrence="1" optional="true"/>
                            <audit:value><xsl:value-of select="*[local-name()='UTPRTopUpTaxCarriedForward']"/></audit:value>
                        </audit:cell>
                    </audit:row>
                </xsl:for-each>
            </audit:table>
        </audit:section>
        </xsl:if>
    </xsl:template>

</xsl:stylesheet>
