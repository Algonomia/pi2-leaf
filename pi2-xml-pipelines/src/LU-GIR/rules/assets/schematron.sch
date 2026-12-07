<?xml version="1.0" encoding="UTF-8"?>
<schema xmlns="http://purl.oclc.org/dsdl/schematron"
        xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
        queryBinding="xslt3">
    <title>Luxembourg-specific GIR Pillar 2 Schematron Validation Rules (ACD, Déclaration des informations GloBE - Manuel d'utilisation v1.2)</title>
    <ns prefix="g" uri="urn:oecd:ties:globe:v2"/>
    <ns prefix="stf" uri="urn:oecd:ties:globestf:v5"/>
    <ns prefix="iso" uri="urn:oecd:ties:isoglobetypes:v1"/>
    <ns prefix="xs"  uri="http://www.w3.org/2001/XMLSchema"/>
    <ns prefix="f"   uri="urn:local:functions"/>

    <xsl:function name="f:integersWithin1pct" as="xs:boolean">
        <xsl:param name="actual"   as="xs:double"/>
        <xsl:param name="expected" as="xs:double"/>
        <xsl:variable name="a" as="xs:double" select="round($actual)"/>
        <xsl:variable name="e" as="xs:double" select="round($expected)"/>
        <xsl:sequence select="abs($a - $e) &lt;= abs($e) * 1e-2"/>
    </xsl:function>

    <xsl:function name="f:percentagesWithin1pct" as="xs:boolean">
        <xsl:param name="actual"   as="xs:double"/>
        <xsl:param name="expected" as="xs:double"/>
        <xsl:variable name="a" as="xs:double" select="round($actual * 10000) div 10000"/>
        <xsl:variable name="e" as="xs:double" select="round($expected * 10000) div 10000"/>
        <xsl:sequence select="abs($a - $e) &lt;= abs($e) * 1e-2"/>
    </xsl:function>

    <xsl:function name="f:n" as="xs:double">
        <xsl:param name="node" as="node()*"/>
        <xsl:sequence select="if (exists($node)) then number($node) else 0e0"/>
    </xsl:function>

    <xsl:function name="f:dsum" as="xs:double">
        <xsl:param name="nodes" as="node()*"/>
        <xsl:sequence select="xs:double(sum($nodes))"/>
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

    <pattern id="rule-LU2401" errorType="Luxembourg specific errors" ruleId="LU2401">
        <p class="rule">Pour une EC luxembourgeoise, l'élément TIN doit utiliser TypeOfTIN = « GIR3001 », comporter exactement 11 chiffres, et l'attribut « unknown » ne doit pas être renseigné.</p>
        <p class="description">For a Luxembourg constituent entity, the TIN (issuedBy = 'LU') must use TypeOfTIN = 'GIR3001', its value must contain exactly 11 digits, and the unknown attribute must not be provided (Manuel d'utilisation Pilier 2 §2.4.1).</p>
        <rule context="g:TIN[@issuedBy = 'LU']">
            <let name="ids" value="(
                concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                concat('TIN=', .)
            )"/>
            <assert test="@TypeOfTIN = 'GIR3001'">
                <value-of select="f:prefix('Luxembourg specific errors', 'TIN', 'LU2401', $ids)"/> A Luxembourg TIN (issuedBy = 'LU') must use TypeOfTIN = 'GIR3001'.
            </assert>
            <assert test="matches(normalize-space(.), '^[0-9]{11}$')">
                <value-of select="f:prefix('Luxembourg specific errors', 'TIN', 'LU2401', $ids)"/> A Luxembourg TIN (issuedBy = 'LU') must contain exactly 11 digits.
            </assert>
            <assert test="not(@unknown)">
                <value-of select="f:prefix('Luxembourg specific errors', 'TIN', 'LU2401', $ids)"/> A Luxembourg TIN (issuedBy = 'LU') must not carry the unknown attribute.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LU2402" errorType="Luxembourg specific errors" ruleId="LU2402">
        <p class="rule">Tout GIR déposé au Grand-Duché du Luxembourg doit indiquer « LU » dans l'élément RecJurCode pour chaque donnée unitaire applicable (GeneralSection, Summary, JurisdictionSection, UTPRAttribution).</p>
        <p class="description">Every GIR filed in Luxembourg must report 'LU' in the RecJurCode element of each applicable unitary datum (Manuel d'utilisation Pilier 2 §2.4.2).</p>
        <rule context="g:GeneralSection">
            <assert test="g:RecJurCode[. = 'LU']">
                <value-of select="f:prefix('Luxembourg specific errors', 'RecJurCode', 'LU2402', (
                    concat('GeneralSection DocRefId=', g:DocSpec/stf:DocRefId)
                ))"/> GeneralSection must list 'LU' among its RecJurCode codes.
            </assert>
        </rule>
        <rule context="g:Summary">
            <assert test="g:RecJurCode[. = 'LU']">
                <value-of select="f:prefix('Luxembourg specific errors', 'RecJurCode', 'LU2402', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId)
                ))"/> Summary must list 'LU' among its RecJurCode codes.
            </assert>
        </rule>
        <rule context="g:JurisdictionSection">
            <assert test="g:RecJurCode[. = 'LU']">
                <value-of select="f:prefix('Luxembourg specific errors', 'RecJurCode', 'LU2402', (
                    concat('JurisdictionSection DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction)
                ))"/> JurisdictionSection must list 'LU' among its RecJurCode codes.
            </assert>
        </rule>
        <rule context="g:UTPRAttribution">
            <assert test="g:RecJurCode[. = 'LU']">
                <value-of select="f:prefix('Luxembourg specific errors', 'RecJurCode', 'LU2402', (
                    concat('UTPRAttribution DocRefId=', g:DocSpec/stf:DocRefId)
                ))"/> UTPRAttribution must list 'LU' among its RecJurCode codes.
            </assert>
        </rule>
    </pattern>

</schema>
