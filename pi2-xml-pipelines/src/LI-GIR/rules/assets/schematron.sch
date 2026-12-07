<?xml version="1.0" encoding="UTF-8"?>
<schema xmlns="http://purl.oclc.org/dsdl/schematron"
        xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
        queryBinding="xslt3">
    <title>Liechtenstein-specific GIR Pillar 2 Schematron Validation Rules (STV XML-Zusatzspezifikation GIR, XML-Schema v1.0, 04.02.2026)</title>
    <ns prefix="g" uri="urn:oecd:ties:globe:v2"/>
    <ns prefix="stf" uri="urn:oecd:ties:globestf:v5"/>
    <ns prefix="iso" uri="urn:oecd:ties:isoglobetypes:v1"/>
    <ns prefix="xs"  uri="http://www.w3.org/2001/XMLSchema"/>
    <ns prefix="f"   uri="urn:local:functions"/>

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

    <pattern id="rule-LI2401" errorType="Liechtenstein specific errors" ruleId="LI2401">
        <p class="rule">Le champ SendingEntityIN doit contenir le PEID liechtensteinois : uniquement des chiffres, 7 caractères au maximum, sans point ni chiffre de contrôle (Prüfziffer).</p>
        <p class="description">The SendingEntityIN element must carry the Liechtenstein PEID: digits only, at most 7 characters, entered without separators and without the check digit (STV XML-Zusatzspezifikation GIR §2.4.1).</p>
        <rule context="g:MessageSpec/g:SendingEntityIN">
            <assert test="matches(normalize-space(.), '^[0-9]{1,7}$')">
                <value-of select="f:prefix('Liechtenstein specific errors', 'SendingEntityIN', 'LI2401', (concat('SendingEntityIN=', .)))"/> SendingEntityIN must be a Liechtenstein PEID: digits only, at most 7 characters, without dots or check digit.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LI2402" errorType="Liechtenstein specific errors" ruleId="LI2402">
        <p class="rule">L'élément TransmittingCountry doit indiquer « LI » (pays émetteur / Absenderland).</p>
        <p class="description">The TransmittingCountry element must be 'LI', the sending country of a Liechtenstein GIR (STV XML-Zusatzspezifikation GIR §2.4.3).</p>
        <rule context="g:MessageSpec">
            <assert test="g:TransmittingCountry = 'LI'">
                <value-of select="f:prefix('Liechtenstein specific errors', 'TransmittingCountry', 'LI2402', (concat('TransmittingCountry=', g:TransmittingCountry)))"/> TransmittingCountry must be 'LI'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LI2403" errorType="Liechtenstein specific errors" ruleId="LI2403">
        <p class="rule">L'élément ReceivingCountry doit indiquer « LI », le pays dans lequel le GIR est déposé.</p>
        <p class="description">The ReceivingCountry element must be 'LI', the 2-letter ISO code of the country in which the GIR is filed (STV XML-Zusatzspezifikation GIR §2.4.2).</p>
        <rule context="g:MessageSpec">
            <assert test="g:ReceivingCountry = 'LI'">
                <value-of select="f:prefix('Liechtenstein specific errors', 'ReceivingCountry', 'LI2403', (concat('ReceivingCountry=', g:ReceivingCountry)))"/> ReceivingCountry must be 'LI'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LI2404" errorType="Liechtenstein specific errors" ruleId="LI2404">
        <p class="rule">Le MessageRefId doit respecter le format [ABSENDERLAND][JAHR].[GUID], soit « LI » suivi de l'année sur 4 chiffres, d'un point, puis d'un GUID, sans espace ni caractère spécial.</p>
        <p class="description">The MessageRefId must follow the pattern [TransmittingCountry][Year].[GUID] = 'LI' + 4-digit year + '.' + GUID, containing no spaces and no special characters (STV XML-Zusatzspezifikation GIR §2.4.3).</p>
        <rule context="g:MessageSpec/g:MessageRefId">
            <assert test="matches(normalize-space(.), '^LI[0-9]{4}\.[^\s]+$')">
                <value-of select="f:prefix('Liechtenstein specific errors', 'MessageRefId', 'LI2404', (concat('MessageRefId=', .)))"/> MessageRefId must match the format 'LI' + 4-digit year + '.' + GUID, without spaces or special characters.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LI2405" errorType="Liechtenstein specific errors" ruleId="LI2405">
        <p class="rule">Le DocRefId doit respecter le format [ABSENDERLAND][JAHR].[GUID], soit « LI » suivi de l'année sur 4 chiffres, d'un point, puis d'un GUID, sans espace ni caractère spécial.</p>
        <p class="description">Every DocRefId must follow the pattern [TransmittingCountry][Year].[GUID] = 'LI' + 4-digit year + '.' + GUID, containing no spaces and no special characters (STV XML-Zusatzspezifikation GIR §2.5.1).</p>
        <rule context="stf:DocRefId">
            <assert test="matches(normalize-space(.), '^LI[0-9]{4}\.[^\s]+$')">
                <value-of select="f:prefix('Liechtenstein specific errors', 'DocRefId', 'LI2405', (concat('DocRefId=', .)))"/> DocRefId must match the format 'LI' + 4-digit year + '.' + GUID, without spaces or special characters.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LI2406" errorType="Liechtenstein specific errors" ruleId="LI2406">
        <p class="rule">Pour une entité liechtensteinoise, l'élément TIN (issuedBy = « LI ») doit correspondre au PEID, c'est-à-dire comporter exactement 7 chiffres.</p>
        <p class="description">For a Liechtenstein entity, the TIN (issuedBy = 'LI') must be the PEID, i.e. contain exactly 7 digits (STV XML-Zusatzspezifikation GIR §2.6.1).</p>
        <rule context="g:TIN[@issuedBy = 'LI']">
            <let name="ids" value="(
                concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                concat('TIN=', .)
            )"/>
            <assert test="matches(normalize-space(.), '^[0-9]{7}$')">
                <value-of select="f:prefix('Liechtenstein specific errors', 'TIN', 'LI2406', $ids)"/> A Liechtenstein TIN (issuedBy = 'LI') must contain exactly 7 digits (PEID).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LI2407" errorType="Liechtenstein specific errors" ruleId="LI2407">
        <p class="rule">Si MessageTypeIndic = « GIR101 », seules des données OECD1 (New Data) sont permises. Si MessageTypeIndic = « GIR102 », seules des données OECD2/OECD3 (Corrected/Deletion) sont permises.</p>
        <p class="description">When MessageTypeIndic = 'GIR101' the file may only contain OECD1 (New Data) data. When MessageTypeIndic = 'GIR102' the file may only contain OECD2/OECD3 (Corrected/Deletion) data. The OECD0 resend option at FilingInfo level remains allowed (STV XML-Zusatzspezifikation GIR §2.4.4).</p>
        <rule context="g:GLOBE_OECD">
            <assert test="not(g:MessageSpec/g:MessageTypeIndic = 'GIR101') or not(.//stf:DocTypeIndic[. = ('OECD2', 'OECD3')])">
                <value-of select="f:prefix('Liechtenstein specific errors', 'MessageTypeIndic', 'LI2407', (concat('MessageTypeIndic=', g:MessageSpec/g:MessageTypeIndic)))"/> A 'GIR101' message may only contain OECD1 (New Data). OECD2/OECD3 data is not allowed.
            </assert>
            <assert test="not(g:MessageSpec/g:MessageTypeIndic = 'GIR102') or not(.//stf:DocTypeIndic[. = 'OECD1'])">
                <value-of select="f:prefix('Liechtenstein specific errors', 'MessageTypeIndic', 'LI2407', (concat('MessageTypeIndic=', g:MessageSpec/g:MessageTypeIndic)))"/> A 'GIR102' message may only contain OECD2/OECD3 (Corrected/Deletion) data. OECD1 data is not allowed.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LLV001" errorType="Liechtenstein specific errors" ruleId="LLV001">
        <p class="rule">Une même XML ne peut pas mélanger des données de production et des données de test (No mix of production and test data in one file).</p>
        <p class="description">A single XML file must not mix production data (OECD0/OECD1/OECD2/OECD3) and test data (OECD10/OECD11/OECD12/OECD13) — LIDES file error LLV001 (STV XML-Zusatzspezifikation GIR §2.11.1).</p>
        <rule context="g:GLOBE_OECD">
            <assert test="not(.//stf:DocTypeIndic[. = ('OECD0', 'OECD1', 'OECD2', 'OECD3')]) or not(.//stf:DocTypeIndic[. = ('OECD10', 'OECD11', 'OECD12', 'OECD13')])">
                <value-of select="f:prefix('Liechtenstein specific errors', 'DocTypeIndic', 'LLV001', ())"/> Production data (OECD0-3) and test data (OECD10-13) must not be mixed in the same file.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LLV003" errorType="Liechtenstein specific errors" ruleId="LLV003">
        <p class="rule">Les messages avec MessageTypeIndic « GIR103 » (NIL) ne peuvent pas être transmis à l'administration fiscale, faute de base légale au Liechtenstein.</p>
        <p class="description">Messages with MessageTypeIndic 'GIR103' (NIL report) must not be submitted to the STV: there is no legal basis in Liechtenstein for NIL GIR reports — LIDES validation LLV003 (STV XML-Zusatzspezifikation GIR §2.4.4, §2.11.2).</p>
        <rule context="g:MessageSpec">
            <assert test="g:MessageTypeIndic != 'GIR103'">
                <value-of select="f:prefix('Liechtenstein specific errors', 'MessageTypeIndic', 'LLV003', (concat('MessageTypeIndic=', g:MessageTypeIndic)))"/> A GIR103 (NIL) message must not be submitted to the STV.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LLV005" errorType="Liechtenstein specific errors" ruleId="LLV005">
        <p class="rule">Le ReportingPeriod ne peut concerner que des périodes de déclaration à partir de 2024 (à partir du 01.01.2024).</p>
        <p class="description">The ReportingPeriod may only reference reporting periods from 2024 onwards (on or after 2024-01-01) — LIDES validation LLV005 (STV XML-Zusatzspezifikation GIR §2.4.5, §2.11.2).</p>
        <rule context="g:MessageSpec/g:ReportingPeriod[. castable as xs:date]">
            <assert test="xs:date(.) ge xs:date('2024-01-01')">
                <value-of select="f:prefix('Liechtenstein specific errors', 'ReportingPeriod', 'LLV005', (concat('ReportingPeriod=', .)))"/> ReportingPeriod must be on or after 2024-01-01.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LLV28" errorType="Liechtenstein specific errors" ruleId="LLV28">
        <p class="rule">Il n'est pas permis de remplir un champ ou un élément exclusivement avec des espaces (Nur Leerzeichen sind nicht erlaubt).</p>
        <p class="description">It is not allowed to fill a field or element exclusively with whitespace — LIDES validation LLV28 (STV XML-Zusatzspezifikation GIR §2.8, §2.11.2).</p>
        <rule context="g:GLOBE_OECD//*[not(*) and string-length(.) != 0]">
            <assert test="normalize-space(.) != ''">
                <value-of select="f:prefix('Liechtenstein specific errors', 'Leerzeichen', 'LLV28', (concat('Element=', local-name(.))))"/> An element must not be filled exclusively with whitespace.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-LLV002" errorType="Liechtenstein specific errors" ruleId="LLV002" nonImplementable="true">
        <p class="rule">Les paires de caractères interdites « -- », « /* » et « &amp;# » ne sont pas autorisées dans le fichier XML.</p>
        <p class="description">The disallowed character pairs '--', '/*' and '&amp;#' must not appear in the XML file — LIDES file error LLV002. This is a raw-byte / pre-parse file check and cannot be expressed against the parsed XML document, so it is enforced outside Schematron (STV XML-Zusatzspezifikation GIR §2.7, §2.11.1).</p>
    </pattern>

    <pattern id="rule-LLV003-utf8" errorType="Liechtenstein specific errors" ruleId="LLV003" nonImplementable="true">
        <p class="rule">Le fichier XML doit être encodé en UTF-8 (Not UTF-8 Encoded).</p>
        <p class="description">The XML file must be UTF-8 encoded — LIDES file error LLV003 (Filefehler). This is a raw-byte encoding check performed before XML parsing and cannot be expressed in Schematron (STV XML-Zusatzspezifikation GIR §2.2, §2.11.1).</p>
    </pattern>

</schema>
