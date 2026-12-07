<?xml version="1.0" encoding="UTF-8"?>
<schema xmlns="http://purl.oclc.org/dsdl/schematron"
        xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
        queryBinding="xslt3">
    <title>Belgian QDMTT declaration Schematron Validation Rules (QB001-QB096, assessment years 2024 and 2025)</title>
    <ns prefix="q"   uri="urn:oecd:ties:qdmtt:v1"/>
    <ns prefix="iso" uri="urn:oecd:ties:isoqdmtttypes:v1"/>
    <ns prefix="xs"  uri="http://www.w3.org/2001/XMLSchema"/>
    <ns prefix="f"   uri="urn:local:functions"/>

    <!-- Indexes for the cross-references: a per-node search over the whole body makes a rule quadratic. -->
    <xsl:key name="f:subGroupById"        match="q:QdmttBody/q:SubGroup"
             use="for $i in q:SubGroupIdentification/q:IdSubgroup return normalize-space($i)"/>
    <xsl:key name="f:entityBeBySubGroup"  match="q:QdmttBody/q:GroupStructure/q:EntitiesBe"
             use="for $s in q:SubGroup return normalize-space($s)"/>

    <!--
        Amounts in the QDMTT declaration are xsd:decimal with fractionDigits="2", so a cent is the
        smallest meaningful difference. Comparison is tolerant to 1% of the expected value, never
        tighter than one cent, so that a filer's own rounding of intermediate results is accepted.
    -->
    <xsl:function name="f:amountsWithin1pct" as="xs:boolean">
        <xsl:param name="actual"   as="xs:double"/>
        <xsl:param name="expected" as="xs:double"/>
        <xsl:variable name="a" as="xs:double" select="round($actual * 100) div 100"/>
        <xsl:variable name="e" as="xs:double" select="round($expected * 100) div 100"/>
        <xsl:sequence select="abs($a - $e) le max((abs($e) * 1e-2, 1e-2))"/>
    </xsl:function>

    <!--
        Rates (boxes 5.2.1.g and 5.3.1.a) are xsd:decimal with fractionDigits="6": a percentage
        rounded to four decimals is carried as a fraction with six decimals.
    -->
    <xsl:function name="f:ratesWithin1pct" as="xs:boolean">
        <xsl:param name="actual"   as="xs:double"/>
        <xsl:param name="expected" as="xs:double"/>
        <xsl:variable name="a" as="xs:double" select="round($actual * 1000000) div 1000000"/>
        <xsl:variable name="e" as="xs:double" select="round($expected * 1000000) div 1000000"/>
        <xsl:sequence select="abs($a - $e) le max((abs($e) * 1e-2, 1e-6))"/>
    </xsl:function>

    <!--
        Assessment year N covers the reporting fiscal years closed on 31 December N-1 or during N
        before 31 December. Shifting the closing date by one day maps that window exactly onto
        calendar year N.
    -->
    <xsl:function name="f:assessmentYear" as="xs:integer">
        <xsl:param name="fiscalYearEnd" as="xs:date"/>
        <xsl:sequence select="year-from-date($fiscalYearEnd + xs:dayTimeDuration('P1D'))"/>
    </xsl:function>

    <xsl:function name="f:n" as="xs:double">
        <xsl:param name="node" as="node()*"/>
        <xsl:sequence select="if (exists($node)) then number($node[1]) else 0e0"/>
    </xsl:function>

    <xsl:function name="f:dsum" as="xs:double">
        <xsl:param name="nodes" as="node()*"/>
        <xsl:sequence select="xs:double(sum($nodes))"/>
    </xsl:function>

    <xsl:function name="f:isTrue" as="xs:boolean">
        <xsl:param name="node" as="node()*"/>
        <xsl:sequence select="if (exists($node)) then normalize-space($node[1]) = ('true', '1') else false()"/>
    </xsl:function>

    <xsl:function name="f:prefix" as="xs:string">
        <xsl:param name="category"    as="xs:string"/>
        <xsl:param name="subCategory" as="xs:string"/>
        <xsl:param name="ruleId"      as="xs:string"/>
        <xsl:param name="ids"         as="xs:string*"/>
        <xsl:sequence select="concat(
            '[', $category, ']',
            '[', $subCategory, ']',
            '[', $ruleId, ']',
            string-join(
                for $i in $ids[normalize-space(.) != '' and not(matches(., '^[^=]+=\s*$'))]
                  return concat('[', normalize-space($i), ']'),
                ''
            )
        )"/>
    </xsl:function>

    <pattern id="rule-QB001" errorType="Message header" ruleId="QB001">
        <p class="rule">The MessageRefId must follow the format [TIN of the MNE group (10 digits)]-[reporting tax year (4 digits)]-[date YYYYMMDDHHMM], i.e. the regular expression [0-9]{10}-[0-9]{4}-[0-9]{12}.</p>
        <p class="description">MessageRefId_Type restricts the value with xsd:pattern "[0-9]{10}-[0-9]{4}-[0-9]{12}" on top of a 1..28 character string. The shape is asserted here as well, so that the rule is checked when this rule set runs on its own and so that any future relaxation of the schema facet surfaces as a divergence between the documented format and the schema.</p>
        <rule context="q:MessageSpec/q:MessageRefId">
            <assert test="matches(normalize-space(.), '^[0-9]{10}-[0-9]{4}-[0-9]{12}$')">
                <value-of select="f:prefix('Message header', 'MessageRefId', 'QB001', (
                    concat('MessageRefId=', .)
                ))"/> The MessageRefId must match [0-9]{10}-[0-9]{4}-[0-9]{12}.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB002" errorType="Message header" ruleId="QB002">
        <p class="rule">MessageType must be "QDMTT" and MessageTypeIndic must be "QDMTT101" (the declaration contains new information).</p>
        <p class="description">Both elements are enumerations with a single permitted value in the QDMTT declaration schema. The two values are asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future widening of either enumeration surfaces as a divergence between the return and the schema.</p>
        <rule context="q:MessageSpec">
            <assert test="normalize-space(q:MessageType) = 'QDMTT'">
                <value-of select="f:prefix('Message header', 'MessageType', 'QB002', (
                    concat('MessageType=', q:MessageType)
                ))"/> MessageType must be 'QDMTT'.
            </assert>
            <assert test="normalize-space(q:MessageTypeIndic) = 'QDMTT101'">
                <value-of select="f:prefix('Message header', 'MessageTypeIndic', 'QB002', (
                    concat('MessageTypeIndic=', q:MessageTypeIndic)
                ))"/> MessageTypeIndic must be 'QDMTT101'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB003" errorType="Message header" ruleId="QB003">
        <p class="rule">The first 10 digits of the MessageRefId are the tax identification number of the MNE group, which is the Pillar 2 identification number reported in box 1.3.1.2.</p>
        <p class="description">The QDMTT schema documents the MessageRefId as [TIN of the MNE group (10 digits)]-[reporting tax year]-[date] but only enforces the shape. This rule checks the documented semantics: the leading 10 digits must be the Pillar 2 identification number obtained on registration with the Crossroads Bank for Enterprises (box 1.3.1.2, MnePillar2IdentificationNumber). The 4-digit tax year segment and the 12-digit timestamp segment are checked separately.</p>
        <rule context="q:MessageSpec/q:MessageRefId">
            <let name="groupTin" value="normalize-space(ancestor::q:Declaration_Pillar2/q:QdmttBody/q:Identification/q:MneGroup/q:MnePillar2IdentificationNumber)"/>
            <assert test="substring(normalize-space(.), 1, 10) = $groupTin">
                <value-of select="f:prefix('Message header', 'MessageRefId', 'QB003', (
                    concat('MessageRefId=', .),
                    concat('MnePillar2IdentificationNumber=', $groupTin)
                ))"/> The first 10 digits of the MessageRefId must be the Pillar 2 identification number reported in box 1.3.1.2.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB004" errorType="Section 1 - Identification" ruleId="QB004">
        <p class="rule">The Belgian tax identification numbers in boxes 1.1.1, 1.1.4, 1.2.2 and 1.3.1.2 are Crossroads Bank for Enterprises numbers and consist of exactly 10 digits.</p>
        <p class="description">BeTin_Type restricts the value with xsd:pattern "\d{10}". The rule is asserted here as well, so that it is checked when this rule set runs on its own and so that a future relaxation of the BeTin_Type facet surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:Identification/q:TaxLiableBeEntities/q:TaxLiableBeEntitiesTin
                     | q:QdmttBody/q:Identification/q:TaxLiableBeEntities/q:TaxLiableBeEntitiesDisWithoutLiqTin
                     | q:QdmttBody/q:Identification/q:EntityBe/q:EntityBeTin
                     | q:QdmttBody/q:Identification/q:MneGroup/q:MnePillar2IdentificationNumber">
            <assert test="matches(normalize-space(.), '^[0-9]{10}$')">
                <value-of select="f:prefix('Section 1 - Identification', '1.1.1, 1.1.4, 1.2.2, 1.3.1.2', 'QB004', (
                    concat('Element=', local-name(.)),
                    concat('Value=', .)
                ))"/> A Belgian Crossroads Bank for Enterprises number must consist of exactly 10 digits.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB005" errorType="Section 1 - Identification" ruleId="QB005">
        <p class="rule">Box 1.1.4 identifies the company dissolved without liquidation whose rights were taken over by the taxpayer of box 1.1.1. It must therefore differ from box 1.1.1.</p>
        <p class="description">After a merger, an operation treated as a merger, a demerger or another dissolution without full distribution of the corporate assets, boxes 1.1.1 and 1.1.2 identify the acquiring or receiving company and box 1.1.4 the company dissolved without liquidation. The two are distinct companies, so reporting the same TIN in both boxes of one occurrence is an error.</p>
        <rule context="q:QdmttBody/q:Identification/q:TaxLiableBeEntities[q:TaxLiableBeEntitiesDisWithoutLiqTin]">
            <assert test="normalize-space(q:TaxLiableBeEntitiesDisWithoutLiqTin) != normalize-space(q:TaxLiableBeEntitiesTin)">
                <value-of select="f:prefix('Section 1 - Identification', '1.1.4', 'QB005', (
                    concat('TaxLiableBeEntitiesTin=', q:TaxLiableBeEntitiesTin),
                    concat('TaxLiableBeEntitiesDisWithoutLiqTin=', q:TaxLiableBeEntitiesDisWithoutLiqTin)
                ))"/> Box 1.1.4 must identify a company other than the taxpayer reported in box 1.1.1.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB006" errorType="Section 1 - Identification" ruleId="QB006">
        <p class="rule">The Belgian entity filing the declaration (box 1.2.2) must also be identified among the taxpayers subject to the domestic top-up tax listed in box 1.1.1.</p>
        <p class="description">Where a single entity is liable, that entity is reported in section 1.2. Where several entities are liable, the general representative is reported in section 1.2, and the explanatory note states that a general representative which is one of the taxable entities must be identified in section 1.1 as well, on top of its identification in section 1.2.</p>
        <rule context="q:QdmttBody/q:Identification">
            <assert test="normalize-space(q:EntityBe/q:EntityBeTin) = (for $t in q:TaxLiableBeEntities/q:TaxLiableBeEntitiesTin return normalize-space($t))">
                <value-of select="f:prefix('Section 1 - Identification', '1.2.2', 'QB006', (
                    concat('EntityBeTin=', q:EntityBe/q:EntityBeTin)
                ))"/> The filing entity of box 1.2.2 must appear among the taxpayers listed in box 1.1.1.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB007" errorType="Section 1 - Identification" ruleId="QB007">
        <p class="rule">The declaration of a group must always carry an IBAN account number (box 1.2.13) and the matching bank identification code (box 1.2.14).</p>
        <p class="description">BankInformation_Type declares BankInformationIban and BankInformationBic as mandatory and restricts them with xsd:pattern "[A-Z]{2}\d{2}[A-Z0-9]{11,30}" and "([a-zA-Z0-9]{8}|[a-zA-Z0-9]{11})". Presence and shape are asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future relaxation of BankInformation_Type surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:Identification/q:EntityBe/q:EntityBeBankInformation">
            <assert test="matches(normalize-space(q:BankInformationIban), '^[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}$')">
                <value-of select="f:prefix('Section 1 - Identification', '1.2.13', 'QB007', (
                    concat('BankInformationIban=', q:BankInformationIban)
                ))"/> Box 1.2.13 must carry an IBAN account number.
            </assert>
            <assert test="matches(normalize-space(q:BankInformationBic), '^([a-zA-Z0-9]{8}|[a-zA-Z0-9]{11})$')">
                <value-of select="f:prefix('Section 1 - Identification', '1.2.14', 'QB007', (
                    concat('BankInformationBic=', q:BankInformationBic)
                ))"/> Box 1.2.14 must carry a bank identification code of 8 or 11 alphanumeric characters.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB008" errorType="Section 1 - Identification" ruleId="QB008">
        <p class="rule">Boxes 1.2.3 to 1.2.12 carry the Belgian address of the filing entity, so the country code of box 1.2.12 is BE.</p>
        <p class="description">The explanatory note states that these boxes always carry the Belgian address of the filer. The wording is a principle rather than an absolute ("in principe"), so a non-Belgian country code is reported as an error to be confirmed by the filer rather than as a structural impossibility.</p>
        <rule context="q:QdmttBody/q:Identification/q:EntityBe/q:EntityBeAddress">
            <assert test="normalize-space(q:CountryCode) = 'BE'">
                <value-of select="f:prefix('Section 1 - Identification', '1.2.12', 'QB008', (
                    concat('EntityBeTin=', ../q:EntityBeTin),
                    concat('CountryCode=', q:CountryCode)
                ))"/> The address of the filing entity is expected to be a Belgian address, so box 1.2.12 must be 'BE'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB009" errorType="Section 1 - Identification" ruleId="QB009">
        <p class="rule">The start date of the reporting fiscal year (box 1.3.1.3) cannot precede 31 December 2023.</p>
        <p class="description">StartDate restricts xsd:date with minInclusive "2023-12-31". The floor is asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future relaxation of the StartDate facet surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:Identification/q:MneGroup/q:MneStartFiscalYear[. castable as xs:date]">
            <assert test="xs:date(.) ge xs:date('2023-12-31')">
                <value-of select="f:prefix('Section 1 - Identification', '1.3.1.3', 'QB009', (
                    concat('MneStartFiscalYear=', .)
                ))"/> The reporting fiscal year cannot start before 31 December 2023.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB010" errorType="Section 1 - Identification" ruleId="QB010">
        <p class="rule">The assessment year of the declaration follows from the end date of the reporting fiscal year (box 1.3.1.4): assessment year 2024 covers reporting fiscal years closed on 31 December 2023 or closed during 2024 before 31 December, and assessment year 2025 covers those closed on 31 December 2024 or closed during 2025 before 31 December. The end date must fall in one of these two windows and must come after the start date of box 1.3.1.3.</p>
        <p class="description">The declaration carries no assessment-year element: the scope of each assessment year is stated only on the cover of its return and of its explanatory note, as a window of closing dates of the reporting fiscal year. Assessment year N covers the closing dates from 31 December N-1 to 30 December N, so the assessment year is the calendar year of the day following box 1.3.1.4. The returns, the explanatory notes and the XSD schema version of assessment years 2024 and 2025 are identical apart from that window, so every other rule of this set applies unchanged to both. A fiscal year closing before 31 December 2023, or on or after 31 December 2025, belongs to an assessment year this rule set does not cover and is reported here rather than validated as if it belonged to a covered year.</p>
        <rule context="q:QdmttBody/q:Identification/q:MneGroup[q:MneEndFiscalYear castable as xs:date]">
            <let name="endDate" value="xs:date(q:MneEndFiscalYear)"/>
            <let name="startDate" value="xs:date(q:MneStartFiscalYear[. castable as xs:date])"/>
            <let name="assessmentYear" value="f:assessmentYear($endDate)"/>
            <assert test="$assessmentYear = (2024, 2025)">
                <value-of select="f:prefix('Section 1 - Identification', '1.3.1.4', 'QB010', (
                    concat('MneEndFiscalYear=', q:MneEndFiscalYear),
                    concat('AssessmentYear=', $assessmentYear)
                ))"/> The reporting fiscal year must close on 31 December 2023 or during 2024 before 31 December (assessment year 2024), or on 31 December 2024 or during 2025 before 31 December (assessment year 2025). Any other closing date belongs to an assessment year this rule set does not cover.
            </assert>
            <assert test="empty($startDate) or $endDate gt $startDate">
                <value-of select="f:prefix('Section 1 - Identification', '1.3.1.3 - 1.3.1.4', 'QB010', (
                    concat('MneStartFiscalYear=', q:MneStartFiscalYear),
                    concat('MneEndFiscalYear=', q:MneEndFiscalYear)
                ))"/> The end date of the reporting fiscal year must come after its start date.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB011" errorType="Section 1 - Identification" ruleId="QB011">
        <p class="rule">Box 1.3.2.2 (exchange rate) must only be completed where the presentation currency of box 1.3.2.1 is a currency other than the euro.</p>
        <p class="description">CfsCurrency_Type is a choice between CfsCurrencyEuro, which fixes the currency to EUR and carries no exchange rate, and CfsCurrencyNotEuro, which carries both a currency and a mandatory exchange rate. The schema does not prevent the CfsCurrencyNotEuro branch from repeating EUR, which would report an exchange rate for a euro presentation currency.</p>
        <rule context="q:QdmttBody/q:Identification/q:CFS/q:CfsCurrencyNotEuro">
            <assert test="normalize-space(q:CfsCurrency) != 'EUR'">
                <value-of select="f:prefix('Section 1 - Identification', '1.3.2.1 - 1.3.2.2', 'QB011', (
                    concat('CfsCurrency=', q:CfsCurrency),
                    concat('CfsExchangeRate=', q:CfsExchangeRate)
                ))"/> A euro presentation currency must be reported through CfsCurrencyEuro, without an exchange rate in box 1.3.2.2.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB012" errorType="Section 1 - Identification" ruleId="QB012">
        <p class="rule">The exchange rate of box 1.3.2.2 must be strictly positive.</p>
        <p class="description">Box 5.3.1.f converts box 5.3.1.e into euro by dividing it by the exchange rate of box 1.3.2.2, so a zero or negative rate makes the conversion impossible or meaningless. DecimalMaxSixPlaces only limits the number of decimals.</p>
        <rule context="q:QdmttBody/q:Identification/q:CFS/q:CfsCurrencyNotEuro/q:CfsExchangeRate">
            <assert test="number(.) gt 0">
                <value-of select="f:prefix('Section 1 - Identification', '1.3.2.2', 'QB012', (
                    concat('CfsExchangeRate=', .)
                ))"/> The exchange rate used to convert the presentation currency into euro must be strictly positive.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB013" errorType="Section 2 - Group structure" ruleId="QB013">
        <p class="rule">The GloBE status of the ultimate parent entity (box 2.1.1.5) is limited to GIR301, GIR302, GIR303, GIR304, GIR306, GIR310, GIR311 and GIR316. All relevant options must be reported.</p>
        <p class="description">GlobeStatusUpe_EnumType lists exactly those eight values, a narrower set than the fifteen values allowed for Belgian group entities in box 2.1.2.5, and the element is unbounded so several statuses may be reported. The narrower value set is asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future widening of GlobeStatusUpe_EnumType surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:Upe/q:GlobeStatus">
            <assert test="normalize-space(.) = ('GIR301', 'GIR302', 'GIR303', 'GIR304', 'GIR306', 'GIR310', 'GIR311', 'GIR316')">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.1.5', 'QB013', (
                    concat('Upe Tin=', ../q:Tin),
                    concat('GlobeStatus=', .)
                ))"/> Box 2.1.1.5 must be one of GIR301, GIR302, GIR303, GIR304, GIR306, GIR310, GIR311 or GIR316.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB014" errorType="Section 2 - Group structure" ruleId="QB014">
        <p class="rule">Where the ultimate parent entity is an excluded entity, its type (box 2.1.1.6) is one of GIR601, GIR602, GIR603, GIR604, GIR605 or GIR606, and only one option may be reported.</p>
        <p class="description">ExcludedEntityTypeUpe_EnumType lists exactly those six values and the ExcludedEntity element has maxOccurs="1". Both the value set and the single-value constraint are asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future widening of the enumeration or of the cardinality surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:Upe">
            <assert test="every $t in q:ExcludedEntity satisfies normalize-space($t) = ('GIR601', 'GIR602', 'GIR603', 'GIR604', 'GIR605', 'GIR606')">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.1.6', 'QB014', (
                    concat('Upe Tin=', q:Tin),
                    concat('ExcludedEntity=', string-join(q:ExcludedEntity, ' '))
                ))"/> Box 2.1.1.6 must be one of GIR601, GIR602, GIR603, GIR604, GIR605 or GIR606.
            </assert>
            <assert test="count(q:ExcludedEntity) le 1">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.1.6', 'QB014', (
                    concat('Upe Tin=', q:Tin),
                    concat('ExcludedEntity lines=', string(count(q:ExcludedEntity)))
                ))"/> Only one excluded entity type may be reported in box 2.1.1.6.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB015" errorType="Section 2 - Group structure" ruleId="QB015">
        <p class="rule">Box 2.1.1.6 must be completed when, and only when, the GloBE status of the ultimate parent entity in box 2.1.1.5 includes GIR316 (excluded entity).</p>
        <p class="description">Box 2.1.1.6 is captioned "where the ultimate parent entity is an excluded entity - type". The schema makes the element optional without tying it to the GloBE status, so both directions of the link are checked here.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:Upe">
            <assert test="not(q:GlobeStatus = 'GIR316') or exists(q:ExcludedEntity)">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.1.5 - 2.1.1.6', 'QB015', (
                    concat('Upe Tin=', q:Tin),
                    concat('GlobeStatus=', string-join(q:GlobeStatus, ' '))
                ))"/> An ultimate parent entity reported with GloBE status GIR316 must also carry the excluded entity type in box 2.1.1.6.
            </assert>
            <assert test="not(q:ExcludedEntity) or q:GlobeStatus = 'GIR316'">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.1.5 - 2.1.1.6', 'QB015', (
                    concat('Upe Tin=', q:Tin),
                    concat('ExcludedEntity=', q:ExcludedEntity)
                ))"/> Box 2.1.1.6 may only be completed when the GloBE status of box 2.1.1.5 includes GIR316.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB016" errorType="Section 2 - Group structure" ruleId="QB016">
        <p class="rule">Where the ultimate parent entity is established in Belgium, box 2.1.1.4 must not be completed.</p>
        <p class="description">Box 2.1.1.4 carries the Belgian tax identification number of a foreign ultimate parent entity that happens to hold one. When the ultimate parent entity is established in Belgium its Crossroads Bank for Enterprises number is already reported in box 2.1.1.3, so box 2.1.1.4 would duplicate it.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:Upe[normalize-space(q:Jurisdiction) = 'BE']">
            <assert test="not(q:TinBe)">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.1.4', 'QB016', (
                    concat('Upe Tin=', q:Tin),
                    concat('TinBe=', q:TinBe)
                ))"/> Box 2.1.1.4 must be left empty when the ultimate parent entity is established in Belgium.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB017" errorType="Section 2 - Group structure" ruleId="QB017">
        <p class="rule">Where the ultimate parent entity is established in Belgium, box 2.1.1.3 carries its Crossroads Bank for Enterprises number, i.e. exactly 10 digits.</p>
        <p class="description">Box 2.1.1.3 is typed as a free-form international tax identification number, so the schema cannot narrow it. The explanatory note requires the Belgian enterprise number when the ultimate parent entity is established in Belgium.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:Upe[normalize-space(q:Jurisdiction) = 'BE']">
            <assert test="matches(normalize-space(q:Tin), '^[0-9]{10}$')">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.1.3', 'QB017', (
                    concat('Upe Tin=', q:Tin)
                ))"/> A Belgian ultimate parent entity must be identified in box 2.1.1.3 by its 10-digit Crossroads Bank for Enterprises number.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB018" errorType="Section 2 - Group structure" ruleId="QB018">
        <p class="rule">Boxes 2.1.1.3 and 2.1.1.4 must never carry the Pillar 2 identification number reported in box 1.3.1.2.</p>
        <p class="description">The explanatory note repeats for both boxes that the Pillar 2 identification number obtained on registration with the Crossroads Bank for Enterprises is never reported there. It belongs in box 1.3.1.2 only.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:Upe">
            <let name="pillar2Id" value="normalize-space(ancestor::q:QdmttBody/q:Identification/q:MneGroup/q:MnePillar2IdentificationNumber)"/>
            <assert test="normalize-space(q:Tin) != $pillar2Id">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.1.3', 'QB018', (
                    concat('Upe Tin=', q:Tin),
                    concat('MnePillar2IdentificationNumber=', $pillar2Id)
                ))"/> Box 2.1.1.3 must not carry the Pillar 2 identification number of box 1.3.1.2.
            </assert>
            <assert test="not(q:TinBe) or normalize-space(q:TinBe) != $pillar2Id">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.1.4', 'QB018', (
                    concat('Upe TinBe=', q:TinBe),
                    concat('MnePillar2IdentificationNumber=', $pillar2Id)
                ))"/> Box 2.1.1.4 must not carry the Pillar 2 identification number of box 1.3.1.2.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB019" errorType="Section 2 - Group structure" ruleId="QB019">
        <p class="rule">Boxes 2.1.2.1 and 2.1.3.1 always report Belgium, because only Belgian group entities, joint ventures, joint venture affiliates and excluded entities are reported in those sections.</p>
        <p class="description">Both EntitiesBe/Jurisdiction and ExcludedEntitiesBe/Jurisdiction are declared with fixed="BE". The constraint is asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future removal of either fixed value surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe/q:Jurisdiction
                     | q:QdmttBody/q:GroupStructure/q:ExcludedEntitiesBe/q:Jurisdiction">
            <assert test="normalize-space(.) = 'BE'">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.1 - 2.1.3.1', 'QB019', (
                    concat('Tin=', ../q:Tin),
                    concat('Jurisdiction=', .)
                ))"/> Boxes 2.1.2.1 and 2.1.3.1 must report 'BE'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB020" errorType="Section 2 - Group structure" ruleId="QB020">
        <p class="rule">The GloBE status of a Belgian group entity, joint venture or joint venture affiliate (box 2.1.2.5) is one of GIR301 to GIR315. All relevant options must be reported.</p>
        <p class="description">GlobeStatus_EnumType lists exactly those fifteen values and the element is unbounded. The value set is asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future widening of GlobeStatus_EnumType surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe/q:GlobeStatus">
            <assert test="normalize-space(.) = ('GIR301', 'GIR302', 'GIR303', 'GIR304', 'GIR305', 'GIR306', 'GIR307', 'GIR308', 'GIR309', 'GIR310', 'GIR311', 'GIR312', 'GIR313', 'GIR314', 'GIR315')">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.5', 'QB020', (
                    concat('Tin=', ../q:Tin),
                    concat('GlobeStatus=', .)
                ))"/> Box 2.1.2.5 must be one of GIR301 to GIR315.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB021" errorType="Section 2 - Group structure" ruleId="QB021">
        <p class="rule">Box 2.1.2.4 must only be completed for a Belgian permanent establishment of a foreign main entity, i.e. when the GloBE status of box 2.1.2.5 includes GIR305.</p>
        <p class="description">Box 2.1.2.4 carries the tax identification number allocated to the main entity in the jurisdiction where the main entity is established. It is only meaningful when the reported entity is a permanent establishment.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe[q:TinMainEntityJurisdiction]">
            <assert test="q:GlobeStatus = 'GIR305'">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.4', 'QB021', (
                    concat('Tin=', q:Tin),
                    concat('GlobeStatus=', string-join(q:GlobeStatus, ' ')),
                    concat('TinMainEntityJurisdiction=', q:TinMainEntityJurisdiction)
                ))"/> Box 2.1.2.4 may only be completed when the entity is a permanent establishment (GloBE status GIR305).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB022" errorType="Section 2 - Group structure" ruleId="QB022">
        <p class="rule">Every group entity, joint venture and joint venture affiliate is assigned to exactly one subgroup. Box 2.1.2.6 carries the identification number of that subgroup as reported in box 3.1.3.</p>
        <p class="description">The subgroup identifier of box 2.1.2.6 must match one of the subgroups declared in section 3 of the declaration, otherwise the entity is attached to a subgroup that is not computed.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe/q:SubGroup">
            <assert test="exists(key('f:subGroupById', normalize-space(.), ancestor::q:QdmttBody))">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.6', 'QB022', (
                    concat('Tin=', ../q:Tin),
                    concat('SubGroup=', .),
                    concat('DeclaredSubGroups=', string-join(for $i in ancestor::q:QdmttBody/q:SubGroup/q:SubGroupIdentification/q:IdSubgroup return normalize-space($i), ' '))
                ))"/> Box 2.1.2.6 must reference a subgroup declared in box 3.1.3.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB023" errorType="Section 2 - Group structure" ruleId="QB023">
        <p class="rule">Where no tax identification number is available for the subgroup referenced in box 2.1.2.6, the value "NOTIN" followed by a unique sequence number is reported, for example "NOTIN1".</p>
        <p class="description">Box 2.1.2.6 repeats the subgroup identifier of box 3.1.3, which uses the sequence-numbered form of NOTIN. This differs from box 2.1.2.8, where a bare "NOTIN" without sequence number is used.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe/q:SubGroup[starts-with(normalize-space(.), 'NOTIN')]">
            <assert test="matches(normalize-space(.), '^NOTIN[0-9]+$')">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.6', 'QB023', (
                    concat('Tin=', ../q:Tin),
                    concat('SubGroup=', .)
                ))"/> A NOTIN subgroup identifier in box 2.1.2.6 must carry a unique sequence number, for example 'NOTIN1'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB024" errorType="Section 2 - Group structure" ruleId="QB024">
        <p class="rule">The type of owner in box 2.1.2.7 is one of GIR801, GIR802, GIR803, GIR804, GIR805 or GIR806, and only one option may be reported per ownership interest.</p>
        <p class="description">OwnershipType_EnumType lists exactly those six values and Ownership/Type occurs once per ownership interest. Both constraints are asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future widening of the enumeration or of the cardinality surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe/q:Ownership">
            <assert test="every $t in q:Type satisfies normalize-space($t) = ('GIR801', 'GIR802', 'GIR803', 'GIR804', 'GIR805', 'GIR806')">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.7', 'QB024', (
                    concat('EntitiesBe Tin=', ../q:Tin),
                    concat('Type=', string-join(q:Type, ' '))
                ))"/> Box 2.1.2.7 must be one of GIR801, GIR802, GIR803, GIR804, GIR805 or GIR806.
            </assert>
            <assert test="count(q:Type) = 1">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.7', 'QB024', (
                    concat('EntitiesBe Tin=', ../q:Tin),
                    concat('Type lines=', string(count(q:Type)))
                ))"/> Exactly one owner type may be reported per ownership interest in box 2.1.2.7.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB025" errorType="Section 2 - Group structure" ruleId="QB025">
        <p class="rule">Ownership interests held by excluded entities (GIR805) and by non-group entities (GIR806) are reported on an aggregated basis, so box 2.1.2.8 carries the value "NOTIN" without a sequence number.</p>
        <p class="description">The explanatory note contrasts this bare "NOTIN" with the sequence-numbered form used in box 3.1.3: here the value follows from aggregated reporting rather than from the absence of a tax identification number, so no unique sequence number is allocated.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe/q:Ownership[normalize-space(q:Type[1]) = ('GIR805', 'GIR806')]">
            <assert test="normalize-space(q:Tin) = 'NOTIN'">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.8', 'QB025', (
                    concat('EntitiesBe Tin=', ../q:Tin),
                    concat('Type=', q:Type),
                    concat('Ownership Tin=', q:Tin)
                ))"/> An aggregated GIR805 or GIR806 ownership interest must report exactly 'NOTIN' in box 2.1.2.8, without a sequence number.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB026" errorType="Section 2 - Group structure" ruleId="QB026">
        <p class="rule">Ownership interests held by the ultimate parent entity, group entities, joint ventures or joint venture affiliates (GIR801 to GIR804) are reported individually, so box 2.1.2.8 carries a real tax identification number and not a NOTIN value.</p>
        <p class="description">The explanatory note only allows the NOTIN value in box 2.1.2.8 for the aggregated GIR805 and GIR806 lines. Reading this as excluding NOTIN for the individually reported owner types is an interpretation of the note, which does not state the negative case explicitly.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe/q:Ownership[normalize-space(q:Type[1]) = ('GIR801', 'GIR802', 'GIR803', 'GIR804')]">
            <assert test="not(starts-with(normalize-space(q:Tin), 'NOTIN'))">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.8', 'QB026', (
                    concat('EntitiesBe Tin=', ../q:Tin),
                    concat('Type=', q:Type),
                    concat('Ownership Tin=', q:Tin)
                ))"/> Box 2.1.2.8 must carry a tax identification number for owner types GIR801 to GIR804. NOTIN is reserved for the aggregated GIR805 and GIR806 lines.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB027" errorType="Section 2 - Group structure" ruleId="QB027">
        <p class="rule">Ownership interests held by excluded entities and by non-group entities are each reported as a single aggregated amount, so an entity carries at most one GIR805 line and at most one GIR806 line.</p>
        <p class="description">Where several excluded entities hold a direct ownership interest in a group entity, joint venture or joint venture affiliate, the aggregated percentage held by all excluded entities is reported. The same applies to non-group entities.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe">
            <assert test="count(q:Ownership[normalize-space(q:Type[1]) = 'GIR805']) le 1">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.7', 'QB027', (
                    concat('Tin=', q:Tin),
                    concat('GIR805 lines=', string(count(q:Ownership[normalize-space(q:Type[1]) = 'GIR805'])))
                ))"/> Ownership interests held by excluded entities must be aggregated into a single GIR805 line per entity.
            </assert>
            <assert test="count(q:Ownership[normalize-space(q:Type[1]) = 'GIR806']) le 1">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.7', 'QB027', (
                    concat('Tin=', q:Tin),
                    concat('GIR806 lines=', string(count(q:Ownership[normalize-space(q:Type[1]) = 'GIR806'])))
                ))"/> Ownership interests held by non-group entities must be aggregated into a single GIR806 line per entity.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB028" errorType="Section 2 - Group structure" ruleId="QB028">
        <p class="rule">The ownership interest of box 2.1.2.9 is rounded to two decimals as a percentage and reported as a decimal between 0 and 1, where 0 is 0% and 1 is 100%. For instance, 14.126% becomes 14.13%, reported as 0.1413.</p>
        <p class="description">The percentage simple type restricts xsd:decimal with minInclusive 0, maxInclusive 1 and fractionDigits 4. Two decimals on the percentage are exactly four decimals on the fraction. Both the range and the precision are asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future relaxation of the percentage facets surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe/q:Ownership/q:OwnershipInterest">
            <assert test="number(.) ge 0e0 and number(.) le 1e0">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.9', 'QB028', (
                    concat('EntitiesBe Tin=', ../../q:Tin),
                    concat('OwnershipInterest=', .)
                ))"/> Box 2.1.2.9 must be a decimal between 0 and 1.
            </assert>
            <assert test="matches(normalize-space(.), '^[+-]?([0-9]+(\.[0-9]{1,4})?|\.[0-9]{1,4})$')">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.9', 'QB028', (
                    concat('EntitiesBe Tin=', ../../q:Tin),
                    concat('OwnershipInterest=', .)
                ))"/> Box 2.1.2.9 must carry at most four decimals, which is a percentage rounded to two decimals.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB029" errorType="Section 2 - Group structure" ruleId="QB029">
        <p class="rule">The ownership interests reported for one group entity, joint venture or joint venture affiliate must not exceed 100% in total.</p>
        <p class="description">Interests held by individuals are not reported because individuals are not entities, so the reported total may be less than 100%. It can never exceed 100%: indirect interests held through excluded or non-group entities replace the direct interest of those entities rather than adding to it.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe">
            <assert test="f:dsum(q:Ownership/q:OwnershipInterest) le 1.0001e0">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.9', 'QB029', (
                    concat('Tin=', q:Tin),
                    concat('SumOwnershipInterest=', string(f:dsum(q:Ownership/q:OwnershipInterest)))
                ))"/> The ownership interests reported in box 2.1.2.9 for one entity must not exceed 100% in total.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB030" errorType="Section 2 - Group structure" ruleId="QB030">
        <p class="rule">Where the group entity is a permanent establishment, its main entity is reported as the owner and 100% is reported in box 2.1.2.9.</p>
        <p class="description">Only the 100% ownership interest is checked. The note also says the main entity is reported "in box 2.1.2.7", but box 2.1.2.7 holds the owner type enumeration and box 2.1.2.8 the owner identifier, so the owner identity half of the sentence cannot be checked without guessing which box was meant.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe[q:GlobeStatus = 'GIR305']">
            <assert test="count(q:Ownership) = 1 and f:n(q:Ownership/q:OwnershipInterest) eq 1e0">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.9', 'QB030', (
                    concat('Tin=', q:Tin),
                    concat('Ownership lines=', string(count(q:Ownership))),
                    concat('OwnershipInterest=', string-join(q:Ownership/q:OwnershipInterest, ' '))
                ))"/> A permanent establishment must report a single ownership interest of 100% (value 1) in box 2.1.2.9.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB031" errorType="Section 2 - Group structure" ruleId="QB031">
        <p class="rule">The type of a Belgian excluded entity (box 2.1.3.5) is one of GIR1001 to GIR1008, and only one option may be reported.</p>
        <p class="description">ExcludedEntityType_EnumType lists exactly those eight values and ExcludedEntityType occurs once per excluded entity. Both constraints are asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future widening of the enumeration or of the cardinality surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:ExcludedEntitiesBe">
            <assert test="every $t in q:ExcludedEntityType satisfies normalize-space($t) = ('GIR1001', 'GIR1002', 'GIR1003', 'GIR1004', 'GIR1005', 'GIR1006', 'GIR1007', 'GIR1008')">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.3.5', 'QB031', (
                    concat('Tin=', q:Tin),
                    concat('ExcludedEntityType=', string-join(q:ExcludedEntityType, ' '))
                ))"/> Box 2.1.3.5 must be one of GIR1001 to GIR1008.
            </assert>
            <assert test="count(q:ExcludedEntityType) = 1">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.3.5', 'QB031', (
                    concat('Tin=', q:Tin),
                    concat('ExcludedEntityType lines=', string(count(q:ExcludedEntityType)))
                ))"/> Exactly one excluded entity type may be reported in box 2.1.3.5.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB032" errorType="Section 2 - Group structure" ruleId="QB032">
        <p class="rule">Box 2.1.3.4 must only be completed for a Belgian permanent establishment of a foreign main entity, and then carries the tax identification number allocated in the jurisdiction of the main entity.</p>
        <p class="description">Unlike Belgian group entities, Belgian excluded entities carry no GloBE status in the declaration, so nothing in the document says whether an excluded entity is a permanent establishment. That half of the rule cannot be evaluated against the XML. What is checkable is asserted: the identifier of box 2.1.3.4 belongs to a foreign main entity, so it must differ from the Belgian Crossroads Bank for Enterprises number of box 2.1.3.3, and where the optional issuedBy attribute is supplied it must name a jurisdiction other than Belgium.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:ExcludedEntitiesBe[q:TinMainEntityJurisdiction]">
            <assert test="normalize-space(q:TinMainEntityJurisdiction) != normalize-space(q:Tin)">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.3.4', 'QB032', (
                    concat('Tin=', q:Tin),
                    concat('TinMainEntityJurisdiction=', q:TinMainEntityJurisdiction)
                ))"/> Box 2.1.3.4 identifies the foreign main entity, so it must differ from the Belgian enterprise number of box 2.1.3.3.
            </assert>
            <assert test="not(q:TinMainEntityJurisdiction/@issuedBy) or normalize-space(q:TinMainEntityJurisdiction/@issuedBy) != 'BE'">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.3.4', 'QB032', (
                    concat('Tin=', q:Tin),
                    concat('issuedBy=', q:TinMainEntityJurisdiction/@issuedBy)
                ))"/> Box 2.1.3.4 carries the identifier allocated in the jurisdiction of a foreign main entity, so it cannot be issued by Belgium.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB033" errorType="Section 3 - Safe harbours" ruleId="QB033">
        <p class="rule">Box 3.1.1 always reports Belgium, given the computation base of the domestic top-up tax.</p>
        <p class="description">SubGroupIdentification/JurisdictionSubGroup is declared with fixed="BE". The constraint is asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future removal of the fixed value surfaces as a divergence between the explanatory note and the schema. Boxes 4.1.1 and 5.1.1 are the same element.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:SubGroupIdentification/q:JurisdictionSubGroup">
            <assert test="normalize-space(.) = 'BE'">
                <value-of select="f:prefix('Section 3 - Safe harbours', '3.1.1', 'QB033', (
                    concat('SubGroup=', ../q:IdSubgroup),
                    concat('JurisdictionSubGroup=', .)
                ))"/> Box 3.1.1 must report 'BE'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB034" errorType="Section 3 - Safe harbours" ruleId="QB034">
        <p class="rule">The subgroup type of box 3.1.2 is one of GIR1601, GIR1602, GIR1603, GIR1604, GIR1605, GIR1607 or GIR1608. GIR1606 is not a valid value for the domestic top-up tax declaration.</p>
        <p class="description">TypeofSubGroup_EnumType lists exactly those seven values. The GIR value GIR1606 is deliberately absent from the enumeration. The narrower value set is asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future widening of TypeofSubGroup_EnumType, in particular a reinstatement of GIR1606, surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:SubGroupIdentification/q:TypeSubgroup">
            <assert test="normalize-space(.) = ('GIR1601', 'GIR1602', 'GIR1603', 'GIR1604', 'GIR1605', 'GIR1607', 'GIR1608')">
                <value-of select="f:prefix('Section 3 - Safe harbours', '3.1.2', 'QB034', (
                    concat('SubGroup=', ../q:IdSubgroup),
                    concat('TypeSubgroup=', .)
                ))"/> Box 3.1.2 must be one of GIR1601, GIR1602, GIR1603, GIR1604, GIR1605, GIR1607 or GIR1608. GIR1606 is not allowed.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB035" errorType="Section 3 - Safe harbours" ruleId="QB035">
        <p class="rule">Where no tax identification number is available for the subgroup, box 3.1.3 reports the value "NOTIN" followed by a unique sequence number, for example "NOTIN1".</p>
        <p class="description">Box 3.1.3 carries the tax identification number of the entity at the top of the ownership structure of the subgroup. The identifier is a free-form tax identification number in the schema, so the NOTIN convention is not enforced there.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:SubGroupIdentification/q:IdSubgroup[starts-with(normalize-space(.), 'NOTIN')]">
            <assert test="matches(normalize-space(.), '^NOTIN[0-9]+$')">
                <value-of select="f:prefix('Section 3 - Safe harbours', '3.1.3', 'QB035', (
                    concat('IdSubgroup=', .)
                ))"/> A NOTIN subgroup identifier in box 3.1.3 must carry a unique sequence number, for example 'NOTIN1'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB036" errorType="Section 3 - Safe harbours" ruleId="QB036">
        <p class="rule">Each subgroup carries its own identifier in box 3.1.3, so the identifiers reported across the declaration must all be different.</p>
        <p class="description">A subgroup must be identified whenever a separate computation is required, and several subgroups may exist in Belgium. Sections 4, 5 and 7 all address a subgroup through this identifier, so duplicates make the declaration ambiguous.</p>
        <rule context="q:QdmttBody">
            <assert test="count(q:SubGroup) = count(distinct-values(for $i in q:SubGroup/q:SubGroupIdentification/q:IdSubgroup return normalize-space($i)))">
                <value-of select="f:prefix('Section 3 - Safe harbours', '3.1.3', 'QB036', (
                    concat('IdSubgroup=', string-join(q:SubGroup/q:SubGroupIdentification/q:IdSubgroup, ' '))
                ))"/> Every subgroup must carry a distinct identifier in box 3.1.3.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB037" errorType="Section 3 - Safe harbours" ruleId="QB037">
        <p class="rule">NOTIN sequence numbering in box 3.1.3 starts at "NOTIN1", even where only one subgroup has no tax identification number available.</p>
        <p class="description">The explanatory note is explicit that the same subgroup always carries a unique sequence number starting with "NOTIN1". A declaration whose NOTIN identifiers start at NOTIN2 or higher does not follow that numbering.</p>
        <rule context="q:QdmttBody">
            <let name="notins" value="for $i in q:SubGroup/q:SubGroupIdentification/q:IdSubgroup[starts-with(normalize-space(.), 'NOTIN')] return normalize-space($i)"/>
            <assert test="empty($notins) or $notins = 'NOTIN1'">
                <value-of select="f:prefix('Section 3 - Safe harbours', '3.1.3', 'QB037', (
                    concat('NOTIN identifiers=', string-join($notins, ' '))
                ))"/> NOTIN subgroup identifiers must be numbered from 'NOTIN1' upwards.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB038" errorType="Section 3 - Safe harbours" ruleId="QB038">
        <p class="rule">Only one safe harbour option may be reported in box 3.2.1.1. Where the conditions of several options are met, the filer chooses the one that is applied.</p>
        <p class="description">JurisdictionSafeHarbourElection occurs at most once within JurisdictionExceptions. The single-value constraint is asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future widening of the cardinality surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:SafeHarbours/q:JurisdictionExceptions">
            <assert test="count(q:JurisdictionSafeHarbourElection) le 1">
                <value-of select="f:prefix('Section 3 - Safe harbours', '3.2.1.1', 'QB038', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('JurisdictionSafeHarbourElection=', string-join(q:JurisdictionSafeHarbourElection, ' '))
                ))"/> Only one safe harbour option may be reported in box 3.2.1.1.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB039" errorType="Section 3 - Safe harbours" ruleId="QB039">
        <p class="rule">The options GIR1207, GIR1208 and GIR1209 (permanent safe harbours) must not be selected in box 3.2.1.1 for assessment years 2024 and 2025.</p>
        <p class="description">The schema enumeration of safe harbours still carries the three permanent safe harbour codes, but the explanatory notes for assessment year 2024 and for assessment year 2025 each forbid them for their own assessment year, in identical terms. Only the transitional country-by-country reporting safe harbours GIR1203, GIR1204 and GIR1205 may be used.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:SafeHarbours/q:JurisdictionExceptions/q:JurisdictionSafeHarbourElection">
            <assert test="not(normalize-space(.) = ('GIR1207', 'GIR1208', 'GIR1209'))">
                <value-of select="f:prefix('Section 3 - Safe harbours', '3.2.1.1', 'QB039', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('JurisdictionSafeHarbourElection=', .)
                ))"/> The permanent safe harbours GIR1207, GIR1208 and GIR1209 must not be selected for assessment years 2024 and 2025.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB040" errorType="Section 3 - Safe harbours" ruleId="QB040">
        <p class="rule">Where the transitional country-by-country reporting safe harbour is applied to a subgroup, the subgroup type of box 3.1.2 must be reported as GIR1607 instead of GIR1601 and as GIR1608 instead of GIR1605.</p>
        <p class="description">The link works both ways: a subgroup under a GIR1203, GIR1204 or GIR1205 election must not keep the ordinary types GIR1601 or GIR1605, and the transitional types GIR1607 and GIR1608 must not be used without such an election.</p>
        <rule context="q:QdmttBody/q:SubGroup">
            <let name="election" value="normalize-space(q:SafeHarbours/q:JurisdictionExceptions/q:JurisdictionSafeHarbourElection[1])"/>
            <let name="isCbcrSafeHarbour" value="$election = ('GIR1203', 'GIR1204', 'GIR1205')"/>
            <assert test="not($isCbcrSafeHarbour) or not(q:SubGroupIdentification/q:TypeSubgroup = ('GIR1601', 'GIR1605'))">
                <value-of select="f:prefix('Section 3 - Safe harbours', '3.1.2 - 3.2.1.1', 'QB040', (
                    concat('SubGroup=', q:SubGroupIdentification/q:IdSubgroup),
                    concat('TypeSubgroup=', string-join(q:SubGroupIdentification/q:TypeSubgroup, ' ')),
                    concat('JurisdictionSafeHarbourElection=', $election)
                ))"/> A subgroup under the transitional country-by-country reporting safe harbour must be typed GIR1607 rather than GIR1601, or GIR1608 rather than GIR1605.
            </assert>
            <assert test="not(q:SubGroupIdentification/q:TypeSubgroup = ('GIR1607', 'GIR1608')) or $isCbcrSafeHarbour">
                <value-of select="f:prefix('Section 3 - Safe harbours', '3.1.2 - 3.2.1.1', 'QB040', (
                    concat('SubGroup=', q:SubGroupIdentification/q:IdSubgroup),
                    concat('TypeSubgroup=', string-join(q:SubGroupIdentification/q:TypeSubgroup, ' ')),
                    concat('JurisdictionSafeHarbourElection=', $election)
                ))"/> Subgroup types GIR1607 and GIR1608 may only be used together with a GIR1203, GIR1204 or GIR1205 election in box 3.2.1.1.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB041" errorType="Section 4 - Elections" ruleId="QB041">
        <p class="rule">Boxes 4.1.1, 4.1.2 and 4.1.3 repeat the jurisdiction, subgroup type and subgroup identifier of boxes 3.1.1, 3.1.2 and 3.1.3.</p>
        <p class="description">The concordance table maps 4.1.1, 4.1.2 and 4.1.3 to boxes 3.1.1, 3.1.2 and 3.1.3 with the note "Cf. 3.1.1", so the schema collapses two boxes of the return into one SubGroupIdentification element per subgroup and no equality between them can be observed. What is checkable is asserted: section 4.1 can only repeat section 3.1 if each subgroup carries exactly one SubGroupIdentification block whose three values are all present and non-blank.</p>
        <rule context="q:QdmttBody/q:SubGroup">
            <assert test="count(q:SubGroupIdentification) = 1">
                <value-of select="f:prefix('Section 4 - Elections', '4.1.1 - 4.1.3', 'QB041', (
                    concat('SubGroupIdentification blocks=', string(count(q:SubGroupIdentification)))
                ))"/> Boxes 4.1.1, 4.1.2 and 4.1.3 read the single subgroup identification block of the subgroup, so exactly one such block must be reported.
            </assert>
            <assert test="normalize-space(q:SubGroupIdentification[1]/q:JurisdictionSubGroup[1]) != ''
                          and exists(q:SubGroupIdentification[1]/q:TypeSubgroup)
                          and (every $t in q:SubGroupIdentification[1]/q:TypeSubgroup satisfies normalize-space($t) != '')
                          and normalize-space(q:SubGroupIdentification[1]/q:IdSubgroup[1]) != ''">
                <value-of select="f:prefix('Section 4 - Elections', '4.1.1 - 4.1.3', 'QB041', (
                    concat('JurisdictionSubGroup=', string-join(q:SubGroupIdentification/q:JurisdictionSubGroup, ' ')),
                    concat('TypeSubgroup=', string-join(q:SubGroupIdentification/q:TypeSubgroup, ' ')),
                    concat('IdSubgroup=', string-join(q:SubGroupIdentification/q:IdSubgroup, ' '))
                ))"/> Boxes 4.1.1, 4.1.2 and 4.1.3 must carry the jurisdiction, subgroup type and subgroup identifier of boxes 3.1.1, 3.1.2 and 3.1.3, so all three values must be filled in.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB042" errorType="Section 4 - Elections" ruleId="QB042">
        <p class="rule">Where GIR1203, GIR1204 or GIR1205 is applied to a subgroup in box 3.2.1.1, section 4 must not be completed for that subgroup.</p>
        <p class="description">A subgroup under the transitional country-by-country reporting safe harbour reports no jurisdictional and no entity elections, because the safe harbour replaces the ordinary computation.</p>
        <rule context="q:QdmttBody/q:SubGroup">
            <let name="election" value="normalize-space(q:SafeHarbours/q:JurisdictionExceptions/q:JurisdictionSafeHarbourElection[1])"/>
            <assert test="not($election = ('GIR1203', 'GIR1204', 'GIR1205')) or not(q:Elections)">
                <value-of select="f:prefix('Section 4 - Elections', '4', 'QB042', (
                    concat('SubGroup=', q:SubGroupIdentification/q:IdSubgroup),
                    concat('JurisdictionSafeHarbourElection=', $election)
                ))"/> Section 4 must be left empty for a subgroup under the transitional country-by-country reporting safe harbour.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB043" errorType="Section 4 - Elections" ruleId="QB043">
        <p class="rule">Section 4.2.b must only be completed where the election of art. 13, § 7 W 19.12.2023 (box 4.2.a.2.e) is made.</p>
        <p class="description">The five information boxes 4.2.b.1 to 4.2.b.5 live inside the Art13Paragraph7 element, whose Status flag records whether the election is made. The schema makes the five amounts mandatory once Art13Paragraph7 is present, so the remaining check is that the election is actually made.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Elections/q:JurisdictionalElections/q:JurisdictionFiveYearElections/q:Art13Paragraph7">
            <assert test="f:isTrue(q:Status)">
                <value-of select="f:prefix('Section 4 - Elections', '4.2.b', 'QB043', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('Status=', q:Status)
                ))"/> Section 4.2.b may only be reported when the art. 13, § 7 election of box 4.2.a.2.e is made.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB044" errorType="Section 4 - Elections" ruleId="QB044">
        <p class="rule">Box 4.2.b.5 (closing balance of the owner's investment in a qualified ownership interest) equals box 4.2.b.2 (prior years balance) plus box 4.2.b.3 (increase) minus box 4.2.b.4 (decrease).</p>
        <p class="description">The explanatory note does not restate this arithmetic, but the concordance table maps boxes 4.2.b.1 to 4.2.b.5 onto GIR boxes 3.2.3.1.b.1 to 3.2.3.1.b.5, where the closing balance is defined by exactly this roll-forward. The check is derived from that mapping and applied within a 1% tolerance.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Elections/q:JurisdictionalElections/q:JurisdictionFiveYearElections/q:Art13Paragraph7[q:OutstandingBalance]">
            <let name="expected" value="f:n(q:QualOwnerIntentBalance) + f:n(q:Additions) - f:n(q:Reductions)"/>
            <assert test="f:amountsWithin1pct(f:n(q:OutstandingBalance), $expected)">
                <value-of select="f:prefix('Section 4 - Elections', '4.2.b.5', 'QB044', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('OutstandingBalance=', q:OutstandingBalance),
                    concat('Expected=', string($expected))
                ))"/> Box 4.2.b.5 must equal box 4.2.b.2 plus box 4.2.b.3 minus box 4.2.b.4, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB045" errorType="Section 4 - Elections" ruleId="QB045">
        <p class="rule">The qualifying loss election of art. 18, § 1 W 19.12.2023 (box 4.2.a.5.j) is made per jurisdiction and may be made only once.</p>
        <p class="description">The election lives inside each subgroup in the XML, but the note states that it is a jurisdictional election that can be made only once. Since the declaration covers a single jurisdiction, at most one subgroup may report the election as made.</p>
        <rule context="q:QdmttBody">
            <let name="madeCount" value="count(q:SubGroup/q:Elections/q:JurisdictionalElections/q:JurisdictionOtherElections/q:Art18Paragraph1[f:isTrue(q:Status)])"/>
            <assert test="$madeCount le 1">
                <value-of select="f:prefix('Section 4 - Elections', '4.2.a.5.j', 'QB045', (
                    concat('Elections made=', string($madeCount))
                ))"/> The art. 18, § 1 qualifying loss election of box 4.2.a.5.j may be reported as made for one subgroup only, because it is a single jurisdictional election.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB046" errorType="Section 4 - Elections" ruleId="QB046">
        <p class="rule">Boxes 4.3.6.k.1 and 4.3.7.1 identify the same group entity as box 4.3.1.</p>
        <p class="description">The concordance table maps 4.3.6.k.1 and 4.3.7.1 to box 4.3.1 with the note "Cf. 4.3.1", so the schema collapses three boxes of the return into the single Entity element of an EntityElections block and no equality between them can be observed. What is checkable is asserted: where an art. 38, § 4 election (section 4.3.6.k) or art. 46 information (section 4.3.7) is reported, the block must carry exactly one non-blank Entity, since that is the only value the three boxes can read.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Elections/q:EntityElections[q:EntityOtherElections/q:Art38Paragraph4 or q:EntityFiveYearElections/q:Art46]">
            <assert test="count(q:Entity) = 1 and normalize-space(q:Entity[1]) != ''">
                <value-of select="f:prefix('Section 4 - Elections', '4.3.6.k.1 - 4.3.7.1', 'QB046', (
                    concat('SubGroup=', string-join(ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup, ' ')),
                    concat('Entity lines=', string(count(q:Entity))),
                    concat('Entity=', string-join(q:Entity, ' '))
                ))"/> Boxes 4.3.6.k.1 and 4.3.7.1 must identify the entity of box 4.3.1, which requires exactly one non-blank entity identifier in the elections block.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB047" errorType="Section 4 - Elections" ruleId="QB047">
        <p class="rule">Box 4.3.1 identifies a group entity, or a member of a joint venture group, for which an election is made. That entity must be one of the entities declared in section 2.</p>
        <p class="description">Section 2 declares the ultimate parent entity, the Belgian group entities, joint ventures and joint venture affiliates, and the Belgian excluded entities. An election reported for an identifier that appears nowhere in section 2 points at an entity that is not part of the declared group structure. The note does not state this constraint explicitly. It is derived from the fact that the elections are made per declared entity.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Elections/q:EntityElections/q:Entity">
            <let name="knownTins" value="for $t in ancestor::q:QdmttBody/q:GroupStructure/(q:Upe/q:Tin | q:Upe/q:TinBe | q:EntitiesBe/q:Tin | q:ExcludedEntitiesBe/q:Tin) return normalize-space($t)"/>
            <assert test="normalize-space(.) = $knownTins">
                <value-of select="f:prefix('Section 4 - Elections', '4.3.1', 'QB047', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('Entity=', .)
                ))"/> Box 4.3.1 must identify an entity declared in section 2 of the declaration.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB048" errorType="Section 4 - Elections" ruleId="QB048">
        <p class="rule">The qualifying loss election of art. 18, § 6 W 19.12.2023 (box 4.3.6.j) is limited to the ultimate parent entity.</p>
        <p class="description">The entity reported in box 4.3.1 for an art. 18, § 6 election must therefore be the ultimate parent entity of box 2.1.1.3, or its Belgian tax identification number of box 2.1.1.4.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Elections/q:EntityElections[f:isTrue(q:EntityOtherElections/q:Art18Paragraph6/q:Status)]">
            <let name="upeTins" value="for $t in ancestor::q:QdmttBody/q:GroupStructure/q:Upe/(q:Tin | q:TinBe) return normalize-space($t)"/>
            <assert test="normalize-space(q:Entity) = $upeTins">
                <value-of select="f:prefix('Section 4 - Elections', '4.3.6.j', 'QB048', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('Entity=', q:Entity),
                    concat('Upe=', string-join($upeTins, ' '))
                ))"/> The art. 18, § 6 qualifying loss election of box 4.3.6.j may only be made for the ultimate parent entity.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB049" errorType="Section 4 - Elections" ruleId="QB049">
        <p class="rule">Even where the simplified computation of art. 62/2 W 19.12.2023 (box 4.3.2.a) is elected for one or more entities of a subgroup, the options GIR1207, GIR1208 and GIR1209 must not be selected in box 3.2.1.1.</p>
        <p class="description">The election only changes how the qualifying income or loss, the qualifying revenue and the adjusted covered taxes of those entities are computed. It does not by itself reduce the domestic top-up tax to nil and it does not open the permanent safe harbours.</p>
        <rule context="q:QdmttBody/q:SubGroup">
            <let name="hasArt62Slash2" value="some $e in q:Elections/q:EntityElections/q:EntityAnnualElections/q:Art62Slash2 satisfies f:isTrue($e)"/>
            <let name="election" value="normalize-space(q:SafeHarbours/q:JurisdictionExceptions/q:JurisdictionSafeHarbourElection[1])"/>
            <assert test="not($hasArt62Slash2) or not($election = ('GIR1207', 'GIR1208', 'GIR1209'))">
                <value-of select="f:prefix('Section 4 - Elections', '4.3.2.a - 3.2.1.1', 'QB049', (
                    concat('SubGroup=', q:SubGroupIdentification/q:IdSubgroup),
                    concat('JurisdictionSafeHarbourElection=', $election)
                ))"/> Electing the simplified computation of art. 62/2 does not allow GIR1207, GIR1208 or GIR1209 to be selected in box 3.2.1.1.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB050" errorType="Section 4 - Elections" ruleId="QB050">
        <p class="rule">The filer also makes the election of box 4.2.a.1.d (carry-forward of an excess negative tax expense, art. 16, § 2 W 19.12.2023) where the election of art. 15, § 6 W 19.12.2023 is made.</p>
        <p class="description">Documentation only. The rule is a conditional whose condition is the art. 15, § 6 election, which is not a box of the domestic top-up tax return and has no element or attribute anywhere in the QDMTT schema. Nothing in the document reveals whether the condition holds, so no partial or proxy assertion is available either: asserting the consequence unconditionally would wrongly require every filer to make the art. 16, § 2 election.</p>
    </pattern>

    <pattern id="rule-QB051" errorType="Section 5 - Computation" ruleId="QB051">
        <p class="rule">Boxes 5.1.1, 5.1.2 and 5.1.3 repeat the jurisdiction, subgroup type and subgroup identifier of boxes 3.1.1, 3.1.2 and 3.1.3.</p>
        <p class="description">The concordance table maps 5.1.1, 5.1.2 and 5.1.3 to boxes 3.1.1, 3.1.2 and 3.1.3 with the note "Cf. 3.1.1", so the schema collapses two boxes of the return into one SubGroupIdentification element per subgroup and no equality between them can be observed. What is checkable is asserted: section 5.1 can only repeat section 3.1 if each subgroup carries exactly one SubGroupIdentification block whose three values are all present and non-blank.</p>
        <rule context="q:QdmttBody/q:SubGroup">
            <assert test="count(q:SubGroupIdentification) = 1">
                <value-of select="f:prefix('Section 5 - Computation', '5.1.1 - 5.1.3', 'QB051', (
                    concat('SubGroupIdentification blocks=', string(count(q:SubGroupIdentification)))
                ))"/> Boxes 5.1.1, 5.1.2 and 5.1.3 read the single subgroup identification block of the subgroup, so exactly one such block must be reported.
            </assert>
            <assert test="normalize-space(q:SubGroupIdentification[1]/q:JurisdictionSubGroup[1]) != ''
                          and exists(q:SubGroupIdentification[1]/q:TypeSubgroup)
                          and (every $t in q:SubGroupIdentification[1]/q:TypeSubgroup satisfies normalize-space($t) != '')
                          and normalize-space(q:SubGroupIdentification[1]/q:IdSubgroup[1]) != ''">
                <value-of select="f:prefix('Section 5 - Computation', '5.1.1 - 5.1.3', 'QB051', (
                    concat('JurisdictionSubGroup=', string-join(q:SubGroupIdentification/q:JurisdictionSubGroup, ' ')),
                    concat('TypeSubgroup=', string-join(q:SubGroupIdentification/q:TypeSubgroup, ' ')),
                    concat('IdSubgroup=', string-join(q:SubGroupIdentification/q:IdSubgroup, ' '))
                ))"/> Boxes 5.1.1, 5.1.2 and 5.1.3 must carry the jurisdiction, subgroup type and subgroup identifier of boxes 3.1.1, 3.1.2 and 3.1.3, so all three values must be filled in.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB052" errorType="Section 5 - Computation" ruleId="QB052">
        <p class="rule">Where GIR1203 (transitional country-by-country reporting safe harbour, de minimis test) or GIR1204 (simplified effective tax rate test) is applied, only boxes 5.1.1, 5.1.2 and 5.1.3 are completed, boxes 5.3.1.e and 5.3.1.f are filled with 0, and the other boxes of section 5 are left empty.</p>
        <p class="description">Boxes 5.1.1 to 5.1.3 are the subgroup identification, which the schema always carries. The remaining check is that the rate computation and the detail of the adjusted covered domestic taxes are absent, that the top-up tax amount block carries nothing but the two zero amounts, and that both amounts are zero.</p>
        <rule context="q:QdmttBody/q:SubGroup[normalize-space(q:SafeHarbours/q:JurisdictionExceptions/q:JurisdictionSafeHarbourElection[1]) = ('GIR1203', 'GIR1204')]/q:Calculation">
            <let name="subGroupId" value="string(../q:SubGroupIdentification/q:IdSubgroup)"/>
            <assert test="not(q:CalculationQdmttRate) and not(q:AdjustedCoveredTaxQdmttDetail)">
                <value-of select="f:prefix('Section 5 - Computation', '5.2 - 5.4', 'QB052', (
                    concat('SubGroup=', $subGroupId)
                ))"/> Sections 5.2 and 5.4 must be left empty under a GIR1203 or GIR1204 safe harbour.
            </assert>
            <assert test="not(q:CalculationQdmttAmount/(q:TopUpTaxPercentageQdmtt | q:SubstanceExclusion | q:ExcessProfits | q:AdditionalTopUpTax))">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.a - 5.3.1.d', 'QB052', (
                    concat('SubGroup=', $subGroupId)
                ))"/> Boxes 5.3.1.a to 5.3.1.d must be left empty under a GIR1203 or GIR1204 safe harbour.
            </assert>
            <assert test="f:n(q:CalculationQdmttAmount/q:QdmttSubGroup) eq 0e0 and f:n(q:CalculationQdmttAmount/q:QdmttSubGroup_Euro) eq 0e0">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.e - 5.3.1.f', 'QB052', (
                    concat('SubGroup=', $subGroupId),
                    concat('QdmttSubGroup=', q:CalculationQdmttAmount/q:QdmttSubGroup),
                    concat('QdmttSubGroup_Euro=', q:CalculationQdmttAmount/q:QdmttSubGroup_Euro)
                ))"/> Boxes 5.3.1.e and 5.3.1.f must both be 0 under a GIR1203 or GIR1204 safe harbour.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB053" errorType="Section 5 - Computation" ruleId="QB053">
        <p class="rule">Where GIR1205 (transitional country-by-country reporting safe harbour, routine profits test) is applied, only boxes 5.1.1, 5.1.2, 5.1.3 and 5.3.1.b are completed, boxes 5.3.1.e and 5.3.1.f are filled with 0, and the other boxes of section 5 are left empty.</p>
        <p class="description">GIR1205 differs from GIR1203 and GIR1204 in that box 5.3.1.b, the substance-based income exclusion, is also reported. Box 5.3.1.b is treated as optional here because of the documented exception where the group reports no profit, or a loss, before income tax.</p>
        <rule context="q:QdmttBody/q:SubGroup[normalize-space(q:SafeHarbours/q:JurisdictionExceptions/q:JurisdictionSafeHarbourElection[1]) = 'GIR1205']/q:Calculation">
            <let name="subGroupId" value="string(../q:SubGroupIdentification/q:IdSubgroup)"/>
            <assert test="not(q:CalculationQdmttRate) and not(q:AdjustedCoveredTaxQdmttDetail)">
                <value-of select="f:prefix('Section 5 - Computation', '5.2 - 5.4', 'QB053', (
                    concat('SubGroup=', $subGroupId)
                ))"/> Sections 5.2 and 5.4 must be left empty under a GIR1205 safe harbour.
            </assert>
            <assert test="not(q:CalculationQdmttAmount/(q:TopUpTaxPercentageQdmtt | q:ExcessProfits | q:AdditionalTopUpTax))">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.a, 5.3.1.c, 5.3.1.d', 'QB053', (
                    concat('SubGroup=', $subGroupId)
                ))"/> Only box 5.3.1.b may be completed among boxes 5.3.1.a to 5.3.1.d under a GIR1205 safe harbour.
            </assert>
            <assert test="f:n(q:CalculationQdmttAmount/q:QdmttSubGroup) eq 0e0 and f:n(q:CalculationQdmttAmount/q:QdmttSubGroup_Euro) eq 0e0">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.e - 5.3.1.f', 'QB053', (
                    concat('SubGroup=', $subGroupId),
                    concat('QdmttSubGroup=', q:CalculationQdmttAmount/q:QdmttSubGroup),
                    concat('QdmttSubGroup_Euro=', q:CalculationQdmttAmount/q:QdmttSubGroup_Euro)
                ))"/> Boxes 5.3.1.e and 5.3.1.f must both be 0 under a GIR1205 safe harbour.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB054" errorType="Section 5 - Computation" ruleId="QB054">
        <p class="rule">Where the transitional country-by-country reporting safe harbour routine profits test (GIR1205) is applied, the filer exceptionally does not complete box 5.3.1.b if the group reports no profit, or a loss, before income tax within the meaning of art. 63, 4° W 19.12.2023.</p>
        <p class="description">The profit or loss before income tax is taken from the country-by-country report and is not reported in the domestic top-up tax declaration, so whether an omission of box 5.3.1.b is justified cannot be verified against the XML. That part of the rule is honoured by treating box 5.3.1.b as optional under GIR1205 rather than as mandatory. What is checkable is asserted: the substance-based income exclusion is a carve-out of payroll and tangible asset amounts, so where box 5.3.1.b is completed under GIR1205 it cannot be negative.</p>
        <rule context="q:QdmttBody/q:SubGroup[normalize-space(q:SafeHarbours/q:JurisdictionExceptions/q:JurisdictionSafeHarbourElection[1]) = 'GIR1205']/q:Calculation/q:CalculationQdmttAmount[q:SubstanceExclusion]">
            <assert test="number(q:SubstanceExclusion) ge 0e0">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.b', 'QB054', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('SubstanceExclusion=', q:SubstanceExclusion)
                ))"/> Box 5.3.1.b cannot be negative under a GIR1205 safe harbour. Where the group reports no profit or a loss before income tax the box is left empty instead.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB055" errorType="Section 5 - Computation" ruleId="QB055">
        <p class="rule">Where the de minimis exclusion of box 3.2.2.1 is applied to a subgroup, only boxes 5.1.1, 5.1.2, 5.1.3, 5.2.1.a, 5.2.1.b, 5.3.1.d, 5.3.1.e and 5.3.1.f are completed for that subgroup.</p>
        <p class="description">Every other box of section 5 must be left empty: boxes 5.2.1.c to 5.2.1.g in the rate computation, boxes 5.3.1.a to 5.3.1.c in the top-up tax computation, and the whole of section 5.4.</p>
        <rule context="q:QdmttBody/q:SubGroup[f:isTrue(q:SafeHarbours/q:JurisdictionExceptions/q:DeMinimisElection)]/q:Calculation">
            <let name="subGroupId" value="string(../q:SubGroupIdentification/q:IdSubgroup)"/>
            <assert test="not(q:CalculationQdmttRate/(q:IncomeTaxExpense | q:AdjustedCoveredTax | q:Art19Paragraph1.3.4.5MinusBEWHT | q:AdjustedCoveredTaxQdmtt | q:EtrQdmtt))">
                <value-of select="f:prefix('Section 5 - Computation', '5.2.1.c - 5.2.1.g', 'QB055', (
                    concat('SubGroup=', $subGroupId)
                ))"/> Under the de minimis exclusion only boxes 5.2.1.a and 5.2.1.b may be completed in section 5.2.
            </assert>
            <assert test="not(q:CalculationQdmttAmount/(q:TopUpTaxPercentageQdmtt | q:SubstanceExclusion | q:ExcessProfits))">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.a - 5.3.1.c', 'QB055', (
                    concat('SubGroup=', $subGroupId)
                ))"/> Under the de minimis exclusion boxes 5.3.1.a, 5.3.1.b and 5.3.1.c must be left empty.
            </assert>
            <assert test="not(q:AdjustedCoveredTaxQdmttDetail)">
                <value-of select="f:prefix('Section 5 - Computation', '5.4', 'QB055', (
                    concat('SubGroup=', $subGroupId)
                ))"/> Under the de minimis exclusion section 5.4 must be left empty.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB056" errorType="Section 5 - Computation" ruleId="QB056">
        <p class="rule">Where box 5.2.1.b reports a net qualifying loss, boxes 5.2.1.g, 5.3.1.a, 5.3.1.b and 5.3.1.c are not completed for the subgroup, while boxes 5.3.1.d, 5.3.1.e and 5.3.1.f are completed because an additional domestic top-up tax may still be due.</p>
        <p class="description">No domestic top-up tax rate is computed on a net qualifying loss. Boxes 5.3.1.e and 5.3.1.f are mandatory in the schema, so only the presence of box 5.3.1.d is checked on top of the four boxes that must stay empty.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Calculation[number(q:CalculationQdmttRate/q:NetGlobeIncome) lt 0]">
            <let name="subGroupId" value="string(../q:SubGroupIdentification/q:IdSubgroup)"/>
            <assert test="not(q:CalculationQdmttRate/q:EtrQdmtt)">
                <value-of select="f:prefix('Section 5 - Computation', '5.2.1.g', 'QB056', (
                    concat('SubGroup=', $subGroupId),
                    concat('NetGlobeIncome=', q:CalculationQdmttRate/q:NetGlobeIncome),
                    concat('EtrQdmtt=', q:CalculationQdmttRate/q:EtrQdmtt)
                ))"/> Box 5.2.1.g must be left empty where box 5.2.1.b reports a net qualifying loss.
            </assert>
            <assert test="not(q:CalculationQdmttAmount/(q:TopUpTaxPercentageQdmtt | q:SubstanceExclusion | q:ExcessProfits))">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.a - 5.3.1.c', 'QB056', (
                    concat('SubGroup=', $subGroupId),
                    concat('NetGlobeIncome=', q:CalculationQdmttRate/q:NetGlobeIncome)
                ))"/> Boxes 5.3.1.a, 5.3.1.b and 5.3.1.c must be left empty where box 5.2.1.b reports a net qualifying loss.
            </assert>
            <assert test="exists(q:CalculationQdmttAmount/q:AdditionalTopUpTax)">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.d', 'QB056', (
                    concat('SubGroup=', $subGroupId),
                    concat('NetGlobeIncome=', q:CalculationQdmttRate/q:NetGlobeIncome)
                ))"/> Box 5.3.1.d must be completed where box 5.2.1.b reports a net qualifying loss.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB057" errorType="Section 5 - Computation" ruleId="QB057">
        <p class="rule">Where the election of art. 62/2 W 19.12.2023 (box 4.3.2.a) is made for all Belgian entities of a subgroup, boxes 5.2.1.a and 5.2.1.c are not completed for that subgroup.</p>
        <p class="description">The members of a subgroup are the entities of box 2.1.2.3 whose box 2.1.2.6 points at that subgroup. The rule only bites where the subgroup has at least one declared member and every one of them carries the art. 62/2 election.</p>
        <rule context="q:QdmttBody/q:SubGroup">
            <let name="subGroupId" value="normalize-space(q:SubGroupIdentification/q:IdSubgroup)"/>
            <let name="memberTins" value="for $t in key('f:entityBeBySubGroup', $subGroupId, ancestor::q:QdmttBody)/q:Tin return normalize-space($t)"/>
            <let name="electedTins" value="for $e in q:Elections/q:EntityElections[f:isTrue(q:EntityAnnualElections/q:Art62Slash2)]/q:Entity return normalize-space($e)"/>
            <let name="isElectedForAll" value="exists($memberTins) and (every $t in $memberTins satisfies $t = $electedTins)"/>
            <assert test="not($isElectedForAll) or not(q:Calculation/q:CalculationQdmttRate/(q:FANIL | q:IncomeTaxExpense))">
                <value-of select="f:prefix('Section 5 - Computation', '5.2.1.a - 5.2.1.c', 'QB057', (
                    concat('SubGroup=', $subGroupId),
                    concat('Members=', string-join($memberTins, ' '))
                ))"/> Boxes 5.2.1.a and 5.2.1.c must be left empty where the art. 62/2 election is made for all Belgian entities of the subgroup.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB058" errorType="Section 5 - Computation" ruleId="QB058">
        <p class="rule">Box 5.2.1.f (adjusted covered domestic taxes) equals box 5.2.1.d (adjusted covered taxes) reduced by box 5.2.1.e (amounts allocated to Belgian group entities under art. 19, §§ 1, 3, 4 and 5, excluding the qualifying Belgian withholding tax).</p>
        <p class="description">The check only runs where box 5.2.1.d is present. Where the filer applies the administrative simplification linked to the qualified domestic top-up tax safe harbour, boxes 5.2.1.d and 5.2.1.e are omitted while box 5.2.1.f still carries the correct amount, and there is then nothing to recompute.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Calculation/q:CalculationQdmttRate[q:AdjustedCoveredTax and q:AdjustedCoveredTaxQdmtt]">
            <let name="expected" value="f:n(q:AdjustedCoveredTax) - f:n(q:Art19Paragraph1.3.4.5MinusBEWHT)"/>
            <assert test="f:amountsWithin1pct(f:n(q:AdjustedCoveredTaxQdmtt), $expected)">
                <value-of select="f:prefix('Section 5 - Computation', '5.2.1.f', 'QB058', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('AdjustedCoveredTaxQdmtt=', q:AdjustedCoveredTaxQdmtt),
                    concat('Expected=', string($expected))
                ))"/> Box 5.2.1.f must equal box 5.2.1.d minus box 5.2.1.e, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB059" errorType="Section 5 - Computation" ruleId="QB059">
        <!--
            Documented deviation. Where the domestic top-up tax rate is negative because the adjusted
            covered domestic taxes are negative, a material error made while developing the XSD schema
            makes it impossible to report the negative amount for assessment years 2024 and 2025:
            percentage2 has minInclusive="0". The explanatory note of each of the two assessment
            years instructs filers to report 0 in box 5.2.1.g in that case, so the assertion expects
            0 rather than the true rate there.
        -->
        <p class="rule">Box 5.2.1.g (domestic top-up tax rate) is the ratio of box 5.2.1.f over box 5.2.1.b. Where that ratio is negative it cannot be reported for assessment years 2024 and 2025 and 0 is reported instead.</p>
        <p class="description">The explanatory notes for assessment years 2024 and 2025 each attribute, in identical terms, the impossibility of reporting a negative rate to a material error made while developing the XSD schema of the return, and instruct the filer to report 0 exceptionally. This assertion therefore expects 0 whenever the ratio recomputed from boxes 5.2.1.f and 5.2.1.b is negative, and the ratio itself otherwise. No rate is computed on a net qualifying loss, so the check only runs where box 5.2.1.b is strictly positive.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Calculation/q:CalculationQdmttRate[q:EtrQdmtt]">
            <let name="denominator" value="f:n(q:NetGlobeIncome)"/>
            <let name="isComputable" value="exists(q:NetGlobeIncome) and exists(q:AdjustedCoveredTaxQdmtt) and $denominator gt 0e0"/>
            <let name="trueRate" value="if ($isComputable) then f:n(q:AdjustedCoveredTaxQdmtt) div $denominator else 0e0"/>
            <assert test="not($isComputable) or (if ($trueRate lt 0e0) then f:n(q:EtrQdmtt) eq 0e0 else f:ratesWithin1pct(f:n(q:EtrQdmtt), $trueRate))">
                <value-of select="f:prefix('Section 5 - Computation', '5.2.1.g', 'QB059', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('EtrQdmtt=', q:EtrQdmtt),
                    concat('AdjustedCoveredTaxQdmtt=', q:AdjustedCoveredTaxQdmtt),
                    concat('NetGlobeIncome=', q:NetGlobeIncome),
                    concat('ComputedRate=', string($trueRate))
                ))"/> Box 5.2.1.g must equal box 5.2.1.f divided by box 5.2.1.b, or 0 where that ratio is negative and cannot be reported for assessment years 2024 and 2025.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB060" errorType="Section 5 - Computation" ruleId="QB060">
        <p class="rule">Boxes 5.2.1.g and 5.3.1.a are expressed as percentages rounded to four decimals and reported as a decimal between 0 and 1, where 0 is 0% and 1 is 100%. For instance, 14.12346% becomes 14.1235%, reported as 0.141235.</p>
        <p class="description">The percentage2 simple type restricts xsd:decimal with minInclusive 0, maxInclusive 1 and fractionDigits 6. Four decimals on the percentage are exactly six decimals on the fraction. Both the range and the precision are asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future change of the percentage2 facets surfaces as a divergence between the explanatory note and the schema. The minInclusive facet is the cause of the documented impossibility of reporting a negative rate in box 5.2.1.g for assessment years 2024 and 2025, and the maxInclusive facet likewise caps box 5.3.1.a at 100% although the note's own arithmetic, 15% minus a negative rate, can exceed it.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Calculation/q:CalculationQdmttRate/q:EtrQdmtt
                     | q:QdmttBody/q:SubGroup/q:Calculation/q:CalculationQdmttAmount/q:TopUpTaxPercentageQdmtt">
            <assert test="number(.) ge 0e0 and number(.) le 1e0">
                <value-of select="f:prefix('Section 5 - Computation', '5.2.1.g - 5.3.1.a', 'QB060', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('Element=', local-name(.)),
                    concat('Value=', .)
                ))"/> Boxes 5.2.1.g and 5.3.1.a must be a decimal between 0 and 1.
            </assert>
            <assert test="matches(normalize-space(.), '^[+-]?([0-9]+(\.[0-9]{1,6})?|\.[0-9]{1,6})$')">
                <value-of select="f:prefix('Section 5 - Computation', '5.2.1.g - 5.3.1.a', 'QB060', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('Element=', local-name(.)),
                    concat('Value=', .)
                ))"/> Boxes 5.2.1.g and 5.3.1.a must carry at most six decimals, which is a percentage rounded to four decimals.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB061" errorType="Section 5 - Computation" ruleId="QB061">
        <!--
            Documented deviation, mirror of QB059. Box 5.3.1.a keeps using the true, possibly negative,
            domestic top-up tax rate even though box 5.2.1.g had to be filed as 0: the note states that
            the material error in the XSD schema has no impact on the computation of the top-up tax
            percentage. The expected value is therefore recomputed from boxes 5.2.1.f and 5.2.1.b, not
            read from box 5.2.1.g. Where the true rate cannot be recomputed and box 5.2.1.g is 0, the
            two readings (a true rate of 0 and a suppressed negative rate) are indistinguishable and
            the assertion is skipped rather than guessing.
        -->
        <p class="rule">Box 5.3.1.a (top-up tax percentage) equals the 15% minimum tax rate reduced by the domestic top-up tax rate of box 5.2.1.g. Where that rate is negative, the percentage exceeds 15%: a rate of -4% gives a percentage of 19%.</p>
        <p class="description">The note states that the impossibility of reporting a negative amount in box 5.2.1.g, caused by a material error made while developing the XSD schema, has no impact on the computation of the top-up tax percentage. The expected value is therefore 15% minus the rate recomputed from boxes 5.2.1.f and 5.2.1.b, which reintroduces the negative rate that box 5.2.1.g had to report as 0.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Calculation/q:CalculationQdmttAmount[q:TopUpTaxPercentageQdmtt]">
            <let name="rate" value="../q:CalculationQdmttRate"/>
            <let name="denominator" value="f:n($rate/q:NetGlobeIncome)"/>
            <let name="isTrueRateKnown" value="exists($rate/q:NetGlobeIncome) and exists($rate/q:AdjustedCoveredTaxQdmtt) and $denominator gt 0e0"/>
            <let name="trueRate" value="if ($isTrueRateKnown) then f:n($rate/q:AdjustedCoveredTaxQdmtt) div $denominator else f:n($rate/q:EtrQdmtt)"/>
            <let name="isCarveOutIndistinguishable" value="not($isTrueRateKnown) and f:n($rate/q:EtrQdmtt) eq 0e0"/>
            <assert test="$isCarveOutIndistinguishable or f:ratesWithin1pct(f:n(q:TopUpTaxPercentageQdmtt), 1.5e-1 - $trueRate)">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.a', 'QB061', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('TopUpTaxPercentageQdmtt=', q:TopUpTaxPercentageQdmtt),
                    concat('EtrQdmtt=', $rate/q:EtrQdmtt),
                    concat('TrueRate=', string($trueRate)),
                    concat('Expected=', string(1.5e-1 - $trueRate))
                ))"/> Box 5.3.1.a must equal 15% minus the domestic top-up tax rate, using the true rate even where box 5.2.1.g had to report 0 for a negative rate.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB062" errorType="Section 5 - Computation" ruleId="QB062">
        <p class="rule">Box 5.3.1.c (excess profits) equals box 5.2.1.b (net qualifying income of the Belgian group entities) reduced by box 5.3.1.b (substance-based income exclusion in Belgium).</p>
        <p class="description">The check only runs where boxes 5.2.1.b and 5.3.1.c are both present. Box 5.3.1.b is treated as 0 when absent, which matches the case where no substance-based income exclusion is claimed.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Calculation/q:CalculationQdmttAmount[q:ExcessProfits and ../q:CalculationQdmttRate/q:NetGlobeIncome]">
            <let name="expected" value="f:n(../q:CalculationQdmttRate/q:NetGlobeIncome) - f:n(q:SubstanceExclusion)"/>
            <assert test="f:amountsWithin1pct(f:n(q:ExcessProfits), $expected)">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.c', 'QB062', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('ExcessProfits=', q:ExcessProfits),
                    concat('Expected=', string($expected))
                ))"/> Box 5.3.1.c must equal box 5.2.1.b minus box 5.3.1.b, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB063" errorType="Section 5 - Computation" ruleId="QB063">
        <p class="rule">Box 5.3.1.e (domestic top-up tax in presentation currency) equals box 5.3.1.a multiplied by box 5.3.1.c, plus box 5.3.1.d.</p>
        <p class="description">Boxes left empty count as 0, so the formula also covers the cases where boxes 5.3.1.a and 5.3.1.c are not completed: under the de minimis exclusion or on a net qualifying loss, box 5.3.1.e then reduces to box 5.3.1.d, and under a transitional safe harbour it reduces to 0.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Calculation/q:CalculationQdmttAmount">
            <let name="expected" value="f:n(q:TopUpTaxPercentageQdmtt) * f:n(q:ExcessProfits) + f:n(q:AdditionalTopUpTax)"/>
            <assert test="f:amountsWithin1pct(f:n(q:QdmttSubGroup), $expected)">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.e', 'QB063', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('QdmttSubGroup=', q:QdmttSubGroup),
                    concat('TopUpTaxPercentageQdmtt=', q:TopUpTaxPercentageQdmtt),
                    concat('ExcessProfits=', q:ExcessProfits),
                    concat('AdditionalTopUpTax=', q:AdditionalTopUpTax),
                    concat('Expected=', string($expected))
                ))"/> Box 5.3.1.e must equal box 5.3.1.a multiplied by box 5.3.1.c plus box 5.3.1.d, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB064" errorType="Section 5 - Computation" ruleId="QB064">
        <p class="rule">Box 5.3.1.f is always reported in euro. Where the presentation currency is the euro, boxes 5.3.1.e and 5.3.1.f carry the same amount. Otherwise box 5.3.1.e is converted by dividing it by the exchange rate of box 1.3.2.2.</p>
        <p class="description">The note is explicit that box 5.3.1.f is completed even when the presentation currency is the euro, and that the conversion is a division by the exchange rate of box 1.3.2.2, which is the rate of the last day of the reporting fiscal year as published by the European Central Bank.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Calculation/q:CalculationQdmttAmount">
            <let name="cfs" value="ancestor::q:QdmttBody/q:Identification/q:CFS"/>
            <let name="isEuro" value="exists($cfs/q:CfsCurrencyEuro)"/>
            <let name="exchangeRate" value="f:n($cfs/q:CfsCurrencyNotEuro/q:CfsExchangeRate)"/>
            <let name="expected" value="if ($isEuro) then f:n(q:QdmttSubGroup) else (if ($exchangeRate gt 0e0) then f:n(q:QdmttSubGroup) div $exchangeRate else f:n(q:QdmttSubGroup_Euro))"/>
            <assert test="f:amountsWithin1pct(f:n(q:QdmttSubGroup_Euro), $expected)">
                <value-of select="f:prefix('Section 5 - Computation', '5.3.1.f', 'QB064', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('QdmttSubGroup_Euro=', q:QdmttSubGroup_Euro),
                    concat('QdmttSubGroup=', q:QdmttSubGroup),
                    concat('CfsExchangeRate=', $cfs/q:CfsCurrencyNotEuro/q:CfsExchangeRate),
                    concat('Expected=', string($expected))
                ))"/> Box 5.3.1.f must equal box 5.3.1.e when the presentation currency is the euro, and box 5.3.1.e divided by the exchange rate of box 1.3.2.2 otherwise, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB065" errorType="Section 5 - Computation" ruleId="QB065">
        <p class="rule">Box 5.4.f equals the sum of boxes 5.4.a, 5.4.b, 5.4.c and 5.4.d reduced by box 5.4.e.</p>
        <p class="description">Boxes 5.4.a to 5.4.d are the amounts allocated to Belgian group entities under art. 19, §§ 1, 3, 4 and 5 W 19.12.2023, and box 5.4.e is the Belgian withholding tax levied on distributions of a group entity established in Belgium.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Calculation/q:AdjustedCoveredTaxQdmttDetail[../q:CalculationQdmttRate/q:Art19Paragraph1.3.4.5MinusBEWHT]">
            <let name="expected" value="f:n(q:Art19Paragraph1) + f:n(q:Art19Paragraph3) + f:n(q:Art19Paragraph4) + f:n(q:Art19Paragraph5) - f:n(q:BeWithholdingTax)"/>
            <assert test="f:amountsWithin1pct(f:n(../q:CalculationQdmttRate/q:Art19Paragraph1.3.4.5MinusBEWHT), $expected)">
                <value-of select="f:prefix('Section 5 - Computation', '5.4.f', 'QB065', (
                    concat('SubGroup=', ancestor::q:SubGroup/q:SubGroupIdentification/q:IdSubgroup),
                    concat('Art19Paragraph1.3.4.5MinusBEWHT=', ../q:CalculationQdmttRate/q:Art19Paragraph1.3.4.5MinusBEWHT),
                    concat('Expected=', string($expected))
                ))"/> Box 5.4.f must equal boxes 5.4.a plus 5.4.b plus 5.4.c plus 5.4.d, minus box 5.4.e, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB066" errorType="Section 5 - Computation" ruleId="QB066">
        <p class="rule">The amount obtained in box 5.4.f must also be reported in box 5.2.1.e.</p>
        <p class="description">The concordance table maps box 5.4.f to box 5.2.1.e with the note "Cf. 5.2.1.e", so the schema collapses two boxes of the return into the single CalculationQdmttRate/Art19Paragraph1.3.4.5MinusBEWHT element and no equality between them can be observed. What is checkable is asserted: where section 5.4 is completed, box 5.4.f exists and must therefore be reported, so box 5.2.1.e must be present and carry a number.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:Calculation[q:AdjustedCoveredTaxQdmttDetail]">
            <assert test="exists(q:CalculationQdmttRate/q:Art19Paragraph1.3.4.5MinusBEWHT)
                          and string(number(q:CalculationQdmttRate[1]/q:Art19Paragraph1.3.4.5MinusBEWHT[1])) != 'NaN'">
                <value-of select="f:prefix('Section 5 - Computation', '5.4.f - 5.2.1.e', 'QB066', (
                    concat('SubGroup=', string-join(../q:SubGroupIdentification/q:IdSubgroup, ' ')),
                    concat('Art19Paragraph1.3.4.5MinusBEWHT=', string-join(q:CalculationQdmttRate/q:Art19Paragraph1.3.4.5MinusBEWHT, ' '))
                ))"/> The amount of box 5.4.f must also be reported in box 5.2.1.e whenever section 5.4 is completed.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB067" errorType="Section 5 - Computation" ruleId="QB067">
        <p class="rule">Where the group applies the qualified domestic top-up tax safe harbour in the GloBE information return and the filer therefore leaves section 5.4 empty, boxes 5.2.1.d and 5.2.1.e must be left empty as well, but box 5.2.1.f must always be completed with the correct amount of adjusted covered domestic taxes.</p>
        <p class="description">This administrative simplification does not change the tax computation. The rule does not apply to subgroups under a transitional country-by-country reporting safe harbour or under the de minimis exclusion, where the whole of section 5.2 is already empty by another rule.</p>
        <rule context="q:QdmttBody/q:SubGroup[not(normalize-space(q:SafeHarbours/q:JurisdictionExceptions/q:JurisdictionSafeHarbourElection[1]) = ('GIR1203', 'GIR1204', 'GIR1205')) and not(f:isTrue(q:SafeHarbours/q:JurisdictionExceptions/q:DeMinimisElection))]/q:Calculation">
            <let name="subGroupId" value="string(../q:SubGroupIdentification/q:IdSubgroup)"/>
            <assert test="exists(q:AdjustedCoveredTaxQdmttDetail) or not(q:CalculationQdmttRate/(q:AdjustedCoveredTax | q:Art19Paragraph1.3.4.5MinusBEWHT))">
                <value-of select="f:prefix('Section 5 - Computation', '5.2.1.d - 5.2.1.e', 'QB067', (
                    concat('SubGroup=', $subGroupId)
                ))"/> Boxes 5.2.1.d and 5.2.1.e must be left empty where section 5.4 is not completed.
            </assert>
            <assert test="exists(q:CalculationQdmttRate/q:AdjustedCoveredTaxQdmtt)">
                <value-of select="f:prefix('Section 5 - Computation', '5.2.1.f', 'QB067', (
                    concat('SubGroup=', $subGroupId)
                ))"/> Box 5.2.1.f must always be completed with the amount of adjusted covered domestic taxes.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB068" errorType="Section 5 - Computation" ruleId="QB068">
        <p class="rule">The amounts of sections 4 and 5 are reported in the presentation currency used for the consolidated financial statements of the ultimate parent entity, except box 5.3.1.f which is always reported in euro. The amounts of sections 6 and 7 are always reported in euro.</p>
        <p class="description">Amounts in the declaration are bare decimals with no currency element or attribute, so the currency an amount is expressed in cannot be read from the document and the instruction cannot be verified as such. Two consequences of it do leave a checkable trace. The conversion of box 5.3.1.e into box 5.3.1.f is asserted separately. Asserted here is the second one: because section 6 and section 7 are both denominated in euro, the total Pillar 2 prepayments of box 7.3.2 must reconcile directly with the quarterly prepayments of boxes 6.1.1.c to 6.1.1.f, with no exchange rate in between.</p>
        <rule context="q:QdmttBody/q:ComputationModule/q:FinalQdmttComp[q:TotalPillar2Prepayments]">
            <let name="prepayments" value="ancestor::q:QdmttBody/q:Prepayments/q:Pillar2Prepayments"/>
            <let name="expected" value="f:dsum($prepayments/(q:PrepaymentQ1 | q:PrepaymentQ2 | q:PrepaymentQ3 | q:PrepaymentQ4))"/>
            <assert test="f:amountsWithin1pct(f:n(q:TotalPillar2Prepayments), $expected)">
                <value-of select="f:prefix('Section 5 - Computation', '6.1 - 7.3.2', 'QB068', (
                    concat('TotalPillar2Prepayments=', q:TotalPillar2Prepayments),
                    concat('Expected=', string($expected))
                ))"/> Sections 6 and 7 are both reported in euro, so box 7.3.2 must equal the total of the quarterly prepayments of boxes 6.1.1.c to 6.1.1.f, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB069" errorType="Section 6 - Prepayments" ruleId="QB069">
        <p class="rule">Boxes 6.1.1 and 6.2.2 carry the Crossroads Bank for Enterprises number of the entity that made the prepayment, or that holds the corporate income tax prepayment surplus, i.e. exactly 10 digits.</p>
        <p class="description">Both elements are typed BeTin_Type, restricted with xsd:pattern "\d{10}". The rule is asserted here as well, so that it is checked when this rule set runs on its own and so that a future relaxation of BeTin_Type surfaces as a divergence between the explanatory note and the schema. Note that the concordance table of the explanatory note maps box 6.1.1 to "TINNumberPayingEntity", which is the spelling of schema version 0.8.1. Version 1.0.3 declares the element as TinNumberPayingEntity, and the schema prevails over the table.</p>
        <rule context="q:QdmttBody/q:Prepayments/q:Pillar2Prepayments/q:TinNumberPayingEntity
                     | q:QdmttBody/q:Prepayments/q:CorpTaxPrepayments/q:SurplusTinNumberPayingEntity">
            <assert test="matches(normalize-space(.), '^[0-9]{10}$')">
                <value-of select="f:prefix('Section 6 - Prepayments', '6.1.1 - 6.2.2', 'QB069', (
                    concat('Element=', local-name(.)),
                    concat('Value=', .)
                ))"/> Boxes 6.1.1 and 6.2.2 must carry a Belgian Crossroads Bank for Enterprises number of exactly 10 digits.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB070" errorType="Section 6 - Prepayments" ruleId="QB070">
        <p class="rule">For each entity, boxes 6.1.1.a and 6.1.1.b must carry the IBAN account number and the matching bank identification code of the account from which the prepayment was made.</p>
        <p class="description">PrepaymentBankInformation is typed BankInformation_Type, which declares BankInformationIban and BankInformationBic as mandatory and restricts them with xsd:pattern "[A-Z]{2}\d{2}[A-Z0-9]{11,30}" and "([a-zA-Z0-9]{8}|[a-zA-Z0-9]{11})". Presence and shape are asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future relaxation of BankInformation_Type surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:Prepayments/q:Pillar2Prepayments/q:PrepaymentBankInformation">
            <assert test="matches(normalize-space(q:BankInformationIban), '^[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}$')">
                <value-of select="f:prefix('Section 6 - Prepayments', '6.1.1.a', 'QB070', (
                    concat('TinNumberPayingEntity=', ../q:TinNumberPayingEntity),
                    concat('BankInformationIban=', q:BankInformationIban)
                ))"/> Box 6.1.1.a must carry the IBAN of the account from which the prepayment was made.
            </assert>
            <assert test="matches(normalize-space(q:BankInformationBic), '^([a-zA-Z0-9]{8}|[a-zA-Z0-9]{11})$')">
                <value-of select="f:prefix('Section 6 - Prepayments', '6.1.1.b', 'QB070', (
                    concat('TinNumberPayingEntity=', ../q:TinNumberPayingEntity),
                    concat('BankInformationBic=', q:BankInformationBic)
                ))"/> Box 6.1.1.b must carry a bank identification code of 8 or 11 alphanumeric characters.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB071" errorType="Section 6 - Prepayments" ruleId="QB071">
        <p class="rule">The amount of prepayments made is reported per entity that made them, so each Crossroads Bank for Enterprises number appears at most once in box 6.1.1.</p>
        <p class="description">Reporting the same paying entity twice splits its prepayments across two blocks and prevents the amounts from being attributed correctly.</p>
        <rule context="q:QdmttBody/q:Prepayments">
            <assert test="count(q:Pillar2Prepayments) = count(distinct-values(for $t in q:Pillar2Prepayments/q:TinNumberPayingEntity return normalize-space($t)))">
                <value-of select="f:prefix('Section 6 - Prepayments', '6.1.1', 'QB071', (
                    concat('TinNumberPayingEntity=', string-join(q:Pillar2Prepayments/q:TinNumberPayingEntity, ' '))
                ))"/> Each paying entity must be reported once in box 6.1.1.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB072" errorType="Section 6 - Prepayments" ruleId="QB072">
        <p class="rule">The corporate income tax prepayment surplus is reported per entity, so each Crossroads Bank for Enterprises number appears at most once in box 6.2.2.</p>
        <p class="description">The surplus reported per entity must reconcile with the amount declared under codes 1815 to 1819 of that entity's corporate income tax or non-resident income tax return, which is only possible with one block per entity.</p>
        <rule context="q:QdmttBody/q:Prepayments">
            <assert test="count(q:CorpTaxPrepayments) = count(distinct-values(for $t in q:CorpTaxPrepayments/q:SurplusTinNumberPayingEntity return normalize-space($t)))">
                <value-of select="f:prefix('Section 6 - Prepayments', '6.2.2', 'QB072', (
                    concat('SurplusTinNumberPayingEntity=', string-join(q:CorpTaxPrepayments/q:SurplusTinNumberPayingEntity, ' '))
                ))"/> Each entity with a prepayment surplus must be reported once in box 6.2.2.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB073" errorType="Section 6 - Prepayments" ruleId="QB073">
        <p class="rule">Box 6.2.1 answers whether the increase for no or insufficient prepayments can be avoided, wholly or partly, through corporate income tax or non-resident income tax prepayments made by the group. Section 6.2.2 is completed if and only if that answer is yes.</p>
        <p class="description">Reporting a surplus while answering no contradicts the answer, and answering yes without reporting any surplus leaves the increase unexplained.</p>
        <rule context="q:QdmttBody/q:Prepayments">
            <assert test="not(f:isTrue(q:DecreaseApplicable)) or exists(q:CorpTaxPrepayments)">
                <value-of select="f:prefix('Section 6 - Prepayments', '6.2.1 - 6.2.2', 'QB073', (
                    concat('DecreaseApplicable=', q:DecreaseApplicable)
                ))"/> Section 6.2.2 must be completed when box 6.2.1 answers yes.
            </assert>
            <assert test="f:isTrue(q:DecreaseApplicable) or not(q:CorpTaxPrepayments)">
                <value-of select="f:prefix('Section 6 - Prepayments', '6.2.1 - 6.2.2', 'QB073', (
                    concat('DecreaseApplicable=', q:DecreaseApplicable),
                    concat('CorpTaxPrepayments=', string(count(q:CorpTaxPrepayments)))
                ))"/> Section 6.2.2 must be left empty when box 6.2.1 answers no.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB074" errorType="Section 7 - Computation module" ruleId="QB074">
        <p class="rule">Section 7.1 reports one line per subgroup, each identified in box 7.1.1.a.1 by the identifier of the entity at the top of the ownership structure of that subgroup, as reported in box 3.1.3.</p>
        <p class="description">Every subgroup declared in the body must be carried into the computation module exactly once: a missing line drops that subgroup's domestic top-up tax from the total, and a line whose identifier matches no subgroup adds an amount that no computation supports.</p>
        <rule context="q:QdmttBody/q:ComputationModule/q:QdmttSubGroups">
            <let name="declaredIds" value="for $i in ancestor::q:QdmttBody/q:SubGroup/q:SubGroupIdentification/q:IdSubgroup return normalize-space($i)"/>
            <let name="reportedIds" value="for $i in q:QdmttSubgroup/q:IdSubGroup return normalize-space($i)"/>
            <assert test="every $i in $reportedIds satisfies $i = $declaredIds">
                <value-of select="f:prefix('Section 7 - Computation module', '7.1.1.a.1', 'QB074', (
                    concat('Reported=', string-join($reportedIds, ' ')),
                    concat('Declared=', string-join($declaredIds, ' '))
                ))"/> Box 7.1.1.a.1 must reference a subgroup declared in box 3.1.3.
            </assert>
            <assert test="count($reportedIds) = count($declaredIds) and (every $i in $declaredIds satisfies $i = $reportedIds)">
                <value-of select="f:prefix('Section 7 - Computation module', '7.1.1.a.1', 'QB074', (
                    concat('Reported=', string-join($reportedIds, ' ')),
                    concat('Declared=', string-join($declaredIds, ' '))
                ))"/> Section 7.1 must report every declared subgroup exactly once.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB075" errorType="Section 7 - Computation module" ruleId="QB075">
        <p class="rule">Box 7.1.1.a.2 carries, per subgroup, the amount of domestic top-up tax in euro reported for that subgroup in box 5.3.1.f.</p>
        <p class="description">The two boxes report the same figure through different sections of the declaration, so a discrepancy means either the subgroup computation or the computation module is wrong.</p>
        <rule context="q:QdmttBody/q:ComputationModule/q:QdmttSubGroups/q:QdmttSubgroup">
            <let name="id" value="normalize-space(q:IdSubGroup)"/>
            <let name="declared" value="key('f:subGroupById', $id, ancestor::q:QdmttBody)"/>
            <assert test="empty($declared) or f:amountsWithin1pct(f:n(q:QdmttSubGroup_Euro), f:n($declared[1]/q:Calculation/q:CalculationQdmttAmount/q:QdmttSubGroup_Euro))">
                <value-of select="f:prefix('Section 7 - Computation module', '7.1.1.a.2', 'QB075', (
                    concat('SubGroup=', $id),
                    concat('QdmttSubGroup_Euro=', q:QdmttSubGroup_Euro),
                    concat('Box 5.3.1.f=', $declared[1]/q:Calculation/q:CalculationQdmttAmount/q:QdmttSubGroup_Euro)
                ))"/> Box 7.1.1.a.2 must equal box 5.3.1.f of the same subgroup, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB076" errorType="Section 7 - Computation module" ruleId="QB076">
        <p class="rule">Box 7.1.1 is the sum of the amounts of domestic top-up tax in euro of all subgroups reported in box 7.1.1.a.2.</p>
        <p class="description">This is the total domestic top-up tax in euro before the increase for no or insufficient prepayments.</p>
        <rule context="q:QdmttBody/q:ComputationModule/q:QdmttSubGroups">
            <let name="expected" value="f:dsum(q:QdmttSubgroup/q:QdmttSubGroup_Euro)"/>
            <assert test="f:amountsWithin1pct(f:n(q:TotalQdmttSubGroups), $expected)">
                <value-of select="f:prefix('Section 7 - Computation module', '7.1.1', 'QB076', (
                    concat('TotalQdmttSubGroups=', q:TotalQdmttSubGroups),
                    concat('Expected=', string($expected))
                ))"/> Box 7.1.1 must equal the sum of the subgroup amounts of box 7.1.1.a.2, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB077" errorType="Section 7 - Computation module" ruleId="QB077">
        <p class="rule">Box 7.2.1 (total domestic top-up tax due before the increase for no or insufficient prepayments) repeats box 7.1.1.</p>
        <p class="description">The concordance table maps box 7.2.1 to box 7.1.1 with the note "Cf. 7.1.1", so the schema collapses two boxes of the return into the single QdmttSubGroups/TotalQdmttSubGroups element and no equality between them can be observed. What is checkable is asserted: box 7.2.1 can only repeat box 7.1.1 if exactly one total is reported and carries a number.</p>
        <rule context="q:QdmttBody/q:ComputationModule/q:QdmttSubGroups">
            <assert test="count(q:TotalQdmttSubGroups) = 1 and string(number(q:TotalQdmttSubGroups[1])) != 'NaN'">
                <value-of select="f:prefix('Section 7 - Computation module', '7.2.1 - 7.1.1', 'QB077', (
                    concat('TotalQdmttSubGroups lines=', string(count(q:TotalQdmttSubGroups))),
                    concat('TotalQdmttSubGroups=', string-join(q:TotalQdmttSubGroups, ' '))
                ))"/> Box 7.2.1 must repeat box 7.1.1, which requires exactly one numeric total of the domestic top-up tax of all subgroups.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB078" errorType="Section 7 - Computation module" ruleId="QB078">
        <p class="rule">Boxes 7.2.3 to 7.2.6 report, per quarter, the total of all Pillar 2 prepayments made for the domestic top-up tax, i.e. the sum of the amounts reported in section 6.1 for that quarter.</p>
        <p class="description">Boxes 6.1.1.c to 6.1.1.f carry the first to fourth quarter prepayment of each paying entity. The base amount of the corresponding quarter in section 7.2 is their total across all entities. Each quarter is only checked where it is reported in the computation module.</p>
        <rule context="q:QdmttBody/q:ComputationModule/q:InsufficientPrepaymentIncrease">
            <let name="prepayments" value="ancestor::q:QdmttBody/q:Prepayments/q:Pillar2Prepayments"/>
            <assert test="not(q:Pillar2PrepaymentQ1) or f:amountsWithin1pct(f:n(q:Pillar2PrepaymentQ1/q:BaseAmount), f:dsum($prepayments/q:PrepaymentQ1))">
                <value-of select="f:prefix('Section 7 - Computation module', '7.2.3', 'QB078', (
                    concat('BaseAmount=', q:Pillar2PrepaymentQ1/q:BaseAmount),
                    concat('Expected=', string(f:dsum($prepayments/q:PrepaymentQ1)))
                ))"/> Box 7.2.3 must equal the total of the first quarter prepayments of box 6.1.1.c, within a 1% margin.
            </assert>
            <assert test="not(q:Pillar2PrepaymentQ2) or f:amountsWithin1pct(f:n(q:Pillar2PrepaymentQ2/q:BaseAmount), f:dsum($prepayments/q:PrepaymentQ2))">
                <value-of select="f:prefix('Section 7 - Computation module', '7.2.4', 'QB078', (
                    concat('BaseAmount=', q:Pillar2PrepaymentQ2/q:BaseAmount),
                    concat('Expected=', string(f:dsum($prepayments/q:PrepaymentQ2)))
                ))"/> Box 7.2.4 must equal the total of the second quarter prepayments of box 6.1.1.d, within a 1% margin.
            </assert>
            <assert test="not(q:Pillar2PrepaymentQ3) or f:amountsWithin1pct(f:n(q:Pillar2PrepaymentQ3/q:BaseAmount), f:dsum($prepayments/q:PrepaymentQ3))">
                <value-of select="f:prefix('Section 7 - Computation module', '7.2.5', 'QB078', (
                    concat('BaseAmount=', q:Pillar2PrepaymentQ3/q:BaseAmount),
                    concat('Expected=', string(f:dsum($prepayments/q:PrepaymentQ3)))
                ))"/> Box 7.2.5 must equal the total of the third quarter prepayments of box 6.1.1.e, within a 1% margin.
            </assert>
            <assert test="not(q:Pillar2PrepaymentQ4) or f:amountsWithin1pct(f:n(q:Pillar2PrepaymentQ4/q:BaseAmount), f:dsum($prepayments/q:PrepaymentQ4))">
                <value-of select="f:prefix('Section 7 - Computation module', '7.2.6', 'QB078', (
                    concat('BaseAmount=', q:Pillar2PrepaymentQ4/q:BaseAmount),
                    concat('Expected=', string(f:dsum($prepayments/q:PrepaymentQ4)))
                ))"/> Box 7.2.6 must equal the total of the fourth quarter prepayments of box 6.1.1.f, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB079" errorType="Section 7 - Computation module" ruleId="QB079">
        <p class="rule">Boxes 7.2.7 to 7.2.10 report, per quarter, the total of all corporate income tax and non-resident income tax prepayment surpluses to be taken into account, i.e. the sum of the amounts reported in section 6.2 for that quarter.</p>
        <p class="description">Boxes 6.2.2.a to 6.2.2.d carry the first to fourth quarter surplus of each entity. The base amount of the corresponding quarter in section 7.2 is their total across all entities. Each quarter is only checked where it is reported in the computation module.</p>
        <rule context="q:QdmttBody/q:ComputationModule/q:InsufficientPrepaymentIncrease">
            <let name="surpluses" value="ancestor::q:QdmttBody/q:Prepayments/q:CorpTaxPrepayments"/>
            <assert test="not(q:CorpTaxPrepaymentQ1) or f:amountsWithin1pct(f:n(q:CorpTaxPrepaymentQ1/q:BaseAmount), f:dsum($surpluses/q:ApplicableCorpTaxPrepaymentQ1))">
                <value-of select="f:prefix('Section 7 - Computation module', '7.2.7', 'QB079', (
                    concat('BaseAmount=', q:CorpTaxPrepaymentQ1/q:BaseAmount),
                    concat('Expected=', string(f:dsum($surpluses/q:ApplicableCorpTaxPrepaymentQ1)))
                ))"/> Box 7.2.7 must equal the total of the first quarter surpluses of box 6.2.2.a, within a 1% margin.
            </assert>
            <assert test="not(q:CorpTaxPrepaymentQ2) or f:amountsWithin1pct(f:n(q:CorpTaxPrepaymentQ2/q:BaseAmount), f:dsum($surpluses/q:ApplicableCorpTaxPrepaymentQ2))">
                <value-of select="f:prefix('Section 7 - Computation module', '7.2.8', 'QB079', (
                    concat('BaseAmount=', q:CorpTaxPrepaymentQ2/q:BaseAmount),
                    concat('Expected=', string(f:dsum($surpluses/q:ApplicableCorpTaxPrepaymentQ2)))
                ))"/> Box 7.2.8 must equal the total of the second quarter surpluses of box 6.2.2.b, within a 1% margin.
            </assert>
            <assert test="not(q:CorpTaxPrepaymentQ3) or f:amountsWithin1pct(f:n(q:CorpTaxPrepaymentQ3/q:BaseAmount), f:dsum($surpluses/q:ApplicableCorpTaxPrepaymentQ3))">
                <value-of select="f:prefix('Section 7 - Computation module', '7.2.9', 'QB079', (
                    concat('BaseAmount=', q:CorpTaxPrepaymentQ3/q:BaseAmount),
                    concat('Expected=', string(f:dsum($surpluses/q:ApplicableCorpTaxPrepaymentQ3)))
                ))"/> Box 7.2.9 must equal the total of the third quarter surpluses of box 6.2.2.c, within a 1% margin.
            </assert>
            <assert test="not(q:CorpTaxPrepaymentQ4) or f:amountsWithin1pct(f:n(q:CorpTaxPrepaymentQ4/q:BaseAmount), f:dsum($surpluses/q:ApplicableCorpTaxPrepaymentQ4))">
                <value-of select="f:prefix('Section 7 - Computation module', '7.2.10', 'QB079', (
                    concat('BaseAmount=', q:CorpTaxPrepaymentQ4/q:BaseAmount),
                    concat('Expected=', string(f:dsum($surpluses/q:ApplicableCorpTaxPrepaymentQ4)))
                ))"/> Box 7.2.10 must equal the total of the fourth quarter surpluses of box 6.2.2.d, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB080" errorType="Section 7 - Computation module" ruleId="QB080">
        <p class="rule">Box 7.2.11 is the difference between the increase for no or insufficient prepayments of box 7.2.2 and the total reduction of that increase resulting from boxes 7.2.3 to 7.2.10. This amount cannot be less than 0.</p>
        <p class="description">The reductions are the calculated amounts of the eight quarterly blocks: the four Pillar 2 prepayment quarters and the four corporate income tax surplus quarters. The floor at 0 is explicit in the explanatory note.</p>
        <rule context="q:QdmttBody/q:ComputationModule/q:InsufficientPrepaymentIncrease">
            <let name="reductions" value="f:dsum((q:Pillar2PrepaymentQ1 | q:Pillar2PrepaymentQ2 | q:Pillar2PrepaymentQ3 | q:Pillar2PrepaymentQ4 | q:CorpTaxPrepaymentQ1 | q:CorpTaxPrepaymentQ2 | q:CorpTaxPrepaymentQ3 | q:CorpTaxPrepaymentQ4)/q:CalculatedAmount)"/>
            <let name="expected" value="f:n(q:GrossInsufPrepayIncr) - $reductions"/>
            <assert test="f:n(q:NetInsufPrepayIncr) ge 0e0">
                <value-of select="f:prefix('Section 7 - Computation module', '7.2.11', 'QB080', (
                    concat('NetInsufPrepayIncr=', q:NetInsufPrepayIncr)
                ))"/> Box 7.2.11 cannot be less than 0.
            </assert>
            <assert test="f:amountsWithin1pct(f:n(q:NetInsufPrepayIncr), $expected) or ($expected lt 0e0 and f:n(q:NetInsufPrepayIncr) eq 0e0)">
                <value-of select="f:prefix('Section 7 - Computation module', '7.2.11', 'QB080', (
                    concat('NetInsufPrepayIncr=', q:NetInsufPrepayIncr),
                    concat('GrossInsufPrepayIncr=', q:GrossInsufPrepayIncr),
                    concat('Reductions=', string($reductions)),
                    concat('Expected=', string($expected))
                ))"/> Box 7.2.11 must equal box 7.2.2 minus the reductions of boxes 7.2.3 to 7.2.10, floored at 0, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB081" errorType="Section 7 - Computation module" ruleId="QB081">
        <p class="rule">Box 7.3.1 is the sum of the total domestic top-up tax in euro of box 7.1.1 and the total increase after taking the benefit of the prepayments into account of box 7.2.11.</p>
        <p class="description">This is the total domestic top-up tax due including the increase for no or insufficient prepayments, before deducting the prepayments themselves.</p>
        <rule context="q:QdmttBody/q:ComputationModule/q:FinalQdmttComp">
            <let name="expected" value="f:n(../q:QdmttSubGroups/q:TotalQdmttSubGroups) + f:n(../q:InsufficientPrepaymentIncrease/q:NetInsufPrepayIncr)"/>
            <assert test="f:amountsWithin1pct(f:n(q:TotalQdmttSubGroupsInclNetInsufPrepayIncr), $expected)">
                <value-of select="f:prefix('Section 7 - Computation module', '7.3.1', 'QB081', (
                    concat('TotalQdmttSubGroupsInclNetInsufPrepayIncr=', q:TotalQdmttSubGroupsInclNetInsufPrepayIncr),
                    concat('Expected=', string($expected))
                ))"/> Box 7.3.1 must equal box 7.1.1 plus box 7.2.11, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB082" errorType="Section 7 - Computation module" ruleId="QB082">
        <p class="rule">Box 7.3.2 is the sum of all Pillar 2 prepayments made for the domestic top-up tax, i.e. the total of boxes 7.2.3 to 7.2.6.</p>
        <p class="description">The check only runs where box 7.3.2 is reported, since the element is optional in the schema.</p>
        <rule context="q:QdmttBody/q:ComputationModule/q:FinalQdmttComp[q:TotalPillar2Prepayments]">
            <let name="quarters" value="../q:InsufficientPrepaymentIncrease/(q:Pillar2PrepaymentQ1 | q:Pillar2PrepaymentQ2 | q:Pillar2PrepaymentQ3 | q:Pillar2PrepaymentQ4)"/>
            <let name="expected" value="f:dsum($quarters/q:BaseAmount)"/>
            <assert test="f:amountsWithin1pct(f:n(q:TotalPillar2Prepayments), $expected)">
                <value-of select="f:prefix('Section 7 - Computation module', '7.3.2', 'QB082', (
                    concat('TotalPillar2Prepayments=', q:TotalPillar2Prepayments),
                    concat('Expected=', string($expected))
                ))"/> Box 7.3.2 must equal the total of boxes 7.2.3 to 7.2.6, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB083" errorType="Section 7 - Computation module" ruleId="QB083">
        <p class="rule">Box 7.3.3 is the difference between box 7.3.1 and box 7.3.2. It may be positive (domestic top-up tax still due) or negative (prepayment surplus to be refunded).</p>
        <p class="description">Unlike box 7.2.11, box 7.3.3 is explicitly allowed to be negative, so no floor is applied here.</p>
        <rule context="q:QdmttBody/q:ComputationModule/q:FinalQdmttComp">
            <let name="expected" value="f:n(q:TotalQdmttSubGroupsInclNetInsufPrepayIncr) - f:n(q:TotalPillar2Prepayments)"/>
            <assert test="f:amountsWithin1pct(f:n(q:FinalQdmttPayableReceivable), $expected)">
                <value-of select="f:prefix('Section 7 - Computation module', '7.3.3', 'QB083', (
                    concat('FinalQdmttPayableReceivable=', q:FinalQdmttPayableReceivable),
                    concat('TotalQdmttSubGroupsInclNetInsufPrepayIncr=', q:TotalQdmttSubGroupsInclNetInsufPrepayIncr),
                    concat('TotalPillar2Prepayments=', q:TotalPillar2Prepayments),
                    concat('Expected=', string($expected))
                ))"/> Box 7.3.3 must equal box 7.3.1 minus box 7.3.2, within a 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB084" errorType="Section 8 - Point of contact" ruleId="QB084">
        <p class="rule">The telephone number of box 8.1.14 is made of an international dialling code and a number of at most 14 digits.</p>
        <p class="description">PhoneNumber_Type declares a mandatory CountryCode typed iso:CountryPhoneCode_Type, an enumeration of numeric dialling codes, and a mandatory PhoneNumber restricted with xsd:pattern "\d{1,14}". Both parts are asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future relaxation of PhoneNumber_Type surfaces as a divergence between the explanatory note and the schema. Membership of the dialling code in the ISO list remains a schema-side enumeration. Only its numeric shape is asserted here.</p>
        <rule context="q:QdmttBody/q:PointOfContact/q:ContactPhoneNumber">
            <assert test="matches(normalize-space(q:CountryCode), '^[0-9]{1,4}$')">
                <value-of select="f:prefix('Section 8 - Point of contact', '8.1.14', 'QB084', (
                    concat('CountryCode=', q:CountryCode)
                ))"/> Box 8.1.14 must open with an international dialling code of 1 to 4 digits.
            </assert>
            <assert test="matches(normalize-space(q:PhoneNumber), '^[0-9]{1,14}$')">
                <value-of select="f:prefix('Section 8 - Point of contact', '8.1.14', 'QB084', (
                    concat('PhoneNumber=', q:PhoneNumber)
                ))"/> Box 8.1.14 must carry a telephone number of at most 14 digits.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB085" errorType="Section 8 - Point of contact" ruleId="QB085">
        <p class="rule">The e-mail address of box 8.1.15 must contain an at-sign with non-blank text on either side.</p>
        <p class="description">EmailAddress_Type restricts a 1..200 character string with xsd:pattern "\S+@\S+". The shape is asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future relaxation of EmailAddress_Type surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:PointOfContact/q:ContactEmailAddress">
            <assert test="matches(normalize-space(.), '^\S+@\S+$')">
                <value-of select="f:prefix('Section 8 - Point of contact', '8.1.15', 'QB085', (
                    concat('ContactEmailAddress=', .)
                ))"/> Box 8.1.15 must contain an at-sign with non-blank text on either side.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB086" errorType="Section 8 - Point of contact" ruleId="QB086">
        <p class="rule">The country of an address (boxes 1.2.12 and 8.1.13) is an ISO 3166-1 alpha-2 country code.</p>
        <p class="description">AddressFix_Type types the CountryCode element as iso:CountryCode_Type, an enumeration of the ISO 3166-1 alpha-2 codes. The alpha-2 shape is asserted here as well, so that the rule is checked when this rule set runs on its own and so that a future relaxation of the address type surfaces as a divergence between the explanatory note and the schema. Membership of the code in the ISO list itself remains a schema-side enumeration and is not restated here.</p>
        <rule context="q:QdmttBody/q:Identification/q:EntityBe/q:EntityBeAddress/q:CountryCode
                     | q:QdmttBody/q:PointOfContact/q:ContactAddress/q:CountryCode">
            <assert test="matches(normalize-space(.), '^[A-Z]{2}$')">
                <value-of select="f:prefix('Section 8 - Point of contact', '1.2.12 - 8.1.13', 'QB086', (
                    concat('CountryCode=', .)
                ))"/> Boxes 1.2.12 and 8.1.13 must carry an ISO 3166-1 alpha-2 country code.
            </assert>
        </rule>
    </pattern>

    <!--
        QB087 to QB096 are rules of the AJ 2024 and AJ 2025 explanatory notes, which state them in
        identical terms, of the return form and of the documented MessageRefId semantics.
    -->

    <pattern id="rule-QB087" errorType="Section 1 - Identification" ruleId="QB087">
        <p class="rule">The name of the group in box 1.3.1.1 must always be identical to the name used on registration with the Crossroads Bank for Enterprises under art. 2, § 3 W 19.12.2023 (Belgian Pillar 2 group number notification).</p>
        <p class="description">The register of Pillar 2 group numbers is external to the declaration, so the identity of the two names cannot be verified against the XML. What is checkable is asserted: box 1.3.1.1 must actually carry a name. StringMin1Max256_Type only requires one character, so a value made exclusively of whitespace passes schema validation while naming no group at all.</p>
        <rule context="q:QdmttBody/q:Identification/q:MneGroup/q:MneGroupName">
            <assert test="normalize-space(.) != ''">
                <value-of select="f:prefix('Section 1 - Identification', '1.3.1.1', 'QB087', (
                    concat('MnePillar2IdentificationNumber=', ../q:MnePillar2IdentificationNumber)
                ))"/> Box 1.3.1.1 must carry the name of the group as registered with the Crossroads Bank for Enterprises.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB088" errorType="Section 1 - Identification" ruleId="QB088">
        <p class="rule">The exchange rate of box 1.3.2.2 is the reference rate of the last day of the reporting fiscal year published by the European Central Bank, and must be reported with the same number of decimals as the one fixed by the European Central Bank.</p>
        <p class="description">The number of decimals the European Central Bank publishes for a given currency and date is external to the declaration, so the exact precision cannot be verified against the XML, and neither can the rate itself. What is checkable is asserted: the value must be a decimal carrying at most six decimals, which is the ceiling the schema type DecimalMaxSixPlaces sets on the published precision.</p>
        <rule context="q:QdmttBody/q:Identification/q:CFS/q:CfsCurrencyNotEuro/q:CfsExchangeRate">
            <assert test="matches(normalize-space(.), '^[+-]?([0-9]+(\.[0-9]{1,6})?|\.[0-9]{1,6})$')">
                <value-of select="f:prefix('Section 1 - Identification', '1.3.2.2', 'QB088', (
                    concat('CfsCurrency=', ../q:CfsCurrency),
                    concat('CfsExchangeRate=', .)
                ))"/> Box 1.3.2.2 must carry a decimal exchange rate of at most six decimals.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB089" errorType="Section 2 - Group structure" ruleId="QB089">
        <p class="rule">Section 2.1.1 identifies the ultimate parent entity of the group. It must always be declared, even where it is established outside Belgium, and a group has exactly one of them.</p>
        <p class="description">The return carries a single set of boxes 2.1.1.1 to 2.1.1.7 and the explanatory note speaks throughout of "the" ultimate parent entity, in the singular. The schema declares Upe with maxOccurs="unbounded", which lets a declaration report several ultimate parent entities. Every rule that reads the ultimate parent entity, such as the art. 18, § 6 election of box 4.3.6.j, then becomes ambiguous. The note's reading is asserted: exactly one Upe block.</p>
        <rule context="q:QdmttBody/q:GroupStructure">
            <assert test="count(q:Upe) = 1">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.1', 'QB089', (
                    concat('Upe blocks=', string(count(q:Upe))),
                    concat('Upe Tin=', string-join(q:Upe/q:Tin, ' '))
                ))"/> Section 2.1.1 must declare exactly one ultimate parent entity.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB090" errorType="Section 2 - Group structure" ruleId="QB090">
        <p class="rule">Box 2.1.1.7 is completed where the ultimate parent entity is established in a jurisdiction in which it is not subject to a qualified income inclusion rule but is deemed subject to one in another jurisdiction. That other jurisdiction is the one reported.</p>
        <p class="description">The box carries "that other jurisdiction", so it is by definition a jurisdiction other than the one in which the ultimate parent entity is established and which is reported in box 2.1.1.1. The schema types both boxes as free ISO country codes and does not relate them.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:Upe[q:Art4Paragraph6Jurisdiction]">
            <assert test="normalize-space(q:Art4Paragraph6Jurisdiction) != normalize-space(q:Jurisdiction)">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.1.7', 'QB090', (
                    concat('Upe Tin=', q:Tin),
                    concat('Jurisdiction=', q:Jurisdiction),
                    concat('Art4Paragraph6Jurisdiction=', q:Art4Paragraph6Jurisdiction)
                ))"/> Box 2.1.1.7 must name a jurisdiction other than the jurisdiction of establishment reported in box 2.1.1.1.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB091" errorType="Section 2 - Group structure" ruleId="QB091">
        <p class="rule">Boxes 2.1.2.3 and 2.1.3.3 carry the Crossroads Bank for Enterprises number of the Belgian group entity, joint venture, joint venture affiliate or excluded entity, and for a Belgian permanent establishment of a foreign main entity the Crossroads Bank for Enterprises number of that permanent establishment.</p>
        <p class="description">Both elements are typed BeTin_Type, restricted with xsd:pattern "\d{10}". The rule is asserted here as well, so that it is checked when this rule set runs on its own and so that a future relaxation of BeTin_Type surfaces as a divergence between the explanatory note and the schema.</p>
        <rule context="q:QdmttBody/q:GroupStructure/q:EntitiesBe/q:Tin
                     | q:QdmttBody/q:GroupStructure/q:ExcludedEntitiesBe/q:Tin">
            <assert test="matches(normalize-space(.), '^[0-9]{10}$')">
                <value-of select="f:prefix('Section 2 - Group structure', '2.1.2.3 - 2.1.3.3', 'QB091', (
                    concat('Name=', ../q:Name),
                    concat('Tin=', .)
                ))"/> Boxes 2.1.2.3 and 2.1.3.3 must carry a Belgian Crossroads Bank for Enterprises number of exactly 10 digits.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB092" errorType="Section 3 - Safe harbours" ruleId="QB092">
        <p class="rule">Where the subgroup type of box 3.1.2 requires the subgroup to be specified — GIR1602 (minority-owned subgroup), GIR1605 (joint venture group) and GIR1608 (transitional country-by-country reporting safe harbour, joint venture group) — that specification is made through the subgroup identification number of box 3.1.3.</p>
        <p class="description">The explanatory note states that the specification "must be made on the basis of the identification number of the subgroup (see box 3.1.3)". The schema always requires an IdSubgroup element but types it as a free-form tax identification number of at least one character, so a value made exclusively of whitespace specifies nothing while passing schema validation.</p>
        <rule context="q:QdmttBody/q:SubGroup/q:SubGroupIdentification[q:TypeSubgroup = ('GIR1602', 'GIR1605', 'GIR1608')]">
            <assert test="normalize-space(q:IdSubgroup) != ''">
                <value-of select="f:prefix('Section 3 - Safe harbours', '3.1.2 - 3.1.3', 'QB092', (
                    concat('TypeSubgroup=', string-join(q:TypeSubgroup, ' ')),
                    concat('IdSubgroup=', q:IdSubgroup)
                ))"/> A subgroup typed GIR1602, GIR1605 or GIR1608 must be specified through the subgroup identification number of box 3.1.3.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB093" errorType="Section 4 - Elections" ruleId="QB093">
        <p class="rule">Where the filer limits the scope of the election on the realisation principle (box 4.2.a.2.g, art. 13, § 2 W 19.12.2023) to the tangible assets of the group entities or to the investment entities, as allowed by art. 13, § 2, fourth paragraph W 19.12.2023, that limitation must be documented by the filer no later than the moment the declaration is filed, and the documentation must be produced to the tax administration on request.</p>
        <p class="description">Documentation only. The limitation of scope has no box in the return and no element or attribute anywhere in the QDMTT schema, and the explanatory note is explicit that the supporting documentation is subject to no formal requirement and does not have to be attached to the declaration. Nothing in the document records either the limitation or its documentation, so no partial or proxy assertion is available.</p>
    </pattern>

    <pattern id="rule-QB094" errorType="Signature" ruleId="QB094">
        <p class="rule">The declaration must be signed by a person legally entitled to bind the filer identified in section 1.2, or by a representative appointed by that entity to file the domestic top-up tax declaration.</p>
        <p class="description">Documentation only. The QDMTT schema carries no signature, signatory or mandate element of any kind: Declaration_Pillar2 is made of MessageSpec and QdmttBody alone, and QdmttBody ends with the point of contact of section 8, who is a contact person and not a signatory. Nothing in the document identifies who signed it, so no partial or proxy assertion is available.</p>
    </pattern>

    <pattern id="rule-QB095" errorType="Message header" ruleId="QB095">
        <p class="rule">The four digits between the two hyphens of the MessageRefId are the reporting tax year of the declaration.</p>
        <p class="description">The QDMTT schema documents the MessageRefId as [TIN of the MNE group (10 digits)]-[ReportingTaxyear (4 digits)]-[date YYYYMMDDHHMM] but only enforces the shape, and neither the return nor the explanatory note says whether "reporting tax year" means the assessment year (2024 or 2025, derived from box 1.3.1.4) or the reporting fiscal year, which closes on 31 December of the year before the assessment year or during the assessment year itself. The ambiguity is unresolved, and identical for both assessment years. The reading implemented here is the reporting fiscal year, because that is the literal wording of the schema annotation and because it can be checked inside the message header against MessageSpec/ReportingPeriod, which carries the closing date of the reporting fiscal year. Under the other reading the segment would always be the assessment year, and this assertion would fire on every declaration whose fiscal year closed on 31 December of the preceding year.</p>
        <rule context="q:MessageSpec/q:MessageRefId">
            <let name="reportingYear" value="substring(normalize-space(../q:ReportingPeriod), 1, 4)"/>
            <assert test="$reportingYear = '' or substring(normalize-space(.), 12, 4) = $reportingYear">
                <value-of select="f:prefix('Message header', 'MessageRefId', 'QB095', (
                    concat('MessageRefId=', .),
                    concat('TaxYearSegment=', substring(normalize-space(.), 12, 4)),
                    concat('ReportingPeriod=', ../q:ReportingPeriod)
                ))"/> The 4-digit tax year segment of the MessageRefId must be the year of the reporting period of the message header.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-QB096" errorType="Message header" ruleId="QB096">
        <p class="rule">The twelve digits after the second hyphen of the MessageRefId are a date and time in the form YYYYMMDDHHMM.</p>
        <p class="description">The QDMTT schema documents the last segment of the MessageRefId as a date YYYYMMDDHHMM but enforces twelve digits only, so a value such as 999999999999 passes schema validation while designating no moment in time. The segment is checked here by recomposing it into a dateTime.</p>
        <rule context="q:MessageSpec/q:MessageRefId">
            <let name="stamp" value="substring(normalize-space(.), 17, 12)"/>
            <assert test="not(matches(normalize-space(.), '^[0-9]{10}-[0-9]{4}-[0-9]{12}$'))
                          or concat(substring($stamp, 1, 4), '-', substring($stamp, 5, 2), '-', substring($stamp, 7, 2),
                                    'T', substring($stamp, 9, 2), ':', substring($stamp, 11, 2), ':00') castable as xs:dateTime">
                <value-of select="f:prefix('Message header', 'MessageRefId', 'QB096', (
                    concat('MessageRefId=', .),
                    concat('TimestampSegment=', $stamp)
                ))"/> The 12-digit segment of the MessageRefId must be a valid date and time in the form YYYYMMDDHHMM.
            </assert>
        </rule>
    </pattern>
</schema>
