<?xml version="1.0" encoding="UTF-8"?>
<schema xmlns="http://purl.oclc.org/dsdl/schematron"
        xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
        queryBinding="xslt3">
    <title>GIR Pillar 2 Coherence-Check Schematron Validation Rules</title>
    <ns prefix="g"   uri="urn:oecd:ties:globe:v2"/>
    <ns prefix="stf" uri="urn:oecd:ties:globestf:v5"/>
    <ns prefix="iso" uri="urn:oecd:ties:isoglobetypes:v1"/>
    <ns prefix="xs"  uri="http://www.w3.org/2001/XMLSchema"/>
    <ns prefix="f"   uri="urn:local:functions"/>

    <!-- Indexes for the cross-references: a per-node "//" scan over the whole file makes a rule quadratic. -->
    <xsl:key name="f:tinByValue"               match="g:TIN"        use="normalize-space(.)"/>
    <xsl:key name="f:docRefIdByValue"          match="stf:DocRefId" use="normalize-space(.)"/>
    <xsl:key name="f:summaryByJurisdiction"    match="g:Summary"    use="g:Jurisdiction/g:JurisdictionName"/>
    <xsl:key name="f:jurSectionByJurisdiction" match="g:JurisdictionSection" use="g:Jurisdiction"/>
    <xsl:key name="f:ltceByTin"                match="g:LowTaxJurisdiction/g:LTCE" use="g:TIN"/>
    <xsl:key name="f:ltceParentEntityByTin"    match="g:LowTaxJurisdiction/g:LTCE/g:IIR/g:ParentEntity" use="g:TIN"/>
    <xsl:key name="f:entityByTin"
             match="g:CorporateStructure/g:CE | g:CorporateStructure/g:UPE/g:OtherUPE | g:CorporateStructure/g:UPE/g:ExcludedUPE"
             use="g:ID/g:TIN"/>

    <let name="reportingYear" value="(for $rp in (//g:MessageSpec/g:ReportingPeriod)[. castable as xs:date][1] return year-from-date(xs:date($rp)), 2025)[1]"/>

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
        <xsl:sequence select="if (exists($node)) then number($node) else 0e0"/>
    </xsl:function>

    <xsl:function name="f:dsum" as="xs:double">
        <xsl:param name="nodes" as="node()*"/>
        <xsl:sequence select="xs:double(sum($nodes/number(.), 0e0))"/>
    </xsl:function>

    <xsl:function name="f:integersWithin1pct" as="xs:boolean">
        <xsl:param name="actual"   as="xs:double"/>
        <xsl:param name="expected" as="xs:double"/>
        <xsl:variable name="a" as="xs:double" select="round($actual)"/>
        <xsl:variable name="e" as="xs:double" select="round($expected)"/>
        <xsl:sequence select="abs($a - $e) &lt;= max((abs($e) * 1e-2, 1e0))"/>
    </xsl:function>

    <xsl:function name="f:percentagesWithin1pct" as="xs:boolean">
        <xsl:param name="actual"   as="xs:double"/>
        <xsl:param name="expected" as="xs:double"/>
        <xsl:variable name="a" as="xs:double" select="round($actual * 10000) div 10000"/>
        <xsl:variable name="e" as="xs:double" select="round($expected * 10000) div 10000"/>
        <xsl:sequence select="abs($a - $e) &lt;= max((abs($e) * 1e-2, 1e-4))"/>
    </xsl:function>

    <xsl:function name="f:dsumNet" as="xs:double">
        <xsl:param name="adjs" as="node()*"/>
        <xsl:sequence select="xs:double(sum(
            for $a in $adjs return f:n($a/g:Amount[1]) + f:n($a/g:Amount[2]),
            0e0
        ))"/>
    </xsl:function>

    <xsl:function name="f:ceCodeForOCCovered" as="xs:string?">
        <xsl:param name="ocCode" as="xs:string"/>
        <xsl:variable name="m" as="map(xs:string, xs:string)" select="
            map {
                'GIR2701': 'GIR2401', 'GIR2703': 'GIR2402', 'GIR2704': 'GIR2403',
                'GIR2705': 'GIR2404', 'GIR2706': 'GIR2405', 'GIR2707': 'GIR2406',
                'GIR2708': 'GIR2407', 'GIR2709': 'GIR2408', 'GIR2710': 'GIR2409',
                'GIR2711': 'GIR2410', 'GIR2712': 'GIR2411', 'GIR2713': 'GIR2412',
                'GIR2714': 'GIR2413', 'GIR2715': 'GIR2414', 'GIR2716': 'GIR2415',
                'GIR2717': 'GIR2416', 'GIR2718': 'GIR2417'
            }"/>
        <xsl:sequence select="$m($ocCode)"/>
    </xsl:function>
    <xsl:function name="f:ocCodeForCECovered" as="xs:string?">
        <xsl:param name="ceCode" as="xs:string"/>
        <xsl:variable name="m" as="map(xs:string, xs:string)" select="
            map {
                'GIR2401': 'GIR2701', 'GIR2402': 'GIR2703', 'GIR2403': 'GIR2704',
                'GIR2404': 'GIR2705', 'GIR2405': 'GIR2706', 'GIR2406': 'GIR2707',
                'GIR2407': 'GIR2708', 'GIR2408': 'GIR2709', 'GIR2409': 'GIR2710',
                'GIR2410': 'GIR2711', 'GIR2411': 'GIR2712', 'GIR2412': 'GIR2713',
                'GIR2413': 'GIR2714', 'GIR2414': 'GIR2715', 'GIR2415': 'GIR2716',
                'GIR2416': 'GIR2717', 'GIR2417': 'GIR2718'
            }"/>
        <xsl:sequence select="$m($ceCode)"/>
    </xsl:function>

    <xsl:function name="f:expectedRules" as="xs:string*">
        <xsl:param name="iso"  as="xs:string"/>
        <xsl:param name="year" as="xs:integer"/>
        <xsl:variable name="rules2024" as="map(xs:string, xs:string*)" select="
            map {
                'AU': ('GIR202','GIR204'),
                'AT': ('GIR202','GIR204'),
                'BE': ('GIR202','GIR204'),
                'BG': ('GIR202','GIR204'),
                'CA': ('GIR202','GIR204'),
                'HR': ('GIR202','GIR204'),
                'CZ': ('GIR202','GIR204'),
                'DK': ('GIR202','GIR204'),
                'FI': ('GIR202','GIR204'),
                'FR': ('GIR202','GIR204'),
                'DE': ('GIR202','GIR204'),
                'GR': ('GIR202','GIR204'),
                'HU': ('GIR202','GIR204'),
                'IE': ('GIR202','GIR204'),
                'IT': ('GIR202','GIR204'),
                'LI': ('GIR202','GIR204'),
                'LU': ('GIR202','GIR204'),
                'MK': ('GIR202','GIR204'),
                'NL': ('GIR202','GIR204'),
                'NO': ('GIR202','GIR204'),
                'PT': ('GIR202','GIR204'),
                'RO': ('GIR202','GIR204'),
                'SI': ('GIR202','GIR204'),
                'ZA': ('GIR202','GIR204'),
                'ES': ('GIR202','GIR204'),
                'SE': ('GIR202','GIR204'),
                'TR': ('GIR202','GIR204'),
                'GB': ('GIR202','GIR204'),
                'VN': ('GIR202','GIR204'),
                'BB': 'GIR204',
                'GI': 'GIR204',
                'SK': 'GIR204',
                'CH': 'GIR204',
                'CY': 'GIR202',
                'JP': 'GIR202',
                'KR': 'GIR202'
            }"/>
        <xsl:variable name="rules2025" as="map(xs:string, xs:string*)" select="
            map {
                'AU': ('GIR202','GIR203','GIR204'),
                'AT': ('GIR202','GIR203','GIR204'),
                'BE': ('GIR202','GIR203','GIR204'),
                'BG': ('GIR202','GIR203','GIR204'),
                'HR': ('GIR202','GIR203','GIR204'),
                'CY': ('GIR202','GIR203','GIR204'),
                'CZ': ('GIR202','GIR203','GIR204'),
                'DK': ('GIR202','GIR203','GIR204'),
                'FI': ('GIR202','GIR203','GIR204'),
                'FR': ('GIR202','GIR203','GIR204'),
                'DE': ('GIR202','GIR203','GIR204'),
                'GR': ('GIR202','GIR203','GIR204'),
                'HU': ('GIR202','GIR203','GIR204'),
                'IE': ('GIR202','GIR203','GIR204'),
                'IT': ('GIR202','GIR203','GIR204'),
                'LU': ('GIR202','GIR203','GIR204'),
                'MK': ('GIR202','GIR203','GIR204'),
                'NL': ('GIR202','GIR203','GIR204'),
                'NO': ('GIR202','GIR203','GIR204'),
                'PL': ('GIR202','GIR203','GIR204'),
                'PT': ('GIR202','GIR203','GIR204'),
                'RO': ('GIR202','GIR203','GIR204'),
                'SI': ('GIR202','GIR203','GIR204'),
                'ES': ('GIR202','GIR203','GIR204'),
                'SE': ('GIR202','GIR203','GIR204'),
                'TH': ('GIR202','GIR203','GIR204'),
                'TR': ('GIR202','GIR203','GIR204'),
                'GB': ('GIR202','GIR203','GIR204'),
                'CA': ('GIR202','GIR204'),
                'GI': ('GIR202','GIR204'),
                'GG': ('GIR202','GIR204'),
                'HK': ('GIR202','GIR204'),
                'ID': ('GIR202','GIR204'),
                'IM': ('GIR202','GIR204'),
                'LI': ('GIR202','GIR204'),
                'MY': ('GIR202','GIR204'),
                'QA': ('GIR202','GIR204'),
                'SG': ('GIR202','GIR204'),
                'ZA': ('GIR202','GIR204'),
                'CH': ('GIR202','GIR204'),
                'VN': ('GIR202','GIR204'),
                'BH': 'GIR204',
                'BB': 'GIR204',
                'BR': 'GIR204',
                'KE': 'GIR204',
                'AE': 'GIR204',
                'SK': 'GIR204',
                'BS': 'GIR204',
                'KW': 'GIR204',
                'OM': 'GIR204',
                'JP': 'GIR202',
                'JE': 'GIR202',
                'KR': ('GIR202','GIR203'),
                'NZ': ('GIR202','GIR203')
            }"/>
        <xsl:variable name="table" as="map(xs:string, xs:string*)" select="if ($year ge 2025) then $rules2025 else $rules2024"/>
        <xsl:sequence select="let $r := $table($iso) return if (exists($r)) then $r else 'GIR205'"/>
    </xsl:function>

    <pattern id="rule-ALGO00001" errorType="Coherence check" ruleId="ALGO00001">
        <p class="rule">Each OverallComputation aggregate must equal the sum of its CEComputation siblings, within 1 % margin.</p>
        <p class="description">Coherence check: for every OverallComputation value that the OECD GIR User Guide describes as the aggregate of all CEs of the subgroup (FANIL, AdjustedFANIL, NetGlobeIncome/Total, NetGlobeIncome/Adjustments per AdjustmentItem, NetGlobeIncome/IntShippingIncome/TotalIntShipIncome, NetGlobeIncome/IntShippingIncome/TotalQualifiedAncIncome, IncomeTaxExpense, AdjustedCoveredTax/AggregrateCurrentTax, AdjustedCoveredTax/Total (plus the OverallComputation-only AdjustedCoveredTax/Adjustments items GIR2702, GIR2719 and GIR2720, which have no CEComputation counterpart), AdjustedCoveredTax/Adjustments per AdjustmentItem, AdjustedCoveredTax/DeferTaxAdjustAmt/BefRecastAdjust, AdjustedCoveredTax/DeferTaxAdjustAmt/Recast/Lower, AdjustedCoveredTax/DeferTaxAdjustAmt/Recast/Higher, AdjustedCoveredTax/DeferTaxAdjustAmt/Total, and AdjustedCoveredTax/DeferTaxAdjustAmt/Adjustments per AdjustmentItem), the sum of the corresponding CEComputation values must equal the Overall value within a 1 % margin. SubstanceExclusion, ETRRate, TopUpTaxPercentage, ExcessProfits and the IntShippingIncome cap subtotals (FiftyPercentCap, ExcessOfCap) are jurisdiction-level computations and are not summed from CEs. In addition to these cross-CE aggregations, one vertical buildup is checked within each CEComputation: AdjustedCoveredTax/Total must equal AdjustedIncomeTax/Total plus the net sum of AdjustedCoveredTax/Adjustments. This is checked only when both AdjustedCoveredTax/Total and AdjustedIncomeTax/Total are present. The OverallComputation-to-CE aggregation checks are skipped whenever the subgroup elects simplified reporting (ETR/Election/SimplifiedReporting true), and also when it has no CEComputation filled and an OverallComputation/TopUpTax of 0, because such a subgroup is eligible for simplified reporting and is allowed not to fill CEComputations (see ALGO00021).</p>
        <rule context="g:ETRComputation/g:OverallComputation[(../g:CEComputation or not(number(g:TopUpTax) = 0)) and not(ancestor::g:ETR/g:Election/g:SimplifiedReporting[normalize-space(.) = ('true','1')])]">
            <let name="ces"  value="../g:CEComputation"/>
            <let name="jur"  value="string(ancestor::g:JurisdictionSection/g:Jurisdiction)"/>
            <let name="ids"  value="(
                concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                concat('Jurisdiction=', $jur)
            )"/>
            <assert test="not(g:FANIL) or f:integersWithin1pct(f:n(g:FANIL), f:dsum($ces/g:AdjustedFANIL/g:FANIL))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/FANIL (<value-of select="g:FANIL"/>) does not match the sum of CEComputation/AdjustedFANIL/FANIL (<value-of select="f:dsum($ces/g:AdjustedFANIL/g:FANIL)"/>).
            </assert>
            <assert test="not(g:AdjustedFANIL) or f:integersWithin1pct(f:n(g:AdjustedFANIL), f:dsum($ces/g:AdjustedFANIL/g:Total))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/AdjustedFANIL (<value-of select="g:AdjustedFANIL"/>) does not match the sum of CEComputation/AdjustedFANIL/Total (<value-of select="f:dsum($ces/g:AdjustedFANIL/g:Total)"/>).
            </assert>
            <assert test="not(g:NetGlobeIncome/g:Total) or f:integersWithin1pct(f:n(g:NetGlobeIncome/g:Total), f:dsum($ces/g:NetGlobeIncome/g:Total))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/NetGlobeIncome/Total (<value-of select="g:NetGlobeIncome/g:Total"/>) does not match the sum of CEComputation/NetGlobeIncome/Total (<value-of select="f:dsum($ces/g:NetGlobeIncome/g:Total)"/>).
            </assert>
            <assert test="not(g:NetGlobeIncome/g:IntShippingIncome/g:TotalIntShipIncome) or f:integersWithin1pct(f:n(g:NetGlobeIncome/g:IntShippingIncome/g:TotalIntShipIncome), f:dsum($ces/g:NetGlobeIncome/g:IntShippingIncome/g:InternationalShipIncome))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/NetGlobeIncome/IntShippingIncome/TotalIntShipIncome (<value-of select="g:NetGlobeIncome/g:IntShippingIncome/g:TotalIntShipIncome"/>) does not match the sum of CEComputation/NetGlobeIncome/IntShippingIncome/InternationalShipIncome (<value-of select="f:dsum($ces/g:NetGlobeIncome/g:IntShippingIncome/g:InternationalShipIncome)"/>).
            </assert>
            <assert test="not(g:NetGlobeIncome/g:IntShippingIncome/g:TotalQualifiedAncIncome) or f:integersWithin1pct(f:n(g:NetGlobeIncome/g:IntShippingIncome/g:TotalQualifiedAncIncome), f:dsum($ces/g:NetGlobeIncome/g:IntShippingIncome/g:QualifiedAncShipIncome))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/NetGlobeIncome/IntShippingIncome/TotalQualifiedAncIncome (<value-of select="g:NetGlobeIncome/g:IntShippingIncome/g:TotalQualifiedAncIncome"/>) does not match the sum of CEComputation/NetGlobeIncome/IntShippingIncome/QualifiedAncShipIncome (<value-of select="f:dsum($ces/g:NetGlobeIncome/g:IntShippingIncome/g:QualifiedAncShipIncome)"/>).
            </assert>
            <assert test="not(g:IncomeTaxExpense) or f:integersWithin1pct(f:n(g:IncomeTaxExpense), f:dsum($ces/g:AdjustedIncomeTax/g:Total))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/IncomeTaxExpense (<value-of select="g:IncomeTaxExpense"/>) does not match the sum of CEComputation/AdjustedIncomeTax/Total (<value-of select="f:dsum($ces/g:AdjustedIncomeTax/g:Total)"/>).
            </assert>
            <assert test="not(g:AdjustedCoveredTax/g:AggregrateCurrentTax) or f:integersWithin1pct(f:n(g:AdjustedCoveredTax/g:AggregrateCurrentTax), f:dsum($ces/g:AdjustedIncomeTax/g:Total))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/AdjustedCoveredTax/AggregrateCurrentTax (<value-of select="g:AdjustedCoveredTax/g:AggregrateCurrentTax"/>) does not match the sum of CEComputation/AdjustedIncomeTax/Total (<value-of select="f:dsum($ces/g:AdjustedIncomeTax/g:Total)"/>).
            </assert>
            <assert test="not(g:AdjustedCoveredTax/g:Total) or f:integersWithin1pct(f:n(g:AdjustedCoveredTax/g:Total), f:dsum($ces/g:AdjustedCoveredTax/g:Total) + f:dsum(g:AdjustedCoveredTax/g:Adjustments[g:AdjustmentItem = ('GIR2702','GIR2719','GIR2720')]/g:Amount))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/AdjustedCoveredTax/Total (<value-of select="g:AdjustedCoveredTax/g:Total"/>) does not match the sum of CEComputation/AdjustedCoveredTax/Total (<value-of select="f:dsum($ces/g:AdjustedCoveredTax/g:Total)"/>) plus OverallComputation/AdjustedCoveredTax/Adjustments for GIR2702, GIR2719, GIR2720 (<value-of select="f:dsum(g:AdjustedCoveredTax/g:Adjustments[g:AdjustmentItem = ('GIR2702','GIR2719','GIR2720')]/g:Amount)"/>).
            </assert>
            <assert test="not(g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:BefRecastAdjust) or f:integersWithin1pct(f:n(g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:BefRecastAdjust), f:dsum($ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:DeferTaxExpense))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/AdjustedCoveredTax/DeferTaxAdjustAmt/BefRecastAdjust (<value-of select="g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:BefRecastAdjust"/>) does not match the sum of CEComputation/AdjustedCoveredTax/DeferTaxAdjustAmt/DeferTaxExpense (<value-of select="f:dsum($ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:DeferTaxExpense)"/>).
            </assert>
            <assert test="not(g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Recast/g:Lower) or f:integersWithin1pct(f:n(g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Recast/g:Lower), f:dsum($ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment/g:Recast/g:Lower))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/AdjustedCoveredTax/DeferTaxAdjustAmt/Recast/Lower (<value-of select="g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Recast/g:Lower"/>) does not match the sum of CEComputation/AdjustedCoveredTax/DeferTaxAdjustAmt/Adjustment/Recast/Lower (<value-of select="f:dsum($ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment/g:Recast/g:Lower)"/>).
            </assert>
            <assert test="not(g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Recast/g:Higher) or f:integersWithin1pct(f:n(g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Recast/g:Higher), f:dsum($ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment/g:Recast/g:Higher))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/AdjustedCoveredTax/DeferTaxAdjustAmt/Recast/Higher (<value-of select="g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Recast/g:Higher"/>) does not match the sum of CEComputation/AdjustedCoveredTax/DeferTaxAdjustAmt/Adjustment/Recast/Higher (<value-of select="f:dsum($ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment/g:Recast/g:Higher)"/>).
            </assert>
            <assert test="not(g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Total) or f:integersWithin1pct(f:n(g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Total), f:dsum($ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Total))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> OverallComputation/AdjustedCoveredTax/DeferTaxAdjustAmt/Total (<value-of select="g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Total"/>) does not match the sum of CEComputation/AdjustedCoveredTax/DeferTaxAdjustAmt/Total (<value-of select="f:dsum($ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Total)"/>).
            </assert>
            <assert test="every $item in distinct-values((
                              g:NetGlobeIncome/g:Adjustments/g:AdjustmentItem,
                              $ces/g:NetGlobeIncome/g:Adjustments/g:AdjustmentItem)) satisfies
                          f:integersWithin1pct(
                              f:dsum(g:NetGlobeIncome/g:Adjustments[g:AdjustmentItem = $item]/g:Amount),
                              f:dsumNet($ces/g:NetGlobeIncome/g:Adjustments[g:AdjustmentItem = $item]))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> NetGlobeIncome/Adjustments mismatch by AdjustmentItem: <value-of select="string-join(
                    for $item in distinct-values((
                            g:NetGlobeIncome/g:Adjustments/g:AdjustmentItem,
                            $ces/g:NetGlobeIncome/g:Adjustments/g:AdjustmentItem))
                    return if (not(f:integersWithin1pct(
                            f:dsum(g:NetGlobeIncome/g:Adjustments[g:AdjustmentItem = $item]/g:Amount),
                            f:dsumNet($ces/g:NetGlobeIncome/g:Adjustments[g:AdjustmentItem = $item]))))
                       then concat($item, ' (OC=', f:dsum(g:NetGlobeIncome/g:Adjustments[g:AdjustmentItem = $item]/g:Amount),
                                   ', ΣCE(add+red)=', f:dsumNet($ces/g:NetGlobeIncome/g:Adjustments[g:AdjustmentItem = $item]), ')')
                       else (), '; ')"/>.
            </assert>

            <assert test="every $ocItem in distinct-values((
                              g:AdjustedCoveredTax/g:Adjustments/g:AdjustmentItem[f:ceCodeForOCCovered(.)],
                              for $c in distinct-values($ces/g:AdjustedCoveredTax/g:Adjustments/g:AdjustmentItem)
                                  return f:ocCodeForCECovered($c))) satisfies
                          f:integersWithin1pct(
                              f:dsum(g:AdjustedCoveredTax/g:Adjustments[g:AdjustmentItem = $ocItem]/g:Amount),
                              f:dsumNet($ces/g:AdjustedCoveredTax/g:Adjustments[g:AdjustmentItem = f:ceCodeForOCCovered($ocItem)]))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> AdjustedCoveredTax/Adjustments mismatch by AdjustmentItem: <value-of select="string-join(
                    for $ocItem in distinct-values((
                            g:AdjustedCoveredTax/g:Adjustments/g:AdjustmentItem[f:ceCodeForOCCovered(.)],
                            for $c in distinct-values($ces/g:AdjustedCoveredTax/g:Adjustments/g:AdjustmentItem)
                                return f:ocCodeForCECovered($c)))
                    return if (not(f:integersWithin1pct(
                            f:dsum(g:AdjustedCoveredTax/g:Adjustments[g:AdjustmentItem = $ocItem]/g:Amount),
                            f:dsumNet($ces/g:AdjustedCoveredTax/g:Adjustments[g:AdjustmentItem = f:ceCodeForOCCovered($ocItem)]))))
                       then concat($ocItem, '↔', f:ceCodeForOCCovered($ocItem),
                                   ' (OC=', f:dsum(g:AdjustedCoveredTax/g:Adjustments[g:AdjustmentItem = $ocItem]/g:Amount),
                                   ', ΣCE(add+red)=', f:dsumNet($ces/g:AdjustedCoveredTax/g:Adjustments[g:AdjustmentItem = f:ceCodeForOCCovered($ocItem)]), ')')
                       else (), '; ')"/>.
            </assert>

            <assert test="every $item in distinct-values((
                              g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustments/g:AdjustmentItem,
                              $ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment/g:AdjustmentItem)) satisfies
                          f:integersWithin1pct(
                              f:dsum(g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustments[g:AdjustmentItem = $item]/g:Amount),
                              f:dsumNet($ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment[g:AdjustmentItem = $item]))">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00001', $ids)"/> AdjustedCoveredTax/DeferTaxAdjustAmt/Adjustments mismatch by AdjustmentItem: <value-of select="string-join(
                    for $item in distinct-values((
                            g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustments/g:AdjustmentItem,
                            $ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment/g:AdjustmentItem))
                    return if (not(f:integersWithin1pct(
                            f:dsum(g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustments[g:AdjustmentItem = $item]/g:Amount),
                            f:dsumNet($ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment[g:AdjustmentItem = $item]))))
                       then concat($item, ' (OC=', f:dsum(g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustments[g:AdjustmentItem = $item]/g:Amount),
                                   ', ΣCE(add+red)=', f:dsumNet($ces/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment[g:AdjustmentItem = $item]), ')')
                       else (), '; ')"/>.
            </assert>
        </rule>
        <rule context="g:ETRComputation/g:CEComputation[g:AdjustedCoveredTax/g:Total][g:AdjustedIncomeTax/g:Total]">
            <let name="jur" value="string(ancestor::g:JurisdictionSection/g:Jurisdiction)"/>
            <let name="ids" value="(
                concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                concat('Jurisdiction=', $jur),
                concat('CE TIN=', g:TIN)
            )"/>
            <let name="base"      value="f:n(g:AdjustedIncomeTax/g:Total)"/>
            <let name="adjSum"    value="f:dsumNet(g:AdjustedCoveredTax/g:Adjustments)"/>
            <let name="expected"  value="$base + $adjSum"/>
            <let name="incomeTax" value="f:n(g:AdjustedIncomeTax/g:IncomeTax)"/>
            <let name="crossAlloc" value="f:dsum(g:AdjustedIncomeTax/g:CrossAllocation/g:Additions) + f:dsum(g:AdjustedIncomeTax/g:CrossAllocation/g:Reductions)"/>
            <assert test="f:integersWithin1pct(f:n(g:AdjustedCoveredTax/g:Total), $expected)">
                <value-of select="f:prefix('Coherence check', 'CEComputation', 'ALGO00001', $ids)"/> CEComputation/AdjustedCoveredTax/Total (<value-of select="g:AdjustedCoveredTax/g:Total"/>) does not match AdjustedIncomeTax/Total (<value-of select="$base"/>) plus the net sum of AdjustedCoveredTax/Adjustments (<value-of select="$adjSum"/>).
            </assert>
            <assert test="f:integersWithin1pct($base, $incomeTax + $crossAlloc)">
                <value-of select="f:prefix('Coherence check', 'CEComputation', 'ALGO00001', $ids)"/> CEComputation/AdjustedIncomeTax/Total (<value-of select="$base"/>) does not match AdjustedIncomeTax/IncomeTax (<value-of select="$incomeTax"/>) plus the net sum of AdjustedIncomeTax/CrossAllocation Additions and Reductions (<value-of select="$crossAlloc"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00002" errorType="Coherence check" ruleId="ALGO00002">
        <p class="rule">For each CE the sum of Ownership/OwnershipPercentage values must equal 1, allowing the hors-groupe share to be declared explicitly (GIR806).</p>
        <p class="description">Coherence check: the OwnershipPercentage values of a constituent entity (including any non-group / hors-groupe entries with OwnershipType = GIR806) must add up to 1 within a 1 % margin.</p>
        <rule context="g:CorporateStructure/g:CE[g:Ownership]">
            <let name="tin" value="g:ID/g:TIN"/>
            <let name="sum" value="f:dsum(g:Ownership/g:OwnershipPercentage)"/>
            <assert test="f:percentagesWithin1pct($sum, 1)">
                <value-of select="f:prefix('Coherence check', 'CorporateStructure', 'ALGO00002', (
                    concat('CE TIN=', string-join($tin, ',')),
                    concat('Sum=', $sum)
                ))"/> The sum of Ownership/OwnershipPercentage of CE '<value-of select="string-join($tin, ',')"/>' is <value-of select="$sum"/>, expected 1.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00003" errorType="Coherence check" ruleId="ALGO00003">
        <p class="rule">A constituent entity that is itself a parent (listed as an owner of another CE) and applies the IIR (declares Rules GIR201 or GIR202) must carry a QIIR element.</p>
        <p class="description">Coherence check: when a CE TIN appears in another CE's Ownership/TIN, the parent CE is an intermediate parent and must carry a QIIR element. The requirement only applies to CEs that apply the Income Inclusion Rule, i.e. whose ID/Rules includes GIR201 or GIR202. A CE that declares neither GIR201 nor GIR202 is excluded.</p>
        <rule context="g:CorporateStructure/g:CE">
            <let name="tin"      value="g:ID/g:TIN"/>
            <let name="isParent" value="exists(ancestor::g:CorporateStructure/g:CE/g:Ownership/g:TIN[. = $tin])"/>
            <let name="hasIIR"   value="exists(g:ID/g:Rules[. = ('GIR201','GIR202')])"/>
            <assert test="not($isParent) or not($hasIIR) or exists(g:QIIR)">
                <value-of select="f:prefix('Coherence check', 'CorporateStructure', 'ALGO00003', (
                    concat('CE TIN=', string-join($tin, ','))
                ))"/> CE '<value-of select="string-join($tin, ',')"/>' is referenced as an owner of another CE but does not carry a QIIR element.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00004" errorType="Coherence check" ruleId="ALGO00004">
        <p class="rule">A constituent entity referenced as a ParentEntity within LowTaxJurisdiction/LTCE/IIR must carry a QIIR element.</p>
        <p class="description">Coherence check: when a CE TIN appears in LowTaxJurisdiction/LTCE/IIR/ParentEntity/TIN, that CE acts as a top-up-tax-bearing parent and must carry a QIIR element.</p>
        <rule context="g:CorporateStructure/g:CE">
            <let name="tin" value="g:ID/g:TIN"/>
            <let name="referenced" value="exists(key('f:ltceParentEntityByTin', $tin))"/>
            <assert test="not($referenced) or exists(g:QIIR)">
                <value-of select="f:prefix('Coherence check', 'CorporateStructure', 'ALGO00004', (
                    concat('CE TIN=', string-join($tin, ','))
                ))"/> CE '<value-of select="string-join($tin, ',')"/>' is referenced as an LTCE/IIR/ParentEntity but does not carry a QIIR element.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00005" errorType="Coherence check" ruleId="ALGO00005">
        <p class="rule">LowTaxJurisdiction/TopUpTaxAmount must equal the sum of LTCE IIR top-up tax allocations plus the UTPR total top-up tax, within 1 % margin.</p>
        <p class="description">Coherence check: TopUpTaxAmount = Σ LTCE/IIR/ParentEntity/TopUpTax + UTPR/UTPRCalculation/TotalUTPRTopUpTax, within 1 % margin.</p>
        <rule context="g:LowTaxJurisdiction">
            <let name="jur"     value="string(ancestor::g:JurisdictionSection/g:Jurisdiction)"/>
            <let name="ltceSum" value="f:dsum(g:LTCE/g:IIR/g:ParentEntity/g:TopUpTax)"/>
            <let name="utprSum" value="f:n(g:UTPR/g:UTPRCalculation/g:TotalUTPRTopUpTax)"/>
            <let name="expected" value="$ltceSum + $utprSum"/>
            <assert test="f:integersWithin1pct(f:n(g:TopUpTaxAmount), $expected)">
                <value-of select="f:prefix('Coherence check', 'LowTaxJurisdiction', 'ALGO00005', (
                    concat('Jurisdiction=', $jur),
                    concat('TopUpTaxAmount=', g:TopUpTaxAmount),
                    concat('LTCE sum=', $ltceSum),
                    concat('UTPR=', $utprSum)
                ))"/> LowTaxJurisdiction/TopUpTaxAmount (<value-of select="g:TopUpTaxAmount"/>) does not equal Σ LTCE/IIR/ParentEntity/TopUpTax (<value-of select="$ltceSum"/>) + UTPR TotalUTPRTopUpTax (<value-of select="$utprSum"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00006" errorType="Coherence check" ruleId="ALGO00006">
        <p class="rule">A CE carrying a QIIR but with no top-up tax allocated in LTCE/IIR/ParentEntity, while at least one of its child CEs has a positive LTCE/IIR/TopUpTax, must declare a QIIR/Exception.</p>
        <p class="description">Coherence check: when a CE carries a QIIR, has no positive TopUpTax in any LTCE/IIR/ParentEntity referencing it, and at least one CE it owns has a positive TopUpTax in LTCE/IIR, then the QIIR must contain an Exception (Art. 2.1.3 or Art. 2.1.5) justifying the non-allocation.</p>
        <rule context="g:CorporateStructure/g:CE[g:QIIR]">
            <let name="tin" value="g:ID/g:TIN"/>
            <let name="hasParentTopUpTax" value="
                exists(key('f:ltceParentEntityByTin', $tin)[number(g:TopUpTax) &gt; 0])"/>
            <let name="childTins" value="
                ancestor::g:CorporateStructure/g:CE[g:Ownership/g:TIN = $tin]/g:ID/g:TIN"/>
            <let name="childHasTopUpTax" value="
                exists(key('f:ltceByTin', $childTins)/g:IIR[number(g:TopUpTax) &gt; 0])"/>
            <assert test="$hasParentTopUpTax or not($childHasTopUpTax) or exists(g:QIIR/g:Exception)">
                <value-of select="f:prefix('Coherence check', 'CorporateStructure', 'ALGO00006', (
                    concat('CE TIN=', string-join($tin, ','))
                ))"/> CE '<value-of select="string-join($tin, ',')"/>' carries a QIIR but has no positive TopUpTax allocated in LTCE/IIR/ParentEntity while at least one of its children has a positive LTCE/IIR/TopUpTax. A QIIR/Exception (Art. 2.1.3 or Art. 2.1.5) must be declared.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00007" errorType="Coherence check" ruleId="ALGO00007">
        <p class="rule">A jurisdiction must declare LTCE entries iff at least one of its subgroups has a positive top-up tax.</p>
        <p class="description">Coherence check: if every subgroup of a jurisdiction has a TopUpTax of 0 then no LTCE may be declared. Conversely, if any subgroup has a positive TopUpTax then at least one LTCE must be declared.</p>
        <rule context="g:JurisdictionSection">
            <let name="jur" value="string(g:Jurisdiction)"/>
            <let name="anySubgroupTopUpTax" value="
                exists(g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation[number(g:TopUpTax) &gt; 0])"/>
            <let name="hasLTCE" value="exists(g:LowTaxJurisdiction/g:LTCE)"/>
            <assert test="$anySubgroupTopUpTax or not($hasLTCE)">
                <value-of select="f:prefix('Coherence check', 'JurisdictionSection', 'ALGO00007', (
                    concat('Jurisdiction=', $jur)
                ))"/> Jurisdiction '<value-of select="$jur"/>' declares LTCE entries while no subgroup has a positive OverallComputation/TopUpTax.
            </assert>
            <assert test="not($anySubgroupTopUpTax) or $hasLTCE">
                <value-of select="f:prefix('Coherence check', 'JurisdictionSection', 'ALGO00007', (
                    concat('Jurisdiction=', $jur)
                ))"/> Jurisdiction '<value-of select="$jur"/>' has at least one subgroup with a positive OverallComputation/TopUpTax but no LTCE is declared.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00008" errorType="Coherence check" ruleId="ALGO00008">
        <p class="rule">Each LTCE/IIR/TopUpTax must equal the matched subgroup TopUpTax pro-rated by the LTCE share of NetGlobeIncome, within 1 % margin (skipped when the matched subgroup NetGlobeIncome is 0). The subgroup is the one whose ETRComputation contains at least one CEComputation with the LTCE TIN.</p>
        <p class="description">Coherence check: LTCE/IIR/TopUpTax = (subgroup OverallComputation/TopUpTax) × (LTCE/IIR/NetGlobeIncome ÷ subgroup OverallComputation/NetGlobeIncome/Total), where the subgroup is selected by joining the LTCE/TIN to the JurisdictionSection: the ETRComputation that has at least one CEComputation with that TIN. The check is skipped when the matched subgroup NetGlobeIncome is 0.</p>
        <rule context="g:LowTaxJurisdiction/g:LTCE/g:IIR[g:NetGlobeIncome]">
            <let name="ltceTin"         value="string(ancestor::g:LTCE/g:TIN)"/>
            <let name="subgroupOverall" value="ancestor::g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation[g:CEComputation/g:TIN = $ltceTin]/g:OverallComputation"/>
            <let name="subgroupNGI"     value="f:dsum($subgroupOverall/g:NetGlobeIncome/g:Total)"/>
            <let name="subgroupTopUpTax" value="f:dsum($subgroupOverall/g:TopUpTax)"/>
            <let name="expected" value="if ($subgroupNGI = 0) then 0 else $subgroupTopUpTax * f:n(g:NetGlobeIncome) div $subgroupNGI"/>
            <assert test="$subgroupNGI = 0 or f:integersWithin1pct(f:n(g:TopUpTax), $expected)">
                <value-of select="f:prefix('Coherence check', 'LowTaxJurisdiction', 'ALGO00008', (
                    concat('Jurisdiction=', ancestor::g:JurisdictionSection/g:Jurisdiction),
                    concat('LTCE TIN=', $ltceTin),
                    concat('TopUpTax=', g:TopUpTax),
                    concat('Expected=', $expected)
                ))"/> LTCE/IIR/TopUpTax (<value-of select="g:TopUpTax"/>) does not equal matched subgroup TopUpTax × LTCE NetGlobeIncome share (expected <value-of select="$expected"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00009" errorType="Coherence check" ruleId="ALGO00009">
        <p class="rule">Subgroups must match between the JurisdictionSection ETR computations and the Summary, joined by subgroup TIN and jurisdiction (checked both ways).</p>
        <p class="description">Coherence check: for every JurisdictionSection/GLoBETax/ETR/SubGroup/TIN the combination (subgroup TIN, JurisdictionSection/Jurisdiction) must exist in a Summary as (Summary/Jurisdiction/Subgroup/TIN, Summary/Jurisdiction/JurisdictionName), and conversely every Summary/Jurisdiction/Subgroup/TIN must exist as a JurisdictionSection/GLoBETax/ETR/SubGroup/TIN for the same jurisdiction. All subgroup TIN values are checked, including empty/NOTIN.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:SubGroup/g:TIN">
            <let name="tin" value="normalize-space(.)"/>
            <let name="jur" value="string(ancestor::g:JurisdictionSection/g:Jurisdiction)"/>
            <assert test="exists(key('f:summaryByJurisdiction', $jur)
                                            /g:Jurisdiction/g:Subgroup[normalize-space(g:TIN) = $tin])">
                <value-of select="f:prefix('Coherence check', 'JurisdictionSection', 'ALGO00009', (
                    concat('Jurisdiction=', $jur),
                    concat('SubGroup TIN=', $tin)
                ))"/> ETR subgroup '<value-of select="$tin"/>' computed in JurisdictionSection '<value-of select="$jur"/>' is not declared in any Summary for that jurisdiction.
            </assert>
        </rule>
        <rule context="g:Summary/g:Jurisdiction/g:Subgroup/g:TIN">
            <let name="tin" value="normalize-space(.)"/>
            <let name="jur" value="string(ancestor::g:Summary/g:Jurisdiction/g:JurisdictionName)"/>
            <assert test="exists(key('f:jurSectionByJurisdiction', $jur)
                                            /g:GLoBETax/g:ETR/g:SubGroup[normalize-space(g:TIN) = $tin])">
                <value-of select="f:prefix('Coherence check', 'Summary', 'ALGO00009', (
                    concat('Jurisdiction=', $jur),
                    concat('SubGroup TIN=', $tin)
                ))"/> Subgroup '<value-of select="$tin"/>' declared in Summary for jurisdiction '<value-of select="$jur"/>' has no matching ETR subgroup in the JurisdictionSection.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00010" errorType="Coherence check" ruleId="ALGO00010">
        <p class="rule">A jurisdiction in which any CE is resident must have both a Summary and a JurisdictionSection.</p>
        <p class="description">Coherence check: for each distinct ResCountryCode declared on a CE (CorporateStructure/CE/ID/ResCountryCode), the declaration must contain a Summary for that jurisdiction (Jurisdiction/JurisdictionName) and a JurisdictionSection for that jurisdiction.</p>
        <rule context="g:CorporateStructure/g:CE/g:ID/g:ResCountryCode">
            <let name="jur" value="string(.)"/>
            <assert test="exists(key('f:summaryByJurisdiction', $jur))">
                <value-of select="f:prefix('Coherence check', 'CorporateStructure', 'ALGO00010', (
                    concat('CE TIN=', ../g:TIN),
                    concat('ResCountryCode=', $jur)
                ))"/> CE '<value-of select="../g:TIN"/>' is resident in '<value-of select="$jur"/>' but no Summary exists for that jurisdiction.
            </assert>
            <assert test="exists(key('f:jurSectionByJurisdiction', $jur))">
                <value-of select="f:prefix('Coherence check', 'CorporateStructure', 'ALGO00010', (
                    concat('CE TIN=', ../g:TIN),
                    concat('ResCountryCode=', $jur)
                ))"/> CE '<value-of select="../g:TIN"/>' is resident in '<value-of select="$jur"/>' but no JurisdictionSection exists for that jurisdiction.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00011" errorType="Coherence check" ruleId="ALGO00011">
        <p class="rule">A UPE must not also be declared as a constituent entity (CE).</p>
        <p class="description">Coherence check: a TIN declared as a UPE (OtherUPE/ID/TIN or ExcludedUPE/ID/TIN) must not also appear in CorporateStructure/CE/ID/TIN.</p>
        <rule context="g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:TIN
                     | g:CorporateStructure/g:UPE/g:ExcludedUPE/g:ID/g:TIN">
            <assert test="not(ancestor::g:CorporateStructure/g:CE/g:ID/g:TIN = current())">
                <value-of select="f:prefix('Coherence check', 'CorporateStructure', 'ALGO00011', (
                    concat('UPE TIN=', .)
                ))"/> UPE TIN '<value-of select="."/>' is also declared as a CE.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00012" errorType="Coherence check" ruleId="ALGO00012">
        <p class="rule">A constituent entity must have at least one in-group owner with a positive OwnershipPercentage — hors-groupe (GIR806) cannot be the only owner with a positive share, unless an in-group owner held a positive share before an ownership change.</p>
        <p class="description">Coherence check: at least one CorporateStructure/CE/Ownership entry with an OwnershipType other than GIR806 (i.e. in-group: GIR801..GIR805) must declare a positive OwnershipPercentage. The check is also satisfied when a prior in-group owner is recorded — i.e. an OwnershipChange/PreOwnership entry with an OwnershipType other than GIR806 and a positive PreOwnershipPercentage — which covers entities that left the group during the period. Phrased this way to avoid floating-point precision issues from summing percentages.</p>
        <rule context="g:CorporateStructure/g:CE[g:Ownership]">
            <let name="tin" value="g:ID/g:TIN"/>
            <assert test="exists(g:Ownership[g:OwnershipType != 'GIR806'][number(g:OwnershipPercentage) &gt; 0])
                       or exists(g:OwnershipChange/g:PreOwnership[g:OwnershipType != 'GIR806'][number(g:PreOwnershipPercentage) &gt; 0])">
                <value-of select="f:prefix('Coherence check', 'CorporateStructure', 'ALGO00012', (
                    concat('CE TIN=', string-join($tin, ','))
                ))"/> CE '<value-of select="string-join($tin, ',')"/>' has no in-group owner with a positive OwnershipPercentage — hors-groupe (GIR806) cannot be the only owner with a positive share.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00013" errorType="Coherence check" ruleId="ALGO00013">
        <p class="rule">A repeated TIN value must declare the same TypeOfTIN and issuedBy in every occurrence.</p>
        <p class="description">Coherence check: the same TIN string must carry consistent TypeOfTIN and issuedBy attributes everywhere it appears.</p>
        <rule context="g:TIN[normalize-space(.) != '' and normalize-space(.) != 'NOTIN']">
            <let name="val"   value="normalize-space(.)"/>
            <let name="type"  value="string(@TypeOfTIN)"/>
            <let name="issBy" value="string(@issuedBy)"/>
            <let name="others" value="key('f:tinByValue', $val)[string(@TypeOfTIN) != $type or string(@issuedBy) != $issBy]"/>
            <assert test="empty($others)">
                <value-of select="f:prefix('Coherence check', 'TIN', 'ALGO00013', (
                    concat('TIN=', $val),
                    concat('TypeOfTIN=', $type),
                    concat('issuedBy=', $issBy)
                ))"/> TIN '<value-of select="$val"/>' appears with inconsistent TypeOfTIN/issuedBy: this occurrence (TypeOfTIN='<value-of select="$type"/>', issuedBy='<value-of select="$issBy"/>') differs from another occurrence (TypeOfTIN='<value-of select="$others[1]/@TypeOfTIN"/>', issuedBy='<value-of select="$others[1]/@issuedBy"/>').
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00014" errorType="Coherence check" ruleId="ALGO00014">
        <p class="rule">A TIN mentioned in a QIIR/Exception must refer to a CE or an UPE whose declared Rules include GIR201 or GIR202.</p>
        <p class="description">Coherence check: the entity referenced in CorporateStructure/CE/QIIR/Exception/TIN must be a CE or an UPE (OtherUPE/ExcludedUPE) whose ID/Rules contains GIR201 or GIR202.</p>
        <rule context="g:CorporateStructure/g:CE/g:QIIR/g:Exception/g:TIN">
            <let name="refTin"   value="normalize-space(.)"/>
            <let name="refRules" value="key('f:entityByTin', $refTin)/g:ID/g:Rules"/>
            <assert test="$refRules = 'GIR201' or $refRules = 'GIR202'">
                <value-of select="f:prefix('Coherence check', 'CorporateStructure', 'ALGO00014', (
                    concat('Exception TIN=', $refTin),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN)
                ))"/> TIN '<value-of select="$refTin"/>' referenced in QIIR/Exception must point to a CE or an UPE declaring Rules GIR201 or GIR202.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00015" errorType="Coherence check" ruleId="ALGO00015">
        <p class="rule">A positive ParentEntity/TopUpTaxShare is incoherent with the corresponding parent CE declaring a QIIR/Exception.</p>
        <p class="description">Coherence check: when LowTaxJurisdiction/LTCE/IIR/ParentEntity/TopUpTaxShare is positive, the parent CE referenced by that ParentEntity TIN must not declare a QIIR/Exception (an exception means no allocable share should be attributed).</p>
        <rule context="g:LowTaxJurisdiction/g:LTCE/g:IIR/g:ParentEntity[number(g:TopUpTaxShare) &gt; 0]">
            <let name="parentTin" value="g:TIN"/>
            <let name="hasException" value="exists(key('f:entityByTin', $parentTin)[self::g:CE]/g:QIIR/g:Exception)"/>
            <assert test="not($hasException)">
                <value-of select="f:prefix('Coherence check', 'LowTaxJurisdiction', 'ALGO00015', (
                    concat('ParentEntity TIN=', $parentTin),
                    concat('TopUpTaxShare=', g:TopUpTaxShare),
                    concat('LTCE TIN=', ancestor::g:LTCE/g:TIN)
                ))"/> ParentEntity '<value-of select="$parentTin"/>' has a positive TopUpTaxShare (<value-of select="g:TopUpTaxShare"/>) but the corresponding CE declares a QIIR/Exception.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00016" errorType="Coherence check" ruleId="ALGO00016">
        <p class="rule">A constituent entity's declared Rules must strictly match the rules applicable to its jurisdiction (ResCountryCode) for the reporting year, per the jurisdiction table.</p>
        <p class="description">Coherence check: the set of ID/Rules values of a constituent entity must be exactly the set of rules its jurisdiction (ID/ResCountryCode) is expected to declare for the GIR reporting year (MessageSpec/ReportingPeriod) — the 2025 column for a reporting year of 2025 or later, the 2024 column for 2024 or earlier, and GIR205 for any jurisdiction not listed in the table. A missing or an extra rule is an incoherence.</p>
        <rule context="g:CorporateStructure/g:CE[g:ID/g:ResCountryCode]">
            <let name="tin"      value="g:ID/g:TIN"/>
            <let name="iso"      value="string(g:ID/g:ResCountryCode[1])"/>
            <let name="year"     value="$reportingYear"/>
            <let name="actual"   value="g:ID/g:Rules"/>
            <let name="expected" value="f:expectedRules($iso, $year)"/>
            <assert test="deep-equal(sort(distinct-values($actual)), sort(distinct-values($expected)))">
                <value-of select="f:prefix('Coherence check', 'CorporateStructure', 'ALGO00016', (
                    concat('CE TIN=', string-join($tin, ',')),
                    concat('Jurisdiction=', $iso),
                    concat('ReportingYear=', $year)
                ))"/> The entity '<value-of select="string-join($tin, ',')"/>' located in '<value-of select="$iso"/>' declares Rules '<value-of select="string-join(sort(distinct-values($actual)), '; ')"/>' but the rules applicable to that jurisdiction for reporting year <value-of select="$year"/> are '<value-of select="string-join(sort(distinct-values($expected)), '; ')"/>'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00017" errorType="Coherence check" ruleId="ALGO00017">
        <p class="rule">When a jurisdiction elects the Transitional CbCR Safe Harbour Routine profit test (SafeHarbour GIR1205) and the subgroup profit before tax (PBT) is positive, the substance-based income exclusion (SBIE) must be positive.</p>
        <p class="description">Coherence check: for an ETR subgroup whose jurisdiction Summary declares SafeHarbour GIR1205 (Transitional CbCR Safe Harbour – Routine profit test), if the safe-harbour profit before tax (ETRStatus/ETRException/TransitionalCbCRSafeHarbour/Profit) is greater than 0, then the subgroup substance-based income exclusion (ETRStatus/ETRComputation/OverallComputation/SubstanceExclusion/Total) must be greater than 0 — the routine profit test can only be passed with a positive PBT when the SBIE is itself positive. The Summary is matched by jurisdiction (Summary/Jurisdiction/JurisdictionName = JurisdictionSection/Jurisdiction), narrowed to the subgroup TIN when the Summary lists subgroups.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR[g:ETRStatus/g:ETRException/g:TransitionalCbCRSafeHarbour]">
            <let name="jur"    value="string(ancestor::g:JurisdictionSection/g:Jurisdiction)"/>
            <let name="sgTins" value="g:SubGroup/g:TIN"/>
            <let name="gir1205" value="exists(
                key('f:summaryByJurisdiction', $jur)
                    [empty(g:Jurisdiction/g:Subgroup) or empty($sgTins) or g:Jurisdiction/g:Subgroup/g:TIN = $sgTins]
                    /g:SafeHarbour[. = 'GIR1205'])"/>
            <let name="pbt"  value="f:n(g:ETRStatus/g:ETRException/g:TransitionalCbCRSafeHarbour/g:Profit)"/>
            <let name="sbie" value="f:n(g:ETRStatus/g:ETRComputation/g:OverallComputation/g:SubstanceExclusion/g:Total)"/>
            <assert test="not($gir1205) or not($pbt &gt; 0) or $sbie &gt; 0">
                <value-of select="f:prefix('Coherence check', 'JurisdictionSection', 'ALGO00017', (
                    concat('Jurisdiction=', $jur),
                    concat('SubGroup TIN=', string-join($sgTins, ',')),
                    concat('PBT=', $pbt),
                    concat('SBIE=', $sbie)
                ))"/> Jurisdiction '<value-of select="$jur"/>' elects the Transitional CbCR Safe Harbour Routine profit test (GIR1205) with a positive profit before tax (<value-of select="$pbt"/>) but reports a non-positive substance-based income exclusion (SBIE=<value-of select="$sbie"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00018" errorType="Coherence check" ruleId="ALGO00018">
        <p class="rule">A CEComputation deferred-tax Adjustment may only carry a Recast (Lower/Higher) when its AdjustmentItem is GIR2516.</p>
        <p class="description">Coherence check: within CEComputation/AdjustedCoveredTax/DeferTaxAdjustAmt, the Recast element (Lower and/or Higher) may only be filled on the Adjustment whose AdjustmentItem is GIR2516 (Deferred tax adjustment resulting from transactions between Constituent Entities – Article 9.1.3). Any other Adjustment that fills Recast/Lower or Recast/Higher is an incoherence.</p>
        <rule context="g:ETRComputation/g:CEComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment[g:Recast/g:Lower or g:Recast/g:Higher]">
            <let name="jur"  value="string(ancestor::g:JurisdictionSection/g:Jurisdiction)"/>
            <let name="item" value="string(g:AdjustmentItem)"/>
            <let name="ids"  value="(
                concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                concat('Jurisdiction=', $jur),
                concat('CE TIN=', ancestor::g:CEComputation/g:TIN),
                concat('AdjustmentItem=', $item)
            )"/>
            <assert test="$item = 'GIR2516'">
                <value-of select="f:prefix('Coherence check', 'CEComputation', 'ALGO00018', $ids)"/> CEComputation/AdjustedCoveredTax/DeferTaxAdjustAmt/Adjustment fills Recast (Lower/Higher) on AdjustmentItem '<value-of select="$item"/>' but Recast may only be filled on GIR2516.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00019" errorType="Coherence check" ruleId="ALGO00019">
        <p class="rule">The DeferTaxAdjustAmt Total should equal PreRecast + Recast/Lower + Recast/Higher. If Recast/Lower and/or Recast/Higher is not provided, then assumed to be 0.</p>
        <p class="description">Coherence check: additive-recast variant of OECD rule 70077. Within OverallComputation/AdjustedCoveredTax/DeferTaxAdjustAmt, the Total element should equal PreRecast + Recast/Lower + Recast/Higher, within a 1 % margin. If Recast/Lower and/or Recast/Higher is not provided, it is assumed to be 0. This differs from OECD rule 70077, which subtracts Recast/Higher.</p>
        <rule context="g:ETRComputation/g:OverallComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Total">
            <let name="jur" value="string(ancestor::g:JurisdictionSection/g:Jurisdiction)"/>
            <let name="ids" value="(
                concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                concat('Jurisdiction=', $jur)
            )"/>
            <let name="expected" value="
                f:n(../g:PreRecast)
                + f:n(../g:Recast/g:Lower)
                + f:n(../g:Recast/g:Higher)
            "/>
            <assert test="f:integersWithin1pct(number(.), $expected)">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00019', $ids)"/> OverallComputation/AdjustedCoveredTax/DeferTaxAdjustAmt/Total (<value-of select="."/>) must equal PreRecast + Recast/Lower + Recast/Higher (<value-of select="$expected"/>), within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00020" errorType="Coherence check" ruleId="ALGO00020">
        <p class="rule">Every DocRefId in the file must be unique.</p>
        <p class="description">Coherence check: each DocSpec/DocRefId value must appear exactly once across the whole declaration. A DocRefId is a globally unique reference for the record it identifies, so the same value must not be reused on two different elements.</p>
        <rule context="stf:DocRefId[normalize-space(.) != '']">
            <let name="val"  value="normalize-space(.)"/>
            <let name="dups" value="key('f:docRefIdByValue', $val) except ."/>
            <assert test="empty($dups)">
                <value-of select="f:prefix('Coherence check', 'DocSpec', 'ALGO00020', (
                    concat('DocRefId=', $val)
                ))"/> DocRefId '<value-of select="$val"/>' is declared more than once. Every DocRefId in the file must be unique.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00021" errorType="Performance check" ruleId="ALGO00021">
        <p class="rule">A subgroup with OverallComputation/TopUpTax = 0 that has not elected simplified reporting (ETR/Election/SimplifiedReporting) is eligible for simplified reporting and need not fill CEComputation details.</p>
        <p class="description">Performance check: a subgroup whose OverallComputation/TopUpTax equals 0 is eligible for simplified reporting, which allows omitting the per-CE CEComputation breakdown. When TopUpTax is 0 and simplified reporting has not been elected (ETR/Election/SimplifiedReporting is false or absent), this check signals the simplified-reporting eligibility. It is an advisory performance check, not an error — when CEComputations are nevertheless filled, their sums are still reconciled against OverallComputation by ALGO00001. Subgroups that have no CEComputation and carry an ETRException (ETRStatus/ETRException) are excluded from this check, since the exception already explains the absent CE breakdown.</p>
        <rule context="g:ETRComputation/g:OverallComputation[number(g:TopUpTax) = 0 and not(ancestor::g:ETR/g:Election/g:SimplifiedReporting[normalize-space(.) = ('true','1')]) and (../g:CEComputation or not(ancestor::g:ETR/g:ETRStatus/g:ETRException))]">
            <let name="jur" value="string(ancestor::g:JurisdictionSection/g:Jurisdiction)"/>
            <let name="ids" value="(
                concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                concat('Jurisdiction=', $jur)
            )"/>
            <assert test="false()"><value-of select="f:prefix('Performance check', 'OverallComputation', 'ALGO00021', $ids)"/> OverallComputation/TopUpTax is 0 and simplified reporting has not been elected (ETR/Election/SimplifiedReporting is false or absent): the subgroup is eligible for simplified reporting, which allows not filling CEComputations.</assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00022" errorType="Coherence check" ruleId="ALGO00022">
        <p class="rule">Every JurisdictionSection jurisdiction that participates in the automatic exchange of information must appear in GeneralSection/RecJurCode.</p>
        <p class="description">Coherence check: each distinct JurisdictionSection/Jurisdiction that is also a jurisdiction participating in the automatic exchange of information (AU, AT, BB, BE, CA, HR, CY, CZ, DK, FI, FR, DE, GI, GR, HK, HU, IE, IM, IT, JP, KR, LI, LU, NL, NZ, NO, PT, RO, SG, SK, SI, ZA, ES, SE, CH, GB) must be listed in GeneralSection/RecJurCode. In other words, the intersection of the declared JurisdictionSection jurisdictions with the automatic-exchange list must be a subset of GeneralSection/RecJurCode. Any such jurisdiction missing from GeneralSection/RecJurCode is an incoherence.</p>
        <rule context="g:GeneralSection">
            <let name="auto" value="('AU','AT','BB','BE','CA','HR','CY','CZ','DK','FI','FR','DE','GI','GR','HK','HU','IE','IM','IT','JP','KR','LI','LU','NL','NZ','NO','PT','RO','SG','SK','SI','ZA','ES','SE','CH','GB')"/>
            <let name="required" value="distinct-values(//g:JurisdictionSection/g:Jurisdiction/normalize-space(.))[. = $auto]"/>
            <let name="present"  value="g:RecJurCode/normalize-space(.)"/>
            <let name="missing"  value="$required[not(. = $present)]"/>
            <assert test="empty($missing)">
                <value-of select="f:prefix('Coherence check', 'GeneralSection', 'ALGO00022', (
                    concat('GeneralSection DocRefId=', g:DocSpec/stf:DocRefId)
                ))"/> GeneralSection/RecJurCode is missing automatic-exchange jurisdiction(s) declared as a JurisdictionSection: <value-of select="string-join(sort($missing), ', ')"/>. Every JurisdictionSection/Jurisdiction that participates in the automatic exchange of information must be listed in GeneralSection/RecJurCode.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00023" errorType="Performance check" ruleId="ALGO00023">
        <p class="rule">A subgroup with a positive OverallComputation/ExcessNegTaxExpense/GeneratedInRFY that has not made the Article 4.1.5 election (ETR/Election/Art4.1.5) may be eligible for that election.</p>
        <p class="description">Performance check: when a subgroup generates excess negative tax expense in the reporting fiscal year (OverallComputation/ExcessNegTaxExpense/GeneratedInRFY greater than 0) and the Article 4.1.5 election has not been made (ETR/Election/Art4.1.5 is false or absent), the Additional Current Top-up Tax election under Article 4.1.5 may be applicable. This is an advisory performance check, not an error — it signals that electing Article 4.1.5 may be relevant for the subgroup.</p>
        <rule context="g:ETRComputation/g:OverallComputation[number(g:ExcessNegTaxExpense/g:GeneratedInRFY) &gt; 0 and not(ancestor::g:ETR/g:Election/g:Art4.1.5[normalize-space(.) = ('true','1')])]">
            <let name="jur" value="string(ancestor::g:JurisdictionSection/g:Jurisdiction)"/>
            <let name="ids" value="(
                concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                concat('Jurisdiction=', $jur),
                concat('GeneratedInRFY=', g:ExcessNegTaxExpense/g:GeneratedInRFY)
            )"/>
            <assert test="false()"><value-of select="f:prefix('Performance check', 'OverallComputation', 'ALGO00023', $ids)"/> OverallComputation/ExcessNegTaxExpense/GeneratedInRFY is positive (<value-of select="g:ExcessNegTaxExpense/g:GeneratedInRFY"/>) while the Article 4.1.5 election (ETR/Election/Art4.1.5) is false or absent: the Article 4.1.5 election may be applicable for this subgroup.</assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00024" errorType="Coherence check" ruleId="ALGO00024">
        <p class="rule">A subgroup that has made the Article 4.1.5 election (ETR/Election/Art4.1.5) with a positive OverallComputation/NetGlobeIncome/Total and a negative OverallComputation/AdjustedCoveredTax/Total must report a positive OverallComputation/ExcessNegTaxExpense/GeneratedInRFY.</p>
        <p class="description">Coherence check: when a subgroup has elected Article 4.1.5 (ETR/Election/Art4.1.5 true), its OverallComputation/NetGlobeIncome/Total is greater than 0 and its OverallComputation/AdjustedCoveredTax/Total is less than 0, the subgroup has positive net GloBE income taxed at a negative adjusted covered tax, so excess negative tax expense must have been generated in the reporting fiscal year: OverallComputation/ExcessNegTaxExpense/GeneratedInRFY must be greater than 0.</p>
        <rule context="g:ETRComputation/g:OverallComputation[ancestor::g:ETR/g:Election/g:Art4.1.5[normalize-space(.) = ('true','1')] and f:n(g:NetGlobeIncome/g:Total) &gt; 0 and f:n(g:AdjustedCoveredTax/g:Total) &lt; 0]">
            <let name="jur" value="string(ancestor::g:JurisdictionSection/g:Jurisdiction)"/>
            <let name="ids" value="(
                concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                concat('Jurisdiction=', $jur),
                concat('NetGlobeIncome/Total=', g:NetGlobeIncome/g:Total),
                concat('AdjustedCoveredTax/Total=', g:AdjustedCoveredTax/g:Total),
                concat('GeneratedInRFY=', g:ExcessNegTaxExpense/g:GeneratedInRFY)
            )"/>
            <assert test="f:n(g:ExcessNegTaxExpense/g:GeneratedInRFY) &gt; 0">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00024', $ids)"/> The Article 4.1.5 election (ETR/Election/Art4.1.5) is made with OverallComputation/NetGlobeIncome/Total (<value-of select="g:NetGlobeIncome/g:Total"/>) positive and OverallComputation/AdjustedCoveredTax/Total (<value-of select="g:AdjustedCoveredTax/g:Total"/>) negative, so OverallComputation/ExcessNegTaxExpense/GeneratedInRFY (<value-of select="g:ExcessNegTaxExpense/g:GeneratedInRFY"/>) must be greater than 0.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-ALGO00025" errorType="Coherence check" ruleId="ALGO00025">
        <p class="rule">A subgroup with a positive OverallComputation/ExcessNegTaxExpense/GeneratedInRFY must report a positive OverallComputation/ExcessNegTaxExpense/Remaining.</p>
        <p class="description">Coherence check: when a subgroup generates excess negative tax expense in the reporting fiscal year (OverallComputation/ExcessNegTaxExpense/GeneratedInRFY greater than 0), that amount carries into the excess negative tax expense balance, so OverallComputation/ExcessNegTaxExpense/Remaining must also be greater than 0.</p>
        <rule context="g:ETRComputation/g:OverallComputation[f:n(g:ExcessNegTaxExpense/g:GeneratedInRFY) &gt; 0]">
            <let name="jur" value="string(ancestor::g:JurisdictionSection/g:Jurisdiction)"/>
            <let name="ids" value="(
                concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                concat('Jurisdiction=', $jur),
                concat('GeneratedInRFY=', g:ExcessNegTaxExpense/g:GeneratedInRFY),
                concat('Remaining=', g:ExcessNegTaxExpense/g:Remaining)
            )"/>
            <assert test="f:n(g:ExcessNegTaxExpense/g:Remaining) &gt; 0">
                <value-of select="f:prefix('Coherence check', 'OverallComputation', 'ALGO00025', $ids)"/> OverallComputation/ExcessNegTaxExpense/GeneratedInRFY is positive (<value-of select="g:ExcessNegTaxExpense/g:GeneratedInRFY"/>), so OverallComputation/ExcessNegTaxExpense/Remaining (<value-of select="g:ExcessNegTaxExpense/g:Remaining"/>) must be greater than 0.
            </assert>
        </rule>
    </pattern>

</schema>
