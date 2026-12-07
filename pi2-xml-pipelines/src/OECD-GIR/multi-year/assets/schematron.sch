<?xml version="1.0" encoding="UTF-8"?>
<!--
  Input: OECD GIRs appended under any root element, one GLOBE_OECD per Reporting Fiscal Year, in any order.
  References: MR = GloBE Model Rules; SH = Safe Harbours and Penalty Relief (Dec. 2022); GIR = GloBE Information Return notes.
-->
<schema xmlns="http://purl.oclc.org/dsdl/schematron"
        xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
        queryBinding="xslt3">
    <title>GIR Pillar 2 Multi-Year Consistency Schematron Validation Rules</title>
    <ns prefix="g"   uri="urn:oecd:ties:globe:v2"/>
    <ns prefix="stf" uri="urn:oecd:ties:globestf:v5"/>
    <ns prefix="iso" uri="urn:oecd:ties:isoglobetypes:v1"/>
    <ns prefix="xs"  uri="http://www.w3.org/2001/XMLSchema"/>
    <ns prefix="f"   uri="urn:local:functions"/>

    <!-- Indexes, always queried with a year's GLOBE_OECD as third argument. -->
    <xsl:key name="f:ceByTin"             match="g:CorporateStructure/g:CE" use="f:tins(g:ID)"/>
    <xsl:key name="f:excludedByName"      match="g:CorporateStructure/g:ExcludedEntity" use="normalize-space(g:Name)"/>
    <xsl:key name="f:etrByKey"            match="g:JurisdictionSection/g:GLoBETax/g:ETR" use="f:etrKey(.)"/>
    <xsl:key name="f:summaryByKey"        match="g:Summary" use="f:summaryKey(.)"/>
    <xsl:key name="f:jurSectionByJur"     match="g:JurisdictionSection" use="normalize-space(g:Jurisdiction)"/>
    <xsl:key name="f:attributionByCountry" match="g:UTPRAttribution/g:Attribution" use="normalize-space(g:ResCountryCode)"/>
    <xsl:key name="f:ltceByTin"           match="g:LowTaxJurisdiction/g:LTCE" use="normalize-space(g:TIN)"/>
    <xsl:key name="f:iirParentByTin"      match="g:LowTaxJurisdiction/g:LTCE/g:IIR/g:ParentEntity" use="normalize-space(g:TIN)"/>
    <xsl:key name="f:electionByKey"
             match="g:ETR/g:Election/*[g:Status] | g:QDMTT/g:CurrencyElection | g:CEComputation/g:Elections/*[g:Status]"
             use="f:electionKey(.)"/>
    <xsl:key name="f:holderByKey"
             match="g:JurisdictionSection/g:GLoBETax/g:ETR[g:ETRStatus/g:ETRComputation] | g:ETRComputation/g:CEComputation"
             use="f:holderKey(.)"/>

    <!-- Elections that cannot be revoked in the election year and the four following years, nor made again in the
         four years following a revocation (MR 10.1). The GloBE Loss Election (Art4.5) has rules of its own. -->
    <let name="fiveYearElections" value="('Art3.2.1.c', 'Art3.2.2', 'Art3.2.5', 'Art3.2.8', 'NoDefTaxAllocation',
                                           'CurrencyElection', 'Art1.5.3', 'Art3.2.1b', 'Art3.2.1c')"/>
    <let name="transitionalCbCRSafeHarbours" value="('GIR1203', 'GIR1204', 'GIR1205')"/>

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

    <xsl:function name="f:n" as="xs:double">
        <xsl:param name="node" as="node()*"/>
        <xsl:sequence select="if (exists($node)) then sum($node ! number(.)) else 0e0"/>
    </xsl:function>

    <xsl:function name="f:true" as="xs:boolean">
        <xsl:param name="node" as="node()*"/>
        <xsl:sequence select="some $x in $node satisfies normalize-space($x) = ('true', '1')"/>
    </xsl:function>

    <xsl:function name="f:date" as="xs:date?">
        <xsl:param name="node" as="node()*"/>
        <xsl:sequence select="($node ! normalize-space(.))[. castable as xs:date][1] ! xs:date(.)"/>
    </xsl:function>

    <xsl:function name="f:calendarYear" as="xs:integer?">
        <xsl:param name="node" as="node()*"/>
        <xsl:sequence select="f:date($node) ! year-from-date(.)"/>
    </xsl:function>

    <xsl:function name="f:yearOf" as="element()?">
        <xsl:param name="node" as="node()"/>
        <xsl:sequence select="$node/ancestor-or-self::g:GLOBE_OECD[1]"/>
    </xsl:function>

    <xsl:function name="f:period" as="xs:date">
        <xsl:param name="year" as="element()"/>
        <xsl:sequence select="(f:date($year/g:MessageSpec/g:ReportingPeriod), xs:date('0001-01-01'))[1]"/>
    </xsl:function>

    <xsl:function name="f:yearLabel" as="xs:string">
        <xsl:param name="year" as="element()?"/>
        <xsl:sequence select="if ($year) then normalize-space($year/g:MessageSpec/g:ReportingPeriod) else ''"/>
    </xsl:function>

    <xsl:function name="f:earlierYears" as="element()*">
        <xsl:param name="year" as="element()"/>
        <xsl:variable name="period" select="f:period($year)"/>
        <xsl:sequence select="$year/../g:GLOBE_OECD[f:period(.) lt $period]"/>
    </xsl:function>

    <xsl:function name="f:previousYear" as="element()?">
        <xsl:param name="year" as="element()"/>
        <xsl:variable name="earlierYears" select="f:earlierYears($year)"/>
        <xsl:variable name="latestPeriod" select="max($earlierYears ! f:period(.))"/>
        <xsl:sequence select="$earlierYears[f:period(.) = $latestPeriod][1]"/>
    </xsl:function>

    <xsl:function name="f:nextYear" as="element()?">
        <xsl:param name="year" as="element()"/>
        <xsl:variable name="period" select="f:period($year)"/>
        <xsl:variable name="laterYears" select="$year/../g:GLOBE_OECD[f:period(.) gt $period]"/>
        <xsl:variable name="earliestPeriod" select="min($laterYears ! f:period(.))"/>
        <xsl:sequence select="$laterYears[f:period(.) = $earliestPeriod][1]"/>
    </xsl:function>

    <xsl:function name="f:yearOfCalendarYear" as="element()?">
        <xsl:param name="year" as="element()"/>
        <xsl:param name="calendarYear"  as="xs:integer?"/>
        <xsl:sequence select="$year/../g:GLOBE_OECD[year-from-date(f:period(.)) = $calendarYear][1]"/>
    </xsl:function>

    <xsl:function name="f:tins" as="xs:string*">
        <xsl:param name="id" as="element()*"/>
        <xsl:sequence select="($id/g:TIN[not(@unknown = ('true', '1'))] ! normalize-space(.))[. != '' and upper-case(.) != 'NOTIN']"/>
    </xsl:function>

    <xsl:function name="f:etrKey" as="xs:string">
        <xsl:param name="etr" as="element()"/>
        <xsl:sequence select="concat(normalize-space($etr/ancestor::g:JurisdictionSection[1]/g:Jurisdiction), '|',
                                     string-join(sort(distinct-values($etr/g:SubGroup/g:TIN ! normalize-space(.))), ','))"/>
    </xsl:function>

    <xsl:function name="f:etrLabel" as="xs:string">
        <xsl:param name="etr" as="element()"/>
        <xsl:variable name="subGroup" select="string-join(distinct-values($etr/g:SubGroup/g:TIN ! normalize-space(.)), ',')"/>
        <xsl:sequence select="concat(normalize-space($etr/ancestor::g:JurisdictionSection[1]/g:Jurisdiction),
                                     if ($subGroup) then concat(' sub-group ', $subGroup) else '')"/>
    </xsl:function>

    <xsl:function name="f:summaryKey" as="xs:string">
        <xsl:param name="summary" as="element()"/>
        <xsl:sequence select="concat(normalize-space($summary/g:Jurisdiction/g:JurisdictionName), '|',
                                     string-join(sort(distinct-values($summary/g:Jurisdiction/g:Subgroup/g:TIN ! normalize-space(.))), ','))"/>
    </xsl:function>

    <xsl:function name="f:holderKey" as="xs:string">
        <xsl:param name="holder" as="element()"/>
        <xsl:sequence select="if (local-name($holder) = 'CEComputation')
            then concat('CE|', normalize-space($holder/ancestor::g:JurisdictionSection[1]/g:Jurisdiction), '|', normalize-space($holder/g:TIN[1]))
            else concat('ETR|', f:etrKey($holder))"/>
    </xsl:function>

    <xsl:function name="f:electionHolder" as="element()">
        <xsl:param name="election" as="element()"/>
        <xsl:sequence select="($election/ancestor::g:CEComputation[1], $election/ancestor::g:ETR[1])[1]"/>
    </xsl:function>

    <xsl:function name="f:electionKey" as="xs:string">
        <xsl:param name="election" as="element()"/>
        <xsl:sequence select="concat(local-name($election), '|', f:holderKey(f:electionHolder($election)))"/>
    </xsl:function>

    <xsl:function name="f:electionLabel" as="xs:string">
        <xsl:param name="election" as="element()"/>
        <xsl:variable name="holder" select="f:electionHolder($election)"/>
        <xsl:sequence select="concat(local-name($election), ' (',
            if (local-name($holder) = 'CEComputation')
                then concat(normalize-space($holder/ancestor::g:JurisdictionSection[1]/g:Jurisdiction), ' CE ', normalize-space($holder/g:TIN[1]))
                else f:etrLabel($holder),
            ')')"/>
    </xsl:function>

    <xsl:function name="f:statuses" as="xs:string">
        <xsl:param name="ce" as="element()"/>
        <xsl:sequence select="string-join(sort(distinct-values($ce/g:ID/g:GlobeStatus ! normalize-space(.))), ',')"/>
    </xsl:function>

    <xsl:function name="f:countries" as="xs:string">
        <xsl:param name="ce" as="element()"/>
        <xsl:sequence select="string-join(sort(distinct-values($ce/g:ID/g:ResCountryCode ! normalize-space(.))), ',')"/>
    </xsl:function>

    <xsl:function name="f:ownership" as="xs:string">
        <xsl:param name="ce" as="element()"/>
        <xsl:sequence select="string-join(sort(distinct-values(
            for $o in $ce/g:Ownership return concat(normalize-space($o/g:TIN), '@', string(number($o/g:OwnershipPercentage))))), ';')"/>
    </xsl:function>

    <!-- PreGlobeStatus (GIR7xx) as the GlobeStatus (GIR3xx) it was. POPE, IPE and UPE (GIR716-718) have none. -->
    <xsl:function name="f:preStatusAsStatus" as="xs:string?">
        <xsl:param name="code" as="xs:string"/>
        <xsl:variable name="statusNumber" select="if (matches($code, '^GIR7\d\d$')) then xs:integer(substring($code, 4)) else 0"/>
        <xsl:sequence select="
            if ($statusNumber ge 701 and $statusNumber le 715) then concat('GIR', $statusNumber - 400)
            else if ($statusNumber = 719) then 'GIR316'
            else if ($statusNumber = 720) then 'GIR317'
            else if ($statusNumber = 721) then 'GIR318'
            else ()"/>
    </xsl:function>

    <xsl:function name="f:hasTopUpTax" as="xs:boolean">
        <xsl:param name="jurisdiction"   as="xs:string"/>
        <xsl:param name="year" as="element()"/>
        <xsl:variable name="section" select="key('f:jurSectionByJur', $jurisdiction, $year)"/>
        <xsl:sequence select="exists($section/g:LowTaxJurisdiction/g:LTCE)
            or exists($section/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation[number(g:TopUpTax) gt 0])"/>
    </xsl:function>

    <pattern id="rule-HIST00001" errorType="Multi-year warning" ruleId="HIST00001">
        <p class="rule">Successive declarations must cover successive fiscal years: the FilingInfo/Period/Start of a year is the day after the FilingInfo/Period/End of the previous appended declaration.</p>
        <p class="description">Multi-year warning: a gap or an overlap between two declarations means a year is missing or misdated; checks against "the previous year" then compare years that do not follow each other.</p>
        <rule context="g:GLOBE_OECD[exists(f:previousYear(.))]">
            <let name="previousYear" value="f:previousYear(.)"/>
            <let name="fiscalYearStart" value="min(g:GLOBEBody/g:FilingInfo/g:Period/g:Start ! f:date(.))"/>
            <let name="previousFiscalYearEnd" value="max($previousYear/g:GLOBEBody/g:FilingInfo/g:Period/g:End ! f:date(.))"/>
            <assert test="empty($fiscalYearStart) or empty($previousFiscalYearEnd) or $fiscalYearStart = $previousFiscalYearEnd + xs:dayTimeDuration('P1D')">
                <value-of select="f:prefix('Multi-year warning', 'FilingInfo', 'HIST00001', (
                    concat('Year=', f:yearLabel(.)), concat('PreviousYear=', f:yearLabel($previousYear))
                ))"/> The fiscal year starting <value-of select="$fiscalYearStart"/> does not follow the previous declaration's fiscal year ending <value-of select="$previousFiscalYearEnd"/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST00002" errorType="Multi-year check" ruleId="HIST00002">
        <p class="rule">The appended declarations hold one declaration per Reporting Fiscal Year.</p>
        <p class="description">Multi-year check: the accepted messages of a year must first be consolidated into one declaration; two declarations with the same ReportingPeriod cannot be compared with each other.</p>
        <rule context="g:GLOBE_OECD">
            <let name="period" value="f:period(.)"/>
            <assert test="count(../g:GLOBE_OECD[f:period(.) = $period]) = 1">
                <value-of select="f:prefix('Multi-year check', 'MessageSpec', 'HIST00002', (
                    concat('Year=', f:yearLabel(.)), concat('MessageRefId=', g:MessageSpec/g:MessageRefId)
                ))"/> Several declarations share the ReportingPeriod <value-of select="f:yearLabel(.)"/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST00003" errorType="Multi-year warning" ruleId="HIST00003">
        <p class="rule">The Ultimate Parent Entity stays the same from one year to the next.</p>
        <p class="description">Multi-year warning: a change of UPE TIN means another group, or a change of control that must be reviewed against the whole corporate structure.</p>
        <rule context="g:GLOBE_OECD[exists(f:previousYear(.))]">
            <let name="previousYear" value="f:previousYear(.)"/>
            <let name="upeTins" value="distinct-values(f:tins(g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:UPE/*/g:ID))"/>
            <let name="previousUpeTins" value="distinct-values(f:tins($previousYear/g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:UPE/*/g:ID))"/>
            <assert test="empty($upeTins) or empty($previousUpeTins) or exists($upeTins[. = $previousUpeTins])">
                <value-of select="f:prefix('Multi-year warning', 'CorporateStructure', 'HIST00003', (
                    concat('Year=', f:yearLabel(.)), concat('UPE TIN=', string-join($upeTins, ','))
                ))"/> The UPE TIN (<value-of select="string-join($upeTins, ', ')"/>) differs from the previous year's (<value-of select="string-join($previousUpeTins, ', ')"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST01001" errorType="Multi-year check" ruleId="HIST01001">
        <p class="rule">Transitional CbCR Safe Harbour, once out always out, as claimed in the Summary: a jurisdiction and sub-group whose Summary did not claim the safe harbour in an earlier year cannot claim it in a later year (SH para. 11 and 35).</p>
        <p class="description">Multi-year check on the Summary claims (Summary/SafeHarbour GIR1203, GIR1204, GIR1205), matched by JurisdictionName and Subgroup TINs (no TIN: the jurisdiction's main group). A claim is an error when an earlier declaration has a Summary for the same jurisdiction and sub-group without any of these codes. A jurisdiction and sub-group absent from an earlier declaration (no Constituent Entity there, SH para. 36) is not locked out. HIST01002 applies the same rule to the safe harbour data of the ETR.</p>
        <rule context="g:Summary[g:SafeHarbour = $transitionalCbCRSafeHarbours]">
            <let name="summaryKey" value="f:summaryKey(.)"/>
            <let name="yearsWithoutSafeHarbour" value="f:earlierYears(f:yearOf(.))[some $s in key('f:summaryByKey', $summaryKey, .) satisfies not($s/g:SafeHarbour = $transitionalCbCRSafeHarbours)]"/>
            <assert test="empty($yearsWithoutSafeHarbour)">
                <value-of select="f:prefix('Multi-year check', 'Summary', 'HIST01001', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('Jurisdiction=', g:Jurisdiction/g:JurisdictionName),
                    concat('Subgroup TIN=', string-join(g:Jurisdiction/g:Subgroup/g:TIN, ','))
                ))"/> The Summary claims the Transitional CbCR Safe Harbour although the Summary of <value-of select="string-join($yearsWithoutSafeHarbour ! f:yearLabel(.), ', ')"/> did not: once out, always out.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST01002" errorType="Multi-year check" ruleId="HIST01002">
        <p class="rule">Transitional CbCR Safe Harbour, once out always out, as reported in the ETR: a jurisdiction and sub-group whose ETR did not report the safe harbour data in an earlier year cannot report it in a later year (SH para. 11 and 35).</p>
        <p class="description">Multi-year check on the safe harbour data of the ETR (ETRStatus/ETRException/TransitionalCbCRSafeHarbour), matched by Jurisdiction and SubGroup TINs (no TIN: the jurisdiction's main group). Reporting it is an error when an earlier declaration has an ETR for the same jurisdiction and sub-group without it, for instance computed under the full GloBE rules. A jurisdiction and sub-group absent from an earlier declaration (no Constituent Entity there, SH para. 36) is not locked out. HIST01001 applies the same rule to the claims of the Summary.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR[g:ETRStatus/g:ETRException/g:TransitionalCbCRSafeHarbour]">
            <let name="etrKey" value="f:etrKey(.)"/>
            <let name="yearsWithoutSafeHarbour" value="f:earlierYears(f:yearOf(.))[some $e in key('f:etrByKey', $etrKey, .) satisfies empty($e/g:ETRStatus/g:ETRException/g:TransitionalCbCRSafeHarbour)]"/>
            <assert test="empty($yearsWithoutSafeHarbour)">
                <value-of select="f:prefix('Multi-year check', 'ETR', 'HIST01002', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('ETR=', f:etrLabel(.))
                ))"/> The ETR of <value-of select="f:etrLabel(.)"/> reports the Transitional CbCR Safe Harbour although its ETR of <value-of select="string-join($yearsWithoutSafeHarbour ! f:yearLabel(.), ', ')"/> did not: once out, always out.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST02001" errorType="Multi-year check" ruleId="HIST02001">
        <p class="rule">An election in force keeps the same ElectionYear from one declaration to the next (GIR 3.2.3.1.a.3).</p>
        <p class="description">Multi-year check: when an election is in force (Status true) in two successive years, its ElectionYear must be the same in both.</p>
        <rule context="g:ETR/g:Election/*[f:true(g:Status)][g:ElectionYear] | g:QDMTT/g:CurrencyElection[f:true(g:Status)][g:ElectionYear] | g:CEComputation/g:Elections/*[f:true(g:Status)][g:ElectionYear]">
            <let name="previousYear" value="f:previousYear(f:yearOf(.))"/>
            <let name="previousElections" value="if ($previousYear) then key('f:electionByKey', f:electionKey(.), $previousYear)[f:true(g:Status)][g:ElectionYear] else ()"/>
            <let name="electionYear" value="f:calendarYear(g:ElectionYear)"/>
            <assert test="every $b in $previousElections satisfies f:calendarYear($b/g:ElectionYear) = $electionYear">
                <value-of select="f:prefix('Multi-year check', 'Election', 'HIST02001', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('Election=', f:electionLabel(.))
                ))"/> <value-of select="f:electionLabel(.)"/> has ElectionYear <value-of select="g:ElectionYear"/>, but <value-of select="string-join($previousElections/g:ElectionYear, ', ')"/> in <value-of select="f:yearLabel($previousYear)"/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST02002" errorType="Multi-year check" ruleId="HIST02002">
        <p class="rule">A Five-Year Election cannot be revoked with respect to the election year or the four succeeding Fiscal Years (MR 10.1).</p>
        <p class="description">Multi-year check: a five-year election (Art. 3.2.1(c), 3.2.2, 3.2.5, 3.2.8, deferred tax allocation, currency, and the entity elections Art. 1.5.3, 3.2.1(b), 3.2.1(c)) in force in a year must still be in force in the next appended year whenever that year is within the election year plus four, for the same jurisdiction, sub-group or entity still computed under the GloBE rules.</p>
        <rule context="g:ETR/g:Election/*[local-name() = $fiveYearElections][f:true(g:Status)][g:ElectionYear] | g:QDMTT/g:CurrencyElection[f:true(g:Status)][g:ElectionYear] | g:CEComputation/g:Elections/*[local-name() = $fiveYearElections][f:true(g:Status)][g:ElectionYear]">
            <let name="nextYear" value="f:nextYear(f:yearOf(.))"/>
            <let name="electionYear" value="f:calendarYear(g:ElectionYear)"/>
            <let name="nextCalendarYear" value="if ($nextYear) then year-from-date(f:period($nextYear)) else ()"/>
            <let name="revocationForbidden" value="exists($nextYear) and exists($electionYear) and $nextCalendarYear lt $electionYear + 5
                                      and exists(key('f:holderByKey', f:holderKey(f:electionHolder(.)), $nextYear))"/>
            <assert test="not($revocationForbidden) or exists(key('f:electionByKey', f:electionKey(.), $nextYear)[f:true(g:Status)])">
                <value-of select="f:prefix('Multi-year check', 'Election', 'HIST02002', (
                    concat('Year=', f:yearLabel($nextYear)), concat('Election=', f:electionLabel(.))
                ))"/> The five-year election <value-of select="f:electionLabel(.)"/> made in <value-of select="$electionYear"/> is in force in <value-of select="f:yearLabel(f:yearOf(.))"/> but not in <value-of select="f:yearLabel($nextYear)"/>: it cannot be revoked before <value-of select="$electionYear + 5"/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST02003" errorType="Multi-year check" ruleId="HIST02003">
        <p class="rule">After its revocation, a Five-Year Election cannot be made again for the four succeeding Fiscal Years (MR 10.1); a revoked GloBE Loss Election can never be made again (MR 4.5.5).</p>
        <p class="description">Multi-year check: an election in force with an ElectionYear no later than four years after a RevocationYear reported in an earlier declaration is an error; for the GloBE Loss Election (Art. 4.5), any earlier revocation is.</p>
        <rule context="g:ETR/g:Election/*[local-name() = ($fiveYearElections, 'Art4.5')][f:true(g:Status)][g:ElectionYear] | g:QDMTT/g:CurrencyElection[f:true(g:Status)][g:ElectionYear] | g:CEComputation/g:Elections/*[local-name() = $fiveYearElections][f:true(g:Status)][g:ElectionYear]">
            <let name="electionKey" value="f:electionKey(.)"/>
            <let name="electionYear" value="f:calendarYear(g:ElectionYear)"/>
            <let name="revocations" value="for $g in f:earlierYears(f:yearOf(.)) return key('f:electionByKey', $electionKey, $g)/g:RevocationYear"/>
            <let name="blockingRevocations" value="$revocations[local-name(current()) = 'Art4.5' or $electionYear le f:calendarYear(.) + 4]"/>
            <assert test="empty($blockingRevocations)">
                <value-of select="f:prefix('Multi-year check', 'Election', 'HIST02003', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('Election=', f:electionLabel(.))
                ))"/> <value-of select="f:electionLabel(.)"/> is in force with ElectionYear <value-of select="g:ElectionYear"/> although it was revoked in <value-of select="string-join(distinct-values($blockingRevocations ! normalize-space(.)), ', ')"/><value-of select="if (local-name() = 'Art4.5') then ': a revoked GloBE Loss Election cannot be made again.' else ': it cannot be made again within four years of its revocation.'"/>
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST02004" errorType="Multi-year check" ruleId="HIST02004">
        <p class="rule">The GloBE Loss Election is made with the first GloBE Information Return that includes the jurisdiction (MR 4.5.1, GIR 3.2.3.1.a.5).</p>
        <p class="description">Multi-year check: a GloBE Loss Election (Art. 4.5) in force is an error when an earlier declaration computed the same jurisdiction and sub-group under the GloBE rules without it.</p>
        <rule context="g:ETR/g:Election/g:Art4.5[f:true(g:Status)]">
            <let name="holderKey" value="f:holderKey(f:electionHolder(.))"/>
            <let name="electionKey" value="f:electionKey(.)"/>
            <let name="yearsWithoutElection" value="f:earlierYears(f:yearOf(.))[exists(key('f:holderByKey', $holderKey, .)) and empty(key('f:electionByKey', $electionKey, .)[f:true(g:Status)])]"/>
            <assert test="empty($yearsWithoutElection)">
                <value-of select="f:prefix('Multi-year check', 'Election', 'HIST02004', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('Election=', f:electionLabel(.))
                ))"/> The GloBE Loss Election <value-of select="f:electionLabel(.)"/> is in force although <value-of select="string-join($yearsWithoutElection ! f:yearLabel(.), ', ')"/> computed the jurisdiction without it: it can only be made with the first return including the jurisdiction.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST03001" errorType="Multi-year check" ruleId="HIST03001">
        <p class="rule">Excess Negative Tax Expense Carry-forward: the PriorYearBalance of a year equals the Remaining balance of the previous year (GIR 3.2.1.2.b).</p>
        <p class="description">Multi-year check: for the same jurisdiction and sub-group, OverallComputation/ExcessNegTaxExpense/PriorYearBalance must equal the previous declaration's ExcessNegTaxExpense/Remaining.</p>
        <rule context="g:ETRComputation/g:OverallComputation/g:ExcessNegTaxExpense">
            <let name="etr" value="ancestor::g:ETR[1]"/>
            <let name="previousYear" value="f:previousYear(f:yearOf(.))"/>
            <let name="previousExcessNegTaxExpense" value="if ($previousYear) then key('f:etrByKey', f:etrKey($etr), $previousYear)/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:ExcessNegTaxExpense else ()"/>
            <assert test="count($previousExcessNegTaxExpense) ne 1 or f:n(g:PriorYearBalance) = f:n($previousExcessNegTaxExpense/g:Remaining)">
                <value-of select="f:prefix('Multi-year check', 'OverallComputation', 'HIST03001', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('ETR=', f:etrLabel($etr))
                ))"/> ExcessNegTaxExpense/PriorYearBalance (<value-of select="f:n(g:PriorYearBalance)"/>) differs from the Remaining balance of <value-of select="f:yearLabel($previousYear)"/> (<value-of select="f:n($previousExcessNegTaxExpense/g:Remaining)"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST03002" errorType="Multi-year check" ruleId="HIST03002">
        <p class="rule">Art. 3.2.1(c) election: the QualOwnerIntentBalance of a year equals the OutstandingBalance of the previous year (GIR 3.2.3.1.b).</p>
        <p class="description">Multi-year check: for the same jurisdiction and sub-group, Election/Art3.2.1.c/QualOwnerIntentBalance must equal the previous declaration's OutstandingBalance.</p>
        <rule context="g:ETR/g:Election/g:Art3.2.1.c[g:QualOwnerIntentBalance]">
            <let name="previousYear" value="f:previousYear(f:yearOf(.))"/>
            <let name="previousElections" value="if ($previousYear) then key('f:electionByKey', f:electionKey(.), $previousYear)[g:OutstandingBalance] else ()"/>
            <assert test="count($previousElections) ne 1 or f:n(g:QualOwnerIntentBalance) = f:n($previousElections/g:OutstandingBalance)">
                <value-of select="f:prefix('Multi-year check', 'Election', 'HIST03002', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('Election=', f:electionLabel(.))
                ))"/> QualOwnerIntentBalance (<value-of select="f:n(g:QualOwnerIntentBalance)"/>) differs from the OutstandingBalance of <value-of select="f:yearLabel($previousYear)"/> (<value-of select="f:n($previousElections/g:OutstandingBalance)"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST03003" errorType="Multi-year check" ruleId="HIST03003">
        <p class="rule">UTPR Top-up Tax carry-forward: the UTPRTopUpTaxCarryForward of a jurisdiction equals its UTPRTopUpTaxCarriedForward of the previous year.</p>
        <p class="description">Multi-year check: per UTPR jurisdiction (Attribution/ResCountryCode), the sum of UTPRTopUpTaxCarryForward must equal the previous declaration's sum of UTPRTopUpTaxCarriedForward, when that jurisdiction had an attribution the previous year.</p>
        <rule context="g:UTPRAttribution/g:Attribution">
            <let name="country" value="normalize-space(g:ResCountryCode)"/>
            <let name="year" value="f:yearOf(.)"/>
            <let name="previousYear" value="f:previousYear($year)"/>
            <let name="attributions" value="key('f:attributionByCountry', $country, $year)"/>
            <let name="previousAttributions" value="if ($previousYear) then key('f:attributionByCountry', $country, $previousYear) else ()"/>
            <assert test="not(. is $attributions[1]) or empty($previousAttributions) or f:n($attributions/g:UTPRTopUpTaxCarryForward) = f:n($previousAttributions/g:UTPRTopUpTaxCarriedForward)">
                <value-of select="f:prefix('Multi-year check', 'UTPRAttribution', 'HIST03003', (
                    concat('Year=', f:yearLabel($year)), concat('ResCountryCode=', $country)
                ))"/> UTPRTopUpTaxCarryForward (<value-of select="f:n($attributions/g:UTPRTopUpTaxCarryForward)"/>) differs from the UTPRTopUpTaxCarriedForward of <value-of select="f:yearLabel($previousYear)"/> (<value-of select="f:n($previousAttributions/g:UTPRTopUpTaxCarriedForward)"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST03004" errorType="Multi-year warning" ruleId="HIST03004">
        <p class="rule">De minimis exclusion: the financial data of a prior year used in the three-year average match the data reported for that year (MR 5.5.3).</p>
        <p class="description">Multi-year warning: Deminimis-SimplifiedNMCECalc/FinancialData for a Year among the appended declarations must report the same Revenue, GlobeRevenue, NetGlobeIncome and FANIL as the de minimis FinancialData of that Year in that year's own declaration, for the same jurisdiction and sub-group.</p>
        <rule context="g:Deminimis-SimplifiedNMCECalc/g:FinancialData[exists(f:calendarYear(g:Year))]">
            <let name="year" value="f:yearOf(.)"/>
            <let name="dataYear" value="f:calendarYear(g:Year)"/>
            <let name="reportedYear" value="f:yearOfCalendarYear($year, $dataYear)"/>
            <let name="reportedFinancialData" value="if ($reportedYear and not($reportedYear is $year))
                then key('f:etrByKey', f:etrKey(ancestor::g:ETR[1]), $reportedYear)//g:Deminimis-SimplifiedNMCECalc/g:FinancialData[f:calendarYear(g:Year) = $dataYear]
                else ()"/>
            <let name="fields" value="('Revenue', 'GlobeRevenue', 'NetGlobeIncome', 'FANIL')"/>
            <let name="differingFields" value="for $field in $fields return $field[count($reportedFinancialData) = 1 and f:n(current()/*[local-name() = $field]) ne f:n($reportedFinancialData/*[local-name() = $field])]"/>
            <assert test="empty($differingFields)">
                <value-of select="f:prefix('Multi-year warning', 'ETRException', 'HIST03004', (
                    concat('Year=', f:yearLabel($year)), concat('ETR=', f:etrLabel(ancestor::g:ETR[1])), concat('FinancialData Year=', $dataYear)
                ))"/> The de minimis FinancialData of <value-of select="$dataYear"/> differ from the ones reported in <value-of select="f:yearLabel($reportedYear)"/> (<value-of select="string-join($differingFields, ', ')"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST03005" errorType="Multi-year warning" ruleId="HIST03005">
        <p class="rule">Additional Top-up Tax (Art. 5.4): the Previous figures of a recalculated year match the figures reported in that year's declaration.</p>
        <p class="description">Multi-year warning: AdditionalTopUpTax/NONArt4.1.5/Previous NetGlobeIncome, AdjustedCoveredTax, ExcessProfits and TopUpTax must equal the OverallComputation reported for that Year, for the same jurisdiction and sub-group, when the declaration of that Year is among the appended declarations.</p>
        <rule context="g:AdditionalTopUpTax/g:NONArt4.1.5[exists(f:calendarYear(g:Year))]">
            <let name="year" value="f:yearOf(.)"/>
            <let name="recalculatedYear" value="f:calendarYear(g:Year)"/>
            <let name="reportedYear" value="f:yearOfCalendarYear($year, $recalculatedYear)"/>
            <let name="reportedComputation" value="if ($reportedYear and not($reportedYear is $year))
                then key('f:etrByKey', f:etrKey(ancestor::g:ETR[1]), $reportedYear)/g:ETRStatus/g:ETRComputation/g:OverallComputation
                else ()"/>
            <let name="differingFields" value="if (count($reportedComputation) ne 1) then () else (
                'NetGlobeIncome'[f:n(current()/g:Previous/g:NetGlobeIncome) ne f:n($reportedComputation/g:NetGlobeIncome/g:Total)],
                'AdjustedCoveredTax'[f:n(current()/g:Previous/g:AdjustedCoveredTax) ne f:n($reportedComputation/g:AdjustedCoveredTax/g:Total)],
                'ExcessProfits'[f:n(current()/g:Previous/g:ExcessProfits) ne f:n($reportedComputation/g:ExcessProfits)],
                'TopUpTax'[f:n(current()/g:Previous/g:TopUpTax) ne f:n($reportedComputation/g:TopUpTax)])"/>
            <assert test="empty($differingFields)">
                <value-of select="f:prefix('Multi-year warning', 'AdditionalTopUpTax', 'HIST03005', (
                    concat('Year=', f:yearLabel($year)), concat('ETR=', f:etrLabel(ancestor::g:ETR[1])), concat('Recalculated Year=', $recalculatedYear)
                ))"/> The Previous figures of <value-of select="$recalculatedYear"/> differ from the ones reported in <value-of select="f:yearLabel($reportedYear)"/> (<value-of select="string-join($differingFields, ', ')"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST04001" errorType="Multi-year check" ruleId="HIST04001">
        <p class="rule">The Transition Year of a jurisdiction is the first year it is computed under the GloBE rules, and never changes (MR 9.1, 10.1; GIR 3.2.2.3).</p>
        <p class="description">Multi-year check: a DeferTaxAdjustAmt/Transition/Year must equal every Transition Year reported for the same jurisdiction and sub-group in earlier declarations, and no earlier declaration may compute that jurisdiction and sub-group under the GloBE rules (ETRComputation) for a year before it.</p>
        <rule context="g:DeferTaxAdjustAmt/g:Transition[exists(f:calendarYear(g:Year))]">
            <let name="etr" value="ancestor::g:ETR[1]"/>
            <let name="etrKey" value="f:etrKey($etr)"/>
            <let name="transitionYear" value="f:calendarYear(g:Year)"/>
            <let name="earlierYears" value="f:earlierYears(f:yearOf(.))"/>
            <let name="reportedTransitionYears" value="distinct-values(for $g in $earlierYears return key('f:etrByKey', $etrKey, $g)//g:DeferTaxAdjustAmt/g:Transition/g:Year ! f:calendarYear(.))"/>
            <let name="yearsComputedBefore" value="$earlierYears[year-from-date(f:period(.)) lt $transitionYear][exists(key('f:etrByKey', $etrKey, .)/g:ETRStatus/g:ETRComputation)]"/>
            <assert test="every $r in $reportedTransitionYears satisfies $r = $transitionYear">
                <value-of select="f:prefix('Multi-year check', 'Transition', 'HIST04001', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('ETR=', f:etrLabel($etr))
                ))"/> The Transition Year <value-of select="$transitionYear"/> differs from the one reported earlier (<value-of select="string-join($reportedTransitionYears ! string(.), ', ')"/>).
            </assert>
            <assert test="empty($yearsComputedBefore)">
                <value-of select="f:prefix('Multi-year check', 'Transition', 'HIST04001', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('ETR=', f:etrLabel($etr))
                ))"/> The Transition Year <value-of select="$transitionYear"/> is later than <value-of select="string-join($yearsComputedBefore ! f:yearLabel(.), ', ')"/>, already computed under the GloBE rules.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST04002" errorType="Multi-year check" ruleId="HIST04002">
        <p class="rule">Initial phase of international activity (MR 9.3): its start date and reference jurisdiction never change.</p>
        <p class="description">Multi-year check: GLoBETax/InitialIntActivity StartDate and ReferenceJurisdiction/ResCountryCode must equal the ones reported for the same jurisdiction in every earlier declaration.</p>
        <rule context="g:GLoBETax/g:InitialIntActivity">
            <let name="jurisdiction" value="normalize-space(ancestor::g:JurisdictionSection[1]/g:Jurisdiction)"/>
            <let name="startDate" value="normalize-space(g:StartDate)"/>
            <let name="referenceJurisdiction" value="normalize-space(g:ReferenceJurisdiction/g:ResCountryCode)"/>
            <let name="earlierActivities" value="for $g in f:earlierYears(f:yearOf(.)) return key('f:jurSectionByJur', $jurisdiction, $g)/g:GLoBETax/g:InitialIntActivity"/>
            <let name="differingActivities" value="$earlierActivities[normalize-space(g:StartDate) ne $startDate or normalize-space(g:ReferenceJurisdiction/g:ResCountryCode) ne $referenceJurisdiction]"/>
            <assert test="empty($differingActivities)">
                <value-of select="f:prefix('Multi-year check', 'InitialIntActivity', 'HIST04002', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('Jurisdiction=', $jurisdiction)
                ))"/> InitialIntActivity starts <value-of select="$startDate"/> with reference jurisdiction <value-of select="$referenceJurisdiction"/>, but <value-of select="string-join($differingActivities ! concat(normalize-space(g:StartDate), ' / ', normalize-space(g:ReferenceJurisdiction/g:ResCountryCode), ' in ', f:yearLabel(f:yearOf(.))), '; ')"/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST05001" errorType="Multi-year check" ruleId="HIST05001">
        <p class="rule">An Excluded Entity reported without change (Change = false) appears in the previous year with the same type (GIR 1.3.2.2.1).</p>
        <p class="description">Multi-year check: ExcludedEntity with Change false must match, by Name and Type, an ExcludedEntity of the previous declaration.</p>
        <rule context="g:CorporateStructure/g:ExcludedEntity[not(f:true(g:Change))]">
            <let name="previousYear" value="f:previousYear(f:yearOf(.))"/>
            <let name="excludedType" value="normalize-space(g:Type)"/>
            <assert test="empty($previousYear) or exists(key('f:excludedByName', normalize-space(g:Name), $previousYear)[normalize-space(g:Type) = $excludedType])">
                <value-of select="f:prefix('Multi-year check', 'CorporateStructure', 'HIST05001', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('ExcludedEntity=', g:Name)
                ))"/> Excluded Entity '<value-of select="g:Name"/>' (<value-of select="$excludedType"/>) is reported unchanged, but <value-of select="f:yearLabel($previousYear)"/> has no such Excluded Entity.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST05002" errorType="Multi-year check" ruleId="HIST05002">
        <p class="rule">A change of GloBE status, jurisdiction, ownership or QIIR of a Constituent Entity, or a new Constituent Entity, is reported as an OwnershipChange, unless UnreportChangeCorpStr is true (GIR 1.3.3).</p>
        <p class="description">Multi-year check: for a CE also reported the previous year (matched by TIN), a different set of GlobeStatus, ResCountryCode, Ownership (owner TIN and percentage) or a QIIR added or removed requires an OwnershipChange on that CE; so does a CE that was not in the previous declaration. UnreportChangeCorpStr true waives it, within the limits of HIST05004.</p>
        <rule context="g:CorporateStructure/g:CE[exists(f:tins(g:ID))][exists(f:previousYear(f:yearOf(.)))]">
            <let name="previousYear" value="f:previousYear(f:yearOf(.))"/>
            <let name="previousCe" value="key('f:ceByTin', f:tins(g:ID), $previousYear)[1]"/>
            <let name="changes" value="if (empty($previousCe)) then 'joined the group' else (
                'GlobeStatus'[f:statuses(current()) ne f:statuses($previousCe)],
                'ResCountryCode'[f:countries(current()) ne f:countries($previousCe)],
                'Ownership'[f:ownership(current()) ne f:ownership($previousCe)],
                'QIIR'[exists(current()/g:QIIR) ne exists($previousCe/g:QIIR)])"/>
            <assert test="empty($changes) or exists(g:OwnershipChange) or f:true(../g:UnreportChangeCorpStr)">
                <value-of select="f:prefix('Multi-year check', 'CorporateStructure', 'HIST05002', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('CE TIN=', string-join(f:tins(g:ID), ','))
                ))"/> CE TIN '<value-of select="string-join(f:tins(g:ID), ', ')"/>' changed since <value-of select="f:yearLabel($previousYear)"/> (<value-of select="string-join($changes, ', ')"/>) but reports no OwnershipChange, and UnreportChangeCorpStr is not true.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST05003" errorType="Multi-year warning" ruleId="HIST05003">
        <p class="rule">A Constituent Entity that disappears from one year to the next has its leaving reported as an OwnershipChange.</p>
        <p class="description">Multi-year warning: a CE of a declaration absent from the next declaration (matched by TIN) should report an OwnershipChange in its last year, unless the next declaration has UnreportChangeCorpStr true.</p>
        <rule context="g:CorporateStructure/g:CE[exists(f:tins(g:ID))][exists(f:nextYear(f:yearOf(.)))]">
            <let name="nextYear" value="f:nextYear(f:yearOf(.))"/>
            <assert test="exists(key('f:ceByTin', f:tins(g:ID), $nextYear)) or exists(g:OwnershipChange)
                          or f:true($nextYear/g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:UnreportChangeCorpStr)">
                <value-of select="f:prefix('Multi-year warning', 'CorporateStructure', 'HIST05003', (
                    concat('Year=', f:yearLabel($nextYear)), concat('CE TIN=', string-join(f:tins(g:ID), ','))
                ))"/> CE TIN '<value-of select="string-join(f:tins(g:ID), ', ')"/>' of <value-of select="f:yearLabel(f:yearOf(.))"/> is no longer reported in <value-of select="f:yearLabel($nextYear)"/>, and no OwnershipChange reports its leaving.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST05004" errorType="Multi-year check" ruleId="HIST05004">
        <p class="rule">UnreportChangeCorpStr may only be true when the unreported changes did not affect the ETR computation, the Top-up Tax computation or its allocation (GIR 1.3.3.a).</p>
        <p class="description">Multi-year check: with UnreportChangeCorpStr true, a CE changed since the previous year without an OwnershipChange is an error when the change affects the computations: a change of GlobeStatus, of ResCountryCode or of QIIR; a change of ownership of an entity that is a Low-Taxed Constituent Entity or an IIR parent entity in either year; a CE joining a jurisdiction with Top-up Tax or LTCEs that year.</p>
        <rule context="g:CorporateStructure[f:true(g:UnreportChangeCorpStr)]/g:CE[exists(f:tins(g:ID))][empty(g:OwnershipChange)][exists(f:previousYear(f:yearOf(.)))]">
            <let name="year" value="f:yearOf(.)"/>
            <let name="previousYear" value="f:previousYear($year)"/>
            <let name="tins" value="f:tins(g:ID)"/>
            <let name="previousCe" value="key('f:ceByTin', $tins, $previousYear)[1]"/>
            <let name="allocationAtStake" value="some $y in ($year, $previousYear) satisfies
                exists(key('f:ltceByTin', $tins, $y)) or exists(key('f:iirParentByTin', $tins, $y))"/>
            <let name="impacts" value="if (empty($previousCe)) then
                    'joined a jurisdiction with Top-up Tax'[some $c in current()/g:ID/g:ResCountryCode satisfies f:hasTopUpTax(normalize-space($c), $year)]
                else (
                    'GlobeStatus'[f:statuses(current()) ne f:statuses($previousCe)],
                    'ResCountryCode'[f:countries(current()) ne f:countries($previousCe)],
                    'QIIR'[exists(current()/g:QIIR) ne exists($previousCe/g:QIIR)],
                    'Ownership of an LTCE or IIR parent'[$allocationAtStake and f:ownership(current()) ne f:ownership($previousCe)])"/>
            <assert test="empty($impacts)">
                <value-of select="f:prefix('Multi-year check', 'CorporateStructure', 'HIST05004', (
                    concat('Year=', f:yearLabel($year)), concat('CE TIN=', string-join($tins, ','))
                ))"/> UnreportChangeCorpStr is true, but CE TIN '<value-of select="string-join(f:tins(g:ID), ', ')"/>' changed since <value-of select="f:yearLabel($previousYear)"/> in a way that affects the GloBE computations (<value-of select="string-join($impacts, ', ')"/>): the change must be reported as an OwnershipChange.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST05005" errorType="Multi-year warning" ruleId="HIST05005">
        <p class="rule">The status before an OwnershipChange matches the status reported the previous year; an entity joining the group was a Non-group Member before.</p>
        <p class="description">Multi-year warning: the PreGlobeStatus of the earliest OwnershipChange of a CE (GIR7xx, POPE/IPE/UPE aside) must match its GlobeStatus (GIR3xx) of the previous declaration; for a CE absent from the previous declaration, it must be Non-group Member (GIR721).</p>
        <rule context="g:CorporateStructure/g:CE[g:OwnershipChange][exists(f:tins(g:ID))][exists(f:previousYear(f:yearOf(.)))]">
            <let name="previousYear" value="f:previousYear(f:yearOf(.))"/>
            <let name="previousCe" value="key('f:ceByTin', f:tins(g:ID), $previousYear)[1]"/>
            <let name="firstChange" value="g:OwnershipChange[string(g:ChangeDate) = min(../g:OwnershipChange/g:ChangeDate ! string(.))][1]"/>
            <let name="preStatuses" value="string-join(sort(distinct-values($firstChange/g:PreGlobeStatus ! f:preStatusAsStatus(normalize-space(.)))), ',')"/>
            <assert test="if (empty($previousCe)) then $preStatuses = ('', 'GIR318') else ($preStatuses = '' or $preStatuses = f:statuses($previousCe))">
                <value-of select="f:prefix('Multi-year warning', 'CorporateStructure', 'HIST05005', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('CE TIN=', string-join(f:tins(g:ID), ','))
                ))"/> The PreGlobeStatus of CE TIN '<value-of select="string-join(f:tins(g:ID), ', ')"/>' (<value-of select="string-join($firstChange/g:PreGlobeStatus, ',')"/>) does not match <value-of select="if (empty($previousCe)) then 'a Non-group Member (GIR721), as it was not reported the previous year' else concat('its GlobeStatus in ', f:yearLabel($previousYear), ' (', f:statuses($previousCe), ')')"/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST05006" errorType="Multi-year warning" ruleId="HIST05006">
        <p class="rule">UnreportChangeCorpStr true while OwnershipChange entries are reported: both are consistent only if the reported changes affect the computations and the unreported ones do not (GIR 1.3.3.a).</p>
        <p class="description">Multi-year warning: a CorporateStructure with UnreportChangeCorpStr true that also reports OwnershipChange entries is to be reviewed.</p>
        <rule context="g:CorporateStructure[f:true(g:UnreportChangeCorpStr)]">
            <let name="cesWithChanges" value="g:CE[g:OwnershipChange]"/>
            <assert test="empty($cesWithChanges)">
                <value-of select="f:prefix('Multi-year warning', 'CorporateStructure', 'HIST05006', (
                    concat('Year=', f:yearLabel(f:yearOf(.)))
                ))"/> UnreportChangeCorpStr is true, but ownership changes are reported anyway for CE TIN <value-of select="string-join($cesWithChanges ! concat('''', string-join(g:ID/g:TIN ! normalize-space(.), ', '), ''''), ', ')"/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-HIST05007" errorType="Multi-year warning" ruleId="HIST05007">
        <p class="rule">A Constituent Entity keeps its name from one year to the next.</p>
        <p class="description">Multi-year warning: a CE matched by TIN with a CE of the previous declaration under another ID/Name is to be reviewed: a renaming, or a TIN reused for another entity.</p>
        <rule context="g:CorporateStructure/g:CE[exists(f:tins(g:ID))][exists(f:previousYear(f:yearOf(.)))]">
            <let name="previousYear" value="f:previousYear(f:yearOf(.))"/>
            <let name="previousCe" value="key('f:ceByTin', f:tins(g:ID), $previousYear)[1]"/>
            <assert test="empty($previousCe) or normalize-space(g:ID/g:Name) eq normalize-space($previousCe/g:ID/g:Name)">
                <value-of select="f:prefix('Multi-year warning', 'CorporateStructure', 'HIST05007', (
                    concat('Year=', f:yearLabel(f:yearOf(.))), concat('CE TIN=', string-join(f:tins(g:ID), ','))
                ))"/> CE TIN '<value-of select="string-join(f:tins(g:ID), ', ')"/>' is named '<value-of select="normalize-space(g:ID/g:Name)"/>', but '<value-of select="normalize-space($previousCe/g:ID/g:Name)"/>' in <value-of select="f:yearLabel($previousYear)"/>.
            </assert>
        </rule>
    </pattern>
</schema>
