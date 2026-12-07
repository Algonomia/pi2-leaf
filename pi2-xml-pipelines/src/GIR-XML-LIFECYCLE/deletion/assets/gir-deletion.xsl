<?xml version="1.0" encoding="UTF-8"?>
<!-- The GIR comes as escaped text so that it is parsed on its own and, when unreadable, named. -->
<xsl:stylesheet version="3.0"
                xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:t="urn:algoreg:gir-tools:v1"
                xmlns:f="urn:local:functions"
                exclude-result-prefixes="#all">
    <xsl:output method="text"/>

    <xsl:variable name="TEST_DOC_TYPES" select="('OECD10', 'OECD11', 'OECD12', 'OECD13')"/>
    <xsl:variable name="DOC_SPEC_ORDER" select="('DocTypeIndic', 'DocRefId', 'CorrMessageRefId', 'CorrDocRefId')"/>
    <xsl:variable name="XML_INDENTED" select="map {'method': 'xml', 'encoding': 'UTF-8', 'omit-xml-declaration': false(), 'indent': true()}"/>

    <xsl:mode name="delete" on-no-match="shallow-copy"/>

    <xsl:template match="/t:Request">
        <xsl:variable name="gir" select="f:parse(t:Gir)"/>
        <xsl:variable name="deletableGir" select="f:deletableGir($gir)"/>
        <xsl:variable name="deletion">
            <xsl:apply-templates select="$deletableGir/node()" mode="delete">
                <xsl:with-param name="deletionTimestamp" select="string(@timestamp)" tunnel="yes"/>
            </xsl:apply-templates>
        </xsl:variable>
        <xsl:value-of select="serialize($deletion, $XML_INDENTED)"/>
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

    <xsl:function name="f:deletableGir" as="document-node()">
        <xsl:param name="gir" as="document-node()"/>
        <xsl:variable name="docSpecs" select="$gir//*[local-name() = 'DocSpec']"/>
        <xsl:variable name="docTypes" select="$docSpecs ! f:text(f:child(., 'DocTypeIndic'))"/>
        <xsl:variable name="messageSpec" select="($gir//*[local-name() = 'MessageSpec'])[1]"/>
        <xsl:variable name="messageTypeIndic" select="f:text(f:child($messageSpec, 'MessageTypeIndic'))"/>
        <xsl:sequence select="
            if ($docTypes = $TEST_DOC_TYPES) then f:fail('testData', 'testData')
            else if ((exists($messageSpec) and $messageTypeIndic ne 'GIR101') or $docTypes != 'OECD1') then f:fail('notFullCreation', 'notFullCreation')
            else if (empty($messageSpec)) then f:fail('missingMessageSpec', 'missingMessageSpec')
            else if (f:text(f:child($messageSpec, 'MessageRefId')) eq '') then f:fail('missingMessageRefId', 'missingMessageRefId')
            else if (empty($docSpecs)) then f:fail('missingDocSpec', 'missingDocSpec')
            else if (some $docSpec in $docSpecs satisfies f:text(f:child($docSpec, 'DocRefId')) eq '') then f:fail('missingDocRefId', 'missingDocRefId')
            else $gir"/>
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

    <xsl:template match="text()[not(normalize-space())]" mode="delete"/>

    <xsl:template match="*[local-name() = 'MessageSpec']" mode="delete">
        <xsl:param name="deletionTimestamp" tunnel="yes"/>
        <xsl:variable name="messageRefIdElement" select="f:child(., 'MessageRefId')"/>
        <xsl:copy>
            <xsl:apply-templates select="@*, node()" mode="#current">
                <xsl:with-param name="messageRefId" select="f:text($messageRefIdElement)" tunnel="yes"/>
            </xsl:apply-templates>
            <xsl:if test="empty(f:child(., 'Timestamp'))">
                <xsl:sequence select="f:siblingElement($messageRefIdElement, 'Timestamp', $deletionTimestamp)"/>
            </xsl:if>
        </xsl:copy>
    </xsl:template>

    <xsl:function name="f:siblingElement" as="element()">
        <xsl:param name="sibling" as="element()"/>
        <xsl:param name="name" as="xs:string"/>
        <xsl:param name="value" as="xs:string"/>
        <xsl:variable name="prefix" select="prefix-from-QName(node-name($sibling))"/>
        <xsl:element name="{if ($prefix) then $prefix || ':' || $name else $name}" namespace="{namespace-uri($sibling)}">
            <xsl:value-of select="$value"/>
        </xsl:element>
    </xsl:function>

    <xsl:template match="*[local-name() = 'MessageSpec']/*[local-name() = 'MessageRefId']" mode="delete">
        <xsl:param name="messageRefId" tunnel="yes"/>
        <xsl:copy><xsl:value-of select="f:markDeletion($messageRefId)"/></xsl:copy>
    </xsl:template>

    <!-- Suffix, not prefix: rules 60001 and 60011 expect references to start with the country code. -->
    <xsl:function name="f:markDeletion" as="xs:string">
        <xsl:param name="reference" as="xs:string"/>
        <xsl:sequence select="if (contains(upper-case($reference), 'DELETE')) then $reference else $reference || 'DELETE'"/>
    </xsl:function>

    <xsl:template match="*[local-name() = 'MessageSpec']/*[local-name() = 'MessageTypeIndic']" mode="delete">
        <xsl:copy>GIR102</xsl:copy>
    </xsl:template>

    <xsl:template match="*[local-name() = 'MessageSpec']/*[local-name() = 'Timestamp']" mode="delete">
        <xsl:param name="deletionTimestamp" tunnel="yes"/>
        <xsl:copy><xsl:value-of select="$deletionTimestamp"/></xsl:copy>
    </xsl:template>

    <xsl:template match="*[local-name() = 'MessageSpec']/*[local-name() = 'CorrMessageRefId']" mode="delete">
        <xsl:param name="messageRefId" tunnel="yes"/>
        <xsl:copy><xsl:value-of select="$messageRefId"/></xsl:copy>
    </xsl:template>

    <xsl:template match="*[local-name() = 'DocSpec']" mode="delete">
        <xsl:variable name="docRefIdElement" select="f:child(., 'DocRefId')"/>
        <xsl:variable name="docRefId" select="f:text($docRefIdElement)"/>
        <xsl:variable name="docSpecChildren" as="element()*">
            <xsl:sequence select="f:siblingElement($docRefIdElement, 'DocTypeIndic', 'OECD3')"/>
            <xsl:sequence select="f:siblingElement($docRefIdElement, 'DocRefId', f:markDeletion($docRefId))"/>
            <xsl:sequence select="f:siblingElement($docRefIdElement, 'CorrDocRefId', $docRefId)"/>
            <xsl:sequence select="*[not(local-name() = ('DocTypeIndic', 'DocRefId', 'CorrDocRefId'))]"/>
        </xsl:variable>
        <xsl:copy>
            <xsl:sequence select="@*"/>
            <xsl:perform-sort select="$docSpecChildren">
                <xsl:sort select="f:rank($DOC_SPEC_ORDER, local-name())"/>
            </xsl:perform-sort>
        </xsl:copy>
    </xsl:template>

    <xsl:function name="f:rank" as="xs:integer">
        <xsl:param name="order" as="xs:string*"/>
        <xsl:param name="name" as="xs:string"/>
        <xsl:sequence select="(index-of($order, $name), count($order) + 1)[1]"/>
    </xsl:function>
</xsl:stylesheet>
