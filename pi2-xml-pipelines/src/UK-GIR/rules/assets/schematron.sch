<?xml version="1.0" encoding="UTF-8"?>
<schema xmlns="http://purl.oclc.org/dsdl/schematron"
        xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
        queryBinding="xslt3">
    <title>HMRC (UK) GIR Pillar 2 Business Rules beyond the OECD GIR rules (Pillar 2 Business Rules, 04.08.2026)</title>
    <ns prefix="g" uri="urn:oecd:ties:globe:v2"/>
    <ns prefix="stf" uri="urn:oecd:ties:globestf:v5"/>
    <ns prefix="iso" uri="urn:oecd:ties:isoglobetypes:v1"/>
    <ns prefix="xs"  uri="http://www.w3.org/2001/XMLSchema"/>
    <ns prefix="f"   uri="urn:local:functions"/>

    <!-- Only what HMRC requires on top of the OECD GIR rules, which run unchanged before these. A
         rule HMRC also numbers like an OECD rule (50009, 60019, 70036, 70048) carries the HMRC
         addition alone, so a fault the OECD rule already reports is not reported twice. -->

    <!-- Read once: inside a per-node predicate, a "//" path is re-evaluated over the whole file for every node. -->
    <let name="messageRefId"     value="//g:MessageSpec/g:MessageRefId"/>
    <let name="messageTypeIndic" value="//g:MessageSpec/g:MessageTypeIndic"/>
    <let name="reportingPeriod"  value="//g:MessageSpec/g:ReportingPeriod"/>

    <!-- Index for the cross-references: a per-node search over every Summary makes a rule quadratic. -->
    <xsl:key name="f:summaryByJurisdiction" match="g:GLOBEBody/g:Summary" use="g:Jurisdiction/g:JurisdictionName"/>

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

    <xsl:function name="f:sectionIds" as="xs:string*">
        <xsl:param name="node" as="node()"/>
        <xsl:variable name="section" select="$node/ancestor-or-self::*[parent::g:GLOBEBody]"/>
        <xsl:sequence select="concat(local-name($section), ' DocRefId=', $section/g:DocSpec/stf:DocRefId)"/>
    </xsl:function>

    <pattern id="rule-hmrc-50009" errorType="UK specific errors" ruleId="50009">
        <p class="rule">The DocTypeIndic must not contain test data indicators (OECD10, OECD11, OECD12, OECD13).</p>
        <p class="description">HMRC is the Competent Authority for UK. DocTypeIndic values in the range OECD10-OECD13 indicate test data which cannot be accepted. If this file was intended to be submitted as a valid file, the DocTypeIndic values must be in the range OECD0-OECD3.</p>
        <rule context="g:GLOBEBody/*/g:DocSpec/stf:DocTypeIndic">
            <assert test="not(normalize-space(.) = ('OECD10', 'OECD11', 'OECD12', 'OECD13'))">
                <value-of select="f:prefix('UK specific errors', 'DocSpec', '50009', (f:sectionIds(.), concat('DocTypeIndic=', .)))"/> DocTypeIndic must not be a test data indicator (OECD10-OECD13). Use OECD0-OECD3.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-hmrc-60019" errorType="UK specific errors" ruleId="60019">
        <p class="rule">Where the Role of the Filing CE is GIR403, GIR404, GIR405, then the GIR is only a local lodgement and must not be exchanged.</p>
        <p class="description">If the Role of the FilingCE in FilingInfo is GIR403 (Designated Local Entity), GIR404 (Constituent Entity) or GIR405 (Other), the file is a local filing and no content is to be exchanged: every RecJurCode must only contain GB. If any content is to be exchanged, the Role should be GIR401 or GIR402 (HMRC advice 03/07/2026).</p>
        <rule context="g:GLOBEBody[g:FilingInfo/g:FilingCE/g:Role = ('GIR403', 'GIR404', 'GIR405')]
                       /*[self::g:GeneralSection or self::g:Summary or self::g:JurisdictionSection or self::g:UTPRAttribution]
                       /g:RecJurCode">
            <assert test="normalize-space(.) = 'GB'">
                <value-of select="f:prefix('UK specific errors', 'RecJurCode', '60019', (f:sectionIds(.), concat('RecJurCode=', .)))"/> When FilingCE Role is GIR403, GIR404 or GIR405 (local filing), RecJurCode must be GB. Found: <value-of select="."/>.
            </assert>
        </rule>
    </pattern>

    <!-- Evaluated only for a jurisdiction where no Summary carries several Subgroup elements: that
         layout is already reported by the OECD 70036 rule. Stateless Summaries (no JurisdictionName)
         are not located in a jurisdiction and are left out. -->
    <pattern id="rule-hmrc-70036" errorType="UK specific errors" ruleId="70036">
        <p class="rule">If there is more than one Subgroup per Jurisdiction the whole Summary must be repeated. For a jurisdiction, the number of Summary sections provided must match the number of subgroup elements reported, and each Summary section can only include one Subgroup element.</p>
        <p class="description">Every calculation blending group is a subgroup, so there is always at least one subgroup to report in the Summary of a jurisdiction where a constituent entity is located (HMRC advice 09/06/2026). Each Summary of a jurisdiction must report exactly one Subgroup, and no two Summaries of a jurisdiction may report the same Subgroup.</p>
        <rule context="g:Summary/g:Jurisdiction[g:JurisdictionName]">
            <let name="jurisdiction" value="string(g:JurisdictionName)"/>
            <let name="jurisdictionSummaries" value="key('f:summaryByJurisdiction', $jurisdiction, ancestor::g:GLOBEBody)"/>
            <let name="hasOneSubgroupAtMostPerSummary" value="every $s in $jurisdictionSummaries satisfies count($s/g:Jurisdiction/g:Subgroup) le 1"/>
            <let name="subgroupTins" value="g:Subgroup/g:TIN"/>
            <assert test="not($hasOneSubgroupAtMostPerSummary) or g:Subgroup">
                <value-of select="f:prefix('UK specific errors', 'Summary', '70036', (f:sectionIds(.), concat('Jurisdiction=', $jurisdiction)))"/> Every Summary of a jurisdiction where a constituent entity is located must report its Subgroup: each calculation blending group is a subgroup.
            </assert>
            <assert test="not($hasOneSubgroupAtMostPerSummary) or not(g:Subgroup)
                          or count($jurisdictionSummaries[g:Jurisdiction/g:Subgroup/g:TIN = $subgroupTins]) = 1">
                <value-of select="f:prefix('UK specific errors', 'Summary', '70036', (f:sectionIds(.), concat('Jurisdiction=', $jurisdiction), concat('Subgroup TIN=', string-join($subgroupTins, ' '))))"/> Subgroup <value-of select="string-join($subgroupTins, ' ')"/> is reported by more than one Summary of <value-of select="$jurisdiction"/>: the number of Summary sections of a jurisdiction must match the number of subgroups reported.
            </assert>
        </rule>
    </pattern>

    <!-- The OECD 70048 rule checks SafeHarbour GIR1204 => IncomeTax, and HMRC also checks the reverse. -->
    <pattern id="rule-hmrc-70048" errorType="UK specific errors" ruleId="70048">
        <p class="rule">When the SafeHarbour element has the input of GIR1204 for a jurisdiction (or for a subgroup), then the IncomeTax element must be completed for that jurisdiction (or for that subgroup).</p>
        <p class="description">The rule triggers if there is a TransitionalCbCRSafeHarbour/IncomeTax element present without a matching Summary containing SafeHarbour GIR1204. As this element is optional, do not include IncomeTax if a SafeHarbour other than GIR1204 (Transitional CbCR Safe Harbour - ETR test) is being claimed (HMRC advice 24/06/2026).</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRException/g:TransitionalCbCRSafeHarbour[g:IncomeTax]">
            <let name="jur" value="ancestor::g:JurisdictionSection/g:Jurisdiction"/>
            <let name="etrTin" value="ancestor::g:ETR/g:SubGroup/g:TIN"/>
            <let name="matchingSummary" value="
                key('f:summaryByJurisdiction', $jur ! string(.), ancestor::g:GLOBEBody)[
                    g:Jurisdiction/g:Subgroup/g:TIN = $etrTin
                    or (empty(g:Jurisdiction/g:Subgroup) and empty($etrTin))
                ]"/>
            <assert test="$matchingSummary/g:SafeHarbour = 'GIR1204'">
                <value-of select="f:prefix('UK specific errors', 'JurisdictionSection - ETRException', '70048', (f:sectionIds(.), string($jur), concat('Subgroup TIN=', $etrTin)))"/> TransitionalCbCRSafeHarbour/IncomeTax is only allowed when the matching Summary claims SafeHarbour GIR1204 (Transitional CbCR Safe Harbour - ETR test).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-custom-error-code-1" errorType="UK specific errors" ruleId="Custom Error Code 1" nonImplementable="true">
        <!-- A correction is checked against the previously accepted GIR it amends. Inside a single
             file the OECD 70008 rule already applies. -->
        <p class="rule">The rule applies to ensure that it is not possible to make a correction to a valid GIR that would cause the GIR to no longer pass the full set of rules on exchange.</p>
        <p class="description">A mismatch would be created in the changed GIR that would cause rule 70008 to fail.</p>
    </pattern>

    <pattern id="rule-custom-error-code-2" errorType="UK specific errors" ruleId="Custom Error Code 2" nonImplementable="true">
        <!-- A correction is checked against the previously accepted GIR it amends. Inside a single
             file the OECD 70040 rule already applies. -->
        <p class="rule">The rule applies to ensure that it is not possible to make a correction to a valid GIR that would cause the GIR to no longer pass the full set of rules on exchange.</p>
        <p class="description">A mismatch would be created in the changed GIR that would cause rule 70040 to fail.</p>
    </pattern>

    <pattern id="rule-custom-error-code-3" errorType="UK specific errors" ruleId="Custom Error Code 3" nonImplementable="true">
        <!-- A correction is checked against the previously accepted GIR it amends. Inside a single
             file the OECD 70099 rule already applies. -->
        <p class="rule">The rule applies to ensure that it is not possible to make a correction to a valid GIR that would cause the GIR to no longer pass the full set of rules on exchange.</p>
        <p class="description">A mismatch would be created in the changed GIR that would cause rule 70099 to fail.</p>
    </pattern>

    <pattern id="rule-custom-error-code-4" errorType="UK specific errors" ruleId="Custom Error Code 4" nonImplementable="true">
        <!-- A correction is checked against the previously accepted GIR it amends. Inside a single
             file the OECD 70100 rule already applies. -->
        <p class="rule">The rule applies to ensure that it is not possible to make a correction to a valid GIR that would cause the GIR to no longer pass the full set of rules on exchange.</p>
        <p class="description">A mismatch would be created in the changed GIR that would cause rule 70100 to fail.</p>
    </pattern>

    <pattern id="rule-custom-error-code-7" errorType="UK specific errors" ruleId="Custom Error Code 7" nonImplementable="true">
        <!-- A correction is checked against the previously accepted GIR it amends. Inside a single
             file the OECD 70048 rule (and its HMRC complement above) already applies. -->
        <p class="rule">The rule applies to ensure that it is not possible to make a correction to a valid GIR that would cause the GIR to no longer pass the full set of rules on exchange.</p>
        <p class="description">A mismatch would be created in the changed GIR that would cause rule 70048 to fail.</p>
    </pattern>

    <!-- Only the identifier part is checked here. Whether a value escapes the prohibited characters
         with entity references is a property of the raw text that parsing erases, and the double
         dash, ampersand-hash and slash-asterisk sequences are already reported by the pre-parse
         sanity scan of every data value. -->
    <pattern id="rule-gir-hmrc-1" errorType="UK specific errors" ruleId="GIR HMRC 1">
        <p class="rule">The MessageRefId and DocRefId must not include Prohibited Characters or Entity References. The remainder of the submission must not include Prohibited Characters, these have to be escaped using Entity References in all values in the GIR element. The submission must not include any of the Character Combinations in the SQL threat injection list.</p>
        <p class="description">Prohibited Characters (apostrophe, quotation mark, ampersand, less than, greater than) must not be included in any MessageRefId or DocRefId.</p>
        <rule context="g:MessageSpec/g:MessageRefId | g:GLOBEBody/*/g:DocSpec/stf:DocRefId">
            <assert test="not(matches(., '[''&quot;&amp;&lt;&gt;]'))">
                <value-of select="f:prefix('UK specific errors', local-name(.), 'GIR HMRC 1', (concat(local-name(.), '=', .)))"/> <value-of select="local-name(.)"/> must not contain a prohibited character (apostrophe, quotation mark, ampersand, less-than or greater-than sign).
            </assert>
        </rule>
    </pattern>

    <!-- Whitespace collapse only changes what the schema sees for a value made of whitespace alone:
         it becomes empty. Every other collapsed value is checked by the schema step as written. -->
    <pattern id="rule-gir-hmrc-2" errorType="UK specific errors" ruleId="GIR HMRC 2">
        <p class="rule">Following whitespace collapse, the referenced file failed validation against the GIR XML Schema.</p>
        <p class="description">Remove empty elements, re-validate the file against the GIR XML Schema, resolve any validation errors. An element whose value is only whitespace is empty once whitespace is collapsed.</p>
        <rule context="g:GLOBE_OECD//*[not(*) and string-length(.) != 0]">
            <assert test="normalize-space(.) != ''">
                <value-of select="f:prefix('UK specific errors', 'Whitespace', 'GIR HMRC 2', (concat('Element=', local-name(.))))"/> Element <value-of select="local-name(.)"/> contains only whitespace, so it is empty after whitespace collapse.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-gir-hmrc-5" errorType="UK specific errors" ruleId="GIR HMRC 5">
        <p class="rule">The structure of the MessageRefId is not in the correct format, as set out in the HMRC Pillar 2 Business Rules.</p>
        <p class="description">The MessageRefId format is 26 to 100 characters in a sequence of: 2 alpha characters (must be "GB"), 4 numeric characters (must match ReportingPeriod in MessageSpec), 2 alpha characters (must be "GB"), 1 hyphen, 15 alpha-numeric characters (must match SendingEntityIN in MessageSpec), 1 hyphen, 1 to 75 characters (submitter unique element). For example: GB2025GB-XXPLR0123456789-A123BCDEF45678</p>
        <rule context="g:MessageSpec/g:MessageRefId">
            <let name="isWellFormed" value="matches(., '^GB[0-9]{4}GB-[A-Za-z0-9]{15}-.{1,75}$')"/>
            <assert test="$isWellFormed">
                <value-of select="f:prefix('UK specific errors', 'MessageRefId', 'GIR HMRC 5', (concat('MessageRefId=', .)))"/> MessageRefId must be 'GB' + 4-digit year + 'GB' + '-' + 15 alphanumeric characters (SendingEntityIN) + '-' + 1 to 75 characters, e.g. GB2025GB-XXPLR0123456789-A123BCDEF45678.
            </assert>
            <assert test="not($isWellFormed) or substring(., 3, 4) = substring($reportingPeriod, 1, 4)">
                <value-of select="f:prefix('UK specific errors', 'MessageRefId', 'GIR HMRC 5', (concat('MessageRefId=', .), concat('ReportingPeriod=', $reportingPeriod)))"/> The year in MessageRefId (<value-of select="substring(., 3, 4)"/>) must match the ReportingPeriod year (<value-of select="substring($reportingPeriod, 1, 4)"/>).
            </assert>
            <assert test="not($isWellFormed) or substring(., 10, 15) = ../g:SendingEntityIN">
                <value-of select="f:prefix('UK specific errors', 'MessageRefId', 'GIR HMRC 5', (concat('MessageRefId=', .), concat('SendingEntityIN=', ../g:SendingEntityIN)))"/> The 15 characters after 'GB' + year + 'GB-' in MessageRefId (<value-of select="substring(., 10, 15)"/>) must match SendingEntityIN (<value-of select="../g:SendingEntityIN"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-gir-hmrc-6" errorType="UK specific errors" ruleId="GIR HMRC 6" nonImplementable="true">
        <!-- The file name is not part of the XML document. -->
        <p class="rule">Filename (excluding file extension) must match MessageRefId.</p>
        <p class="description">Ensure the correct file name and MessageRefId are used. The MessageRefId must not contain the '.xml' extension of the filename.</p>
    </pattern>

    <pattern id="rule-gir-hmrc-7" errorType="UK specific errors" ruleId="GIR HMRC 7">
        <p class="rule">The ReportingPeriod element cannot contain a date earlier than 2024.</p>
        <p class="description">Ensure the reporting period is later than 2023.</p>
        <rule context="g:MessageSpec/g:ReportingPeriod">
            <assert test="not(. castable as xs:date) or xs:date(.) ge xs:date('2024-01-01')">
                <value-of select="f:prefix('UK specific errors', 'ReportingPeriod', 'GIR HMRC 7', (concat('ReportingPeriod=', .)))"/> ReportingPeriod must not be earlier than 2024.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-gir-hmrc-8" errorType="UK specific errors" ruleId="GIR HMRC 8">
        <p class="rule">The GLOBEBody element can only be present once per XML submission.</p>
        <p class="description">Ensure the submission only contains one GLOBEBody element.</p>
        <rule context="g:GLOBE_OECD">
            <assert test="count(g:GLOBEBody) le 1">
                <value-of select="f:prefix('UK specific errors', 'GLOBEBody', 'GIR HMRC 8', (concat('MessageRefId=', $messageRefId)))"/> The submission must contain a single GLOBEBody element (found <value-of select="count(g:GLOBEBody)"/>).
            </assert>
        </rule>
    </pattern>

    <!-- The OECD0 case is left out because it needs the earlier filing. -->
    <pattern id="rule-gir-hmrc-9" errorType="UK specific errors" ruleId="GIR HMRC 9">
        <p class="rule">The structure of the DocRefId is not in the correct format, as set out in the HMRC Pillar 2 Business Rules.</p>
        <p class="description">Unless it is an OECD0, the DocRefId structure is 28 to 164 characters in a sequence of: 26 to 100 characters (MessageRefId of this submission), 1 hyphen, 1 to 63 characters (submitter unique element). For example: GB2025GB-XXPLR0123456789-A123BCDEF45678-ABCDEFG123456789. For an OECD0 the DocRefId must match the previous submission.</p>
        <rule context="g:GLOBEBody/*/g:DocSpec[normalize-space(stf:DocTypeIndic) != 'OECD0']/stf:DocRefId">
            <let name="uniqueElement" value="substring(., string-length($messageRefId) + 2)"/>
            <assert test="starts-with(., concat($messageRefId, '-')) and string-length($uniqueElement) = (1 to 63)">
                <value-of select="f:prefix('UK specific errors', 'DocRefId', 'GIR HMRC 9', (f:sectionIds(.)))"/> DocRefId must be the MessageRefId of this submission (<value-of select="$messageRefId"/>) + '-' + 1 to 63 characters.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-gir-hmrc-10" errorType="UK specific errors" ruleId="GIR HMRC 10">
        <p class="rule">Reporting Period End Date must be the same as the Reporting Period in the Message Header.</p>
        <p class="description">Ensure the FilingInfo.Period.End matches the MessageSpec.ReportingPeriod.</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:Period/g:End">
            <assert test="not(. castable as xs:date and $reportingPeriod castable as xs:date) or xs:date(.) = xs:date($reportingPeriod)">
                <value-of select="f:prefix('UK specific errors', 'FilingInfo', 'GIR HMRC 10', (f:sectionIds(.)))"/> FilingInfo Period End (<value-of select="."/>) must equal the MessageSpec ReportingPeriod (<value-of select="$reportingPeriod"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-gir-hmrc-11" errorType="UK specific errors" ruleId="GIR HMRC 11">
        <p class="rule">If MessageTypeIndic is GIR101, the FilingInfo DocTypeIndic must be OECD0 or OECD1 and the remaining DocTypeIndic(s) must be OECD1.</p>
        <p class="description">Ensure the appropriate DocTypeIndic(s) are present for the MessageTypeIndic.</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:DocSpec/stf:DocTypeIndic">
            <assert test="$messageTypeIndic != 'GIR101' or normalize-space(.) = ('OECD0', 'OECD1')">
                <value-of select="f:prefix('UK specific errors', 'DocTypeIndic', 'GIR HMRC 11', (f:sectionIds(.), concat('DocTypeIndic=', .)))"/> In a GIR101 message the FilingInfo DocTypeIndic must be OECD0 or OECD1.
            </assert>
        </rule>
        <rule context="g:GLOBEBody/*/g:DocSpec/stf:DocTypeIndic">
            <assert test="$messageTypeIndic != 'GIR101' or normalize-space(.) = 'OECD1'">
                <value-of select="f:prefix('UK specific errors', 'DocTypeIndic', 'GIR HMRC 11', (f:sectionIds(.), concat('DocTypeIndic=', .)))"/> In a GIR101 message every DocTypeIndic outside FilingInfo must be OECD1.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-gir-hmrc-12" errorType="UK specific errors" ruleId="GIR HMRC 12">
        <p class="rule">If MessageTypeIndic is GIR102, it must not contain the DocTypeIndic of OECD1.</p>
        <p class="description">Ensure the appropriate DocTypeIndic(s) are present for the MessageTypeIndic.</p>
        <rule context="g:GLOBEBody/*/g:DocSpec/stf:DocTypeIndic">
            <assert test="$messageTypeIndic != 'GIR102' or normalize-space(.) != 'OECD1'">
                <value-of select="f:prefix('UK specific errors', 'DocTypeIndic', 'GIR HMRC 12', (f:sectionIds(.), concat('DocTypeIndic=', .)))"/> A GIR102 message must not contain DocTypeIndic OECD1.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-gir-hmrc-13" errorType="UK specific errors" ruleId="GIR HMRC 13" nonImplementable="true">
        <!-- The parent record a FilingInfo CorrDocRefId points to belongs to a previous submission. -->
        <p class="rule">The CorrDocRefId specified does not relate to the Parent record (FilingInfo DocRefId).</p>
        <p class="description">Ensure the CorrDocRefId specified relates to the Parent record (FilingInfo DocRefId).</p>
    </pattern>

    <pattern id="rule-gir-hmrc-14" errorType="UK specific errors" ruleId="GIR HMRC 14" nonImplementable="true">
        <!-- Requires the ReportingPeriod of previous submissions. -->
        <p class="rule">The ReportingPeriod of the MessageSpec cannot be changed.</p>
        <p class="description">If you wish to change the Reporting Period, then ensure you have no current submissions for this period by submitting an appropriate (OECD3) deletion.</p>
    </pattern>

    <pattern id="rule-gir-hmrc-15" errorType="UK specific errors" ruleId="GIR HMRC 15">
        <p class="rule">The MessageTypeIndic GIR103 is not allowed.</p>
        <p class="description">Nil Reporting is not required for UK Pillar 2 submissions.</p>
        <rule context="g:MessageSpec/g:MessageTypeIndic">
            <assert test="normalize-space(.) != 'GIR103'">
                <value-of select="f:prefix('UK specific errors', 'MessageTypeIndic', 'GIR HMRC 15', (concat('MessageTypeIndic=', .)))"/> MessageTypeIndic GIR103 (nil report) is not allowed for UK Pillar 2 submissions.
            </assert>
        </rule>
    </pattern>

    <!-- Only presence is checked: whether the PLR Ref is active and associated with the user is held by HMRC. -->
    <pattern id="rule-gir-hmrc-16" errorType="UK specific errors" ruleId="GIR HMRC 16">
        <p class="rule">The MessageSpec/SendingEntityIN must be present and must match an active PLR Ref associated with the user.</p>
        <p class="description">Ensure an appropriate live PLR Ref that was provided by HMRC is used.</p>
        <rule context="g:MessageSpec">
            <assert test="normalize-space(g:SendingEntityIN) != ''">
                <value-of select="f:prefix('UK specific errors', 'SendingEntityIN', 'GIR HMRC 16', (concat('MessageRefId=', g:MessageRefId)))"/> MessageSpec/SendingEntityIN must be present and carry the PLR Ref provided by HMRC.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-gir-hmrc-17" errorType="UK specific errors" ruleId="GIR HMRC 17" nonImplementable="true">
        <!-- Compares an OECD0 resend with the previous submission. -->
        <p class="rule">The FilingInfo/FilingCE/TIN in the OECD0 is not the same as the one previously supplied.</p>
        <p class="description">To change any detail in the ReportingEntity use an OECD2 or OECD3.</p>
    </pattern>

    <pattern id="rule-gir-hmrc-18" errorType="UK specific errors" ruleId="GIR HMRC 18" nonImplementable="true">
        <!-- Compares an OECD0 resend with the previous submission. -->
        <p class="rule">The FilingInfo/FilingCE/Role in the OECD0 is not the same as the one previously supplied.</p>
        <p class="description">To change any detail in the ReportingEntity use an OECD2 or OECD3.</p>
    </pattern>

    <pattern id="rule-gir-hmrc-19" errorType="UK specific errors" ruleId="GIR HMRC 19" nonImplementable="true">
        <!-- Compares an OECD0 resend with the previous submission. -->
        <p class="rule">The FilingInfo/AccountingInfo/CFSofUPE in the OECD0 is not the same as the one previously supplied.</p>
        <p class="description">To change any detail in the ReportingEntity use an OECD2 or OECD3.</p>
    </pattern>

    <pattern id="rule-gir-hmrc-20" errorType="UK specific errors" ruleId="GIR HMRC 20" nonImplementable="true">
        <!-- Compares an OECD0 resend with the previous submission. -->
        <p class="rule">The FilingInfo/AccountingInfo/Currency in the OECD0 is not the same as the one previously supplied.</p>
        <p class="description">To change any detail in the ReportingEntity use an OECD2 or OECD3.</p>
    </pattern>

    <pattern id="rule-gir-hmrc-21" errorType="UK specific errors" ruleId="GIR HMRC 21" nonImplementable="true">
        <!-- Compares an OECD0 resend with the previous submission. -->
        <p class="rule">The FilingInfo/Period/Start or FilingInfo/Period/End date(s) in the OECD0 are not the same as the one previously supplied.</p>
        <p class="description">To change any detail in the ReportingEntity use an OECD2 or OECD3.</p>
    </pattern>

    <pattern id="rule-gir-hmrc-22" errorType="UK specific errors" ruleId="GIR HMRC 22">
        <p class="rule">Where the value of FilingInfo DocTypeIndic element is OECD0 or OECD2, the value of GeneralSection DocTypeIndic element must not be OECD3.</p>
        <p class="description">Ensure GeneralSection DocTypeIndic element is not OECD3.</p>
        <rule context="g:GLOBEBody[g:FilingInfo/g:DocSpec/stf:DocTypeIndic = ('OECD0', 'OECD2')]/g:GeneralSection/g:DocSpec/stf:DocTypeIndic">
            <assert test="normalize-space(.) != 'OECD3'">
                <value-of select="f:prefix('UK specific errors', 'DocTypeIndic', 'GIR HMRC 22', (f:sectionIds(.), concat('FilingInfo DocTypeIndic=', ancestor::g:GLOBEBody/g:FilingInfo/g:DocSpec/stf:DocTypeIndic)))"/> When the FilingInfo DocTypeIndic is OECD0 or OECD2, the GeneralSection DocTypeIndic must not be OECD3.
            </assert>
        </rule>
    </pattern>

    <!-- Emoji: the pictograph and emoticon blocks U+1F000-U+1FAFF (which include the regional
         indicator flags), Miscellaneous Symbols and Dingbats U+2600-U+27BF, and the emoji
         presentation selector U+FE0F. -->
    <pattern id="rule-gir-hmrc-23" errorType="UK specific errors" ruleId="GIR HMRC 23">
        <p class="rule">The submission must not contain emojis in any elements.</p>
        <p class="description">Ensure the submission does not contain emojis.</p>
        <rule context="g:GLOBE_OECD//*[not(*)]">
            <assert test="not(matches(., '[&#x1F000;-&#x1FAFF;&#x2600;-&#x27BF;&#xFE0F;]'))">
                <value-of select="f:prefix('UK specific errors', 'Emoji', 'GIR HMRC 23', (concat('Element=', local-name(.))))"/> Element <value-of select="local-name(.)"/> must not contain emojis.
            </assert>
        </rule>
    </pattern>

</schema>
