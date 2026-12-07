<?xml version="1.0" encoding="UTF-8"?>
<!-- The GIR comes as escaped text so that it is parsed on its own and, when unreadable, named. -->
<xsl:stylesheet version="3.0"
                xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:t="urn:algoreg:gir-tools:v1"
                xmlns:f="urn:local:functions"
                exclude-result-prefixes="#all">
    <xsl:output method="text"/>

    <xsl:variable name="OECD_NS" select="'urn:oecd:ties:globe:v2'"/>

    <xsl:template match="/t:Request">
        <xsl:variable name="name" select="string(t:Gir/@name)"/>
        <xsl:variable name="globe" select="f:parse(t:Gir)/*"/>
        <xsl:variable name="period" select="f:text(f:child(f:child($globe, 'MessageSpec'), 'ReportingPeriod'))"/>
        <xsl:value-of select="
            if (local-name($globe) ne 'GLOBE_OECD' or namespace-uri($globe) ne $OECD_NS)
            then f:fail('notOecd', $name || ': the root element is not GLOBE_OECD in ''' || $OECD_NS || '''. Convert national GIRs with their pipeline''s toOecd first.')
            else if (not(matches($period, '^\d{4}-\d{2}-\d{2}')))
            then f:fail('invalidReportingPeriod', $name || ': missing or invalid MessageSpec/ReportingPeriod ''' || $period || '''.')
            else $period"/>
    </xsl:template>

    <xsl:function name="f:parse" as="document-node()">
        <xsl:param name="gir" as="element(t:Gir)"/>
        <xsl:variable name="unreadableMessage" select="$gir/@name || ': not a well-formed XML document, or holds a DOCTYPE.'"/>
        <xsl:choose>
            <xsl:when test="matches(string($gir), '&lt;!(DOCTYPE|ENTITY)', 'i')">
                <xsl:sequence select="f:fail('unreadableXml', $unreadableMessage)"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:try select="parse-xml(string($gir))">
                    <xsl:catch select="f:fail('unreadableXml', $unreadableMessage)"/>
                </xsl:try>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:function>

    <xsl:function name="f:fail">
        <xsl:param name="code" as="xs:string"/>
        <xsl:param name="message" as="xs:string"/>
        <xsl:sequence select="error(QName('urn:algoreg:gir-tools:v1', 't:' || $code), $message)"/>
    </xsl:function>

    <xsl:function name="f:child" as="element()?">
        <xsl:param name="parent" as="element()?"/>
        <xsl:param name="name" as="xs:string"/>
        <xsl:sequence select="$parent/*[local-name() = $name][1]"/>
    </xsl:function>

    <xsl:function name="f:text" as="xs:string">
        <xsl:param name="element" as="element()?"/>
        <xsl:sequence select="replace(string($element), '^\s+|\s+$', '')"/>
    </xsl:function>
</xsl:stylesheet>
