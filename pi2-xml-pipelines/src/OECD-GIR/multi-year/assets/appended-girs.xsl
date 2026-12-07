<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="3.0"
                xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:t="urn:algoreg:gir-tools:v1"
                exclude-result-prefixes="#all">
    <xsl:output method="text"/>

    <xsl:variable name="APPENDED_GIRS_NS" select="'urn:algoreg:appended-girs:v1'"/>
    <xsl:variable name="XML_INDENTED" select="map {'method': 'xml', 'encoding': 'UTF-8', 'omit-xml-declaration': false(), 'indent': true()}"/>

    <xsl:mode name="copy" on-no-match="shallow-copy"/>

    <xsl:template match="/t:Request">
        <xsl:variable name="appendedGirs">
            <xsl:element name="AppendedGirs" namespace="{$APPENDED_GIRS_NS}">
                <xsl:apply-templates select="t:Gir ! parse-xml(string(.))/*" mode="copy"/>
            </xsl:element>
        </xsl:variable>
        <xsl:value-of select="serialize($appendedGirs, $XML_INDENTED)"/>
    </xsl:template>

    <xsl:template match="text()[not(normalize-space())]" mode="copy"/>
</xsl:stylesheet>
