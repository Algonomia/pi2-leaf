<?xml version="1.0" encoding="UTF-8"?>
<!--
  OECD GIR  ->  Luxembourg MyGuichet (ACD_P2_GIR) submission.

  The LU ACD schema is the OECD GLOBEXML schema consolidated and stripped of all namespace
  prefixes (iso:/globe:/stf: -> "") and wrapped in a MyGuichet envelope. This transform is therefore
  purely structural:
    1. re-emit every element/attribute in no namespace (identity-without-namespaces), and
    2. wrap the de-namespaced GLOBE_OECD in eForm/guFile(eFormType=ACD_P2_GIR_XML)/Payload.
  No element content is rewritten: globe:percentage (decimal 0..1) already matches LU's percentage.
-->
<xsl:stylesheet version="3.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
	<xsl:output method="xml" indent="yes" encoding="UTF-8"/>
	<xsl:strip-space elements="*"/>

	<!-- Build the MyGuichet envelope around a de-namespaced GLOBE_OECD. -->
	<xsl:template match="/">
		<eForm>
			<guFile>
				<eFormType>ACD_P2_GIR_XML</eFormType>
			</guFile>
			<Payload>
				<xsl:apply-templates select="//*[local-name() = 'GLOBE_OECD']"/>
			</Payload>
		</eForm>
	</xsl:template>

	<!-- Identity-without-namespaces: copy each element by its local name into no namespace. Attributes
	     that live in a namespace (xsi:schemaLocation, xsi:type, ...) are dropped — they have no place
	     in the namespace-less ACD form; only the unqualified data attributes (issuedBy, currCode,
	     TypeOfTIN, ...) are carried over. -->
	<xsl:template match="*">
		<xsl:element name="{local-name()}">
			<xsl:for-each select="@*[namespace-uri() = '']">
				<xsl:attribute name="{local-name()}">
					<xsl:value-of select="."/>
				</xsl:attribute>
			</xsl:for-each>
			<xsl:apply-templates select="node()"/>
		</xsl:element>
	</xsl:template>

	<!-- Preserve text; drop comments/PIs from the submission. -->
	<xsl:template match="text()">
		<xsl:value-of select="."/>
	</xsl:template>
	<xsl:template match="comment() | processing-instruction()"/>
</xsl:stylesheet>
