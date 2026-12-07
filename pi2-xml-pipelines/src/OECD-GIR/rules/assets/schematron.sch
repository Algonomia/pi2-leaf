<?xml version="1.0" encoding="UTF-8"?>
<schema xmlns="http://purl.oclc.org/dsdl/schematron"
        xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
        queryBinding="xslt3">
    <title>GIR Pillar 2 Schematron Validation Rules (60001-70124)</title>
    <ns prefix="g" uri="urn:oecd:ties:globe:v2"/>
    <ns prefix="stf" uri="urn:oecd:ties:globestf:v5"/>
    <ns prefix="iso" uri="urn:oecd:ties:isoglobetypes:v1"/>
    <ns prefix="xs"  uri="http://www.w3.org/2001/XMLSchema"/>
    <ns prefix="f"   uri="urn:local:functions"/>
    <ns prefix="map" uri="http://www.w3.org/2005/xpath-functions/map"/>

    <!-- Run-time parameters: a tax administration may read some rules differently from the OECD
         wording. Each one is a closed set of values, and the defaults are the OECD reading. An unknown
         value raises an error instead of falling back to a default.
         integerTolerance     'rounded-operands'       both sides rounded to integers, |a - e| <= |e| * 1%
                              'outward-integer-bounds' e +/- 1% (bounds rounded to 4 decimals), lower bound
                                                       rounded down and upper bound rounded up to integers
         rule70105Comparison  'exact'                  UTPRTopUpTaxCarriedForward must equal the calculation
                              'integer-tolerance'      compared with f:integersWithin1pct, like the other calculation rules
         amountPairSign       'numeric'                70114/70118/70122: one Amount strictly positive, the other strictly negative
                              'lexical'                70114/70118/70122: exactly one Amount written with a leading '-' (0 and -0 differ)
         rule60019Reference   'transmitting-country'   60019: RecJurCode must equal MessageSpec/TransmittingCountry
                              'receiving-country'      60019: RecJurCode must equal MessageSpec/ReceivingCountry -->
    <param name="integerTolerance"    as="xs:string" value="'rounded-operands'"/>
    <param name="rule70105Comparison" as="xs:string" value="'exact'"/>
    <param name="amountPairSign"      as="xs:string" value="'numeric'"/>
    <param name="rule60019Reference"  as="xs:string" value="'transmitting-country'"/>

    <!-- Read once: inside a per-node predicate, a "//" path is re-evaluated over the whole file for every node. -->
    <let name="receivingCountry"    value="//g:MessageSpec/g:ReceivingCountry"/>
    <let name="transmittingCountry" value="//g:MessageSpec/g:TransmittingCountry"/>
    <let name="reportingPeriod"     value="//g:MessageSpec/g:ReportingPeriod"/>
    <!-- 60001 / 60011: the year in MessageRefID and DocRefID is the year of ReportingPeriod (the last day of
         the period), as the "Uniqueness of MessageRefID and DocRefID" section of the GIR User Guide asks. -->
    <let name="reportingYear" value="substring(normalize-space($reportingPeriod), 1, 4)"/>
    <let name="rule60019ReferenceCountry" value="f:parameterChoice('rule60019Reference', $rule60019Reference, map{
        'transmitting-country': $transmittingCountry,
        'receiving-country':    $receivingCountry
    })"/>
    <let name="rule60019ReferenceName" value="f:parameterChoice('rule60019Reference', $rule60019Reference, map{
        'transmitting-country': 'TransmittingCountry',
        'receiving-country':    'ReceivingCountry'
    })"/>
    <xsl:key name="f:corrDocRefIdByValue" match="g:GLOBEBody/*/g:DocSpec/stf:CorrDocRefId" use="string(.)"/>

    <xsl:function name="f:parameterChoice" as="item()*">
        <xsl:param name="parameter" as="xs:string"/>
        <xsl:param name="value"     as="xs:string"/>
        <xsl:param name="options"   as="map(xs:string, item()*)"/>
        <xsl:sequence select="
            if (map:contains($options, $value)) then $options($value)
            else error(
                QName('urn:local:functions', 'f:unknownParameterValue'),
                concat('Unknown value ''', $value, ''' for schematron parameter ', $parameter,
                       '. Expected one of: ', string-join(sort(map:keys($options)), ', '), '.')
            )"/>
    </xsl:function>

    <xsl:function name="f:integersWithin1pct" as="xs:boolean">
        <xsl:param name="actual"   as="xs:double"/>
        <xsl:param name="expected" as="xs:double"/>
        <xsl:sequence select="f:parameterChoice('integerTolerance', $integerTolerance, map{
            'rounded-operands':       f:roundedOperandsWithin1pct($actual, $expected),
            'outward-integer-bounds': f:withinOutwardIntegerBounds($actual, $expected)
        })"/>
    </xsl:function>

    <xsl:function name="f:roundedOperandsWithin1pct" as="xs:boolean">
        <xsl:param name="actual"   as="xs:double"/>
        <xsl:param name="expected" as="xs:double"/>
        <xsl:variable name="a" as="xs:double" select="round($actual)"/>
        <xsl:variable name="e" as="xs:double" select="round($expected)"/>
        <xsl:sequence select="abs($a - $e) &lt;= abs($e) * 1e-2"/>
    </xsl:function>

    <!-- The 4-decimal rounding of the bounds also absorbs binary floating-point noise
         (700 * 1e-2 = 7.000000000000001 would otherwise push the upper bound to 708). -->
    <xsl:function name="f:withinOutwardIntegerBounds" as="xs:boolean">
        <xsl:param name="actual"   as="xs:double"/>
        <xsl:param name="expected" as="xs:double"/>
        <xsl:variable name="margin" as="xs:double" select="abs($expected) * 1e-2"/>
        <xsl:sequence select="
            $actual &gt;= floor(round($expected - $margin, 4))
            and $actual &lt;= ceiling(round($expected + $margin, 4))"/>
    </xsl:function>

    <xsl:function name="f:rule70105Holds" as="xs:boolean">
        <xsl:param name="actual"   as="xs:double"/>
        <xsl:param name="expected" as="xs:double"/>
        <xsl:sequence select="f:parameterChoice('rule70105Comparison', $rule70105Comparison, map{
            'exact':             $actual = $expected,
            'integer-tolerance': f:integersWithin1pct($actual, $expected)
        })"/>
    </xsl:function>

    <xsl:function name="f:amountPairHasOppositeSigns" as="xs:boolean">
        <xsl:param name="amounts" as="element()+"/>
        <xsl:sequence select="f:parameterChoice('amountPairSign', $amountPairSign, map{
            'numeric': (number($amounts[1]) &gt; 0 and number($amounts[2]) &lt; 0)
                       or (number($amounts[1]) &lt; 0 and number($amounts[2]) &gt; 0),
            'lexical': count($amounts[starts-with(normalize-space(.), '-')]) = 1
        })"/>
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

    <pattern id="rule-50001" errorType="File-level / Infrastructure" ruleId="50001" nonImplementable="true">
        <p class="rule">The receiving Competent Authority could not download the referenced file.</p>
        <p class="description">Please resubmit the file, with a new unique MessageRefID.</p>
    </pattern>

    <pattern id="rule-50002" errorType="File-level / Infrastructure" ruleId="50002" nonImplementable="true">
        <p class="rule">The receiving Competent Authority could not decrypt the referenced file.</p>
        <p class="description">Please re-encrypt the file with a valid key and resubmit the file.</p>
    </pattern>

    <pattern id="rule-50003" errorType="File-level / Infrastructure" ruleId="50003" nonImplementable="true">
        <p class="rule">The receiving Competent Authority could not decompress the referenced file.</p>
        <p class="description">Please compress the file (before encrypting) and resubmit the file with a new unique MessageRefID.</p>
    </pattern>

    <pattern id="rule-50004" errorType="File-level / Infrastructure" ruleId="50004" nonImplementable="true">
        <p class="rule">The receiving Competent Authority could not validate the digital signature on the referenced file.</p>
        <p class="description">Please re-sign the file with the owner’s private key using procedures as defined in the context of the CTS.</p>
    </pattern>

    <pattern id="rule-50005" errorType="File-level / Infrastructure" ruleId="50005" nonImplementable="true">
        <p class="rule">The receiving Competent Authority detected one or more potential security threats within the decrypted version of the referenced file. Such threats include but are not limited to hyperlinks, Java script, and executable files. URLs (internet addresses) provided as plain text and not in hyperlink form should be allowed, although each Competent Authority is responsible for maintaining its own list of potential security threats.</p>
        <p class="description">Please scan the file for known threats and viruses, remove all detected threats and viruses prior to encryption and re-encrypt and resubmit the file.</p>
    </pattern>

    <pattern id="rule-50006" errorType="File-level / Infrastructure" ruleId="50006" nonImplementable="true">
        <p class="rule">The receiving Competent Authority detected one or more known viruses within the decrypted version of the referenced file.</p>
        <p class="description">Please scan the file for known threats and viruses, remove all detected threats and viruses prior to encryption, and re-encrypt and resubmit the file.</p>
    </pattern>

    <pattern id="rule-50007" errorType="File-level / Infrastructure" ruleId="50007" nonImplementable="true">
        <!-- XSD validation is handled separately by xmllint. -->
        <p class="rule">The referenced file failed validation against the GIR XML Schema.</p>
        <p class="description">Please re-validate the file against the GIR XML Schema, resolve any validation errors, and re- encrypt and resubmit the file.</p>
    </pattern>

    <pattern id="rule-50008" errorType="File-level / Infrastructure" ruleId="50008" nonImplementable="true">
        <p class="rule">The referenced file was received in a test environment with one or more records having a DocTypeIndic value in the range OECD0-OECD3. These DocTypeIndic values indicate data in this file may have been intended as a valid file submission. Messages received in test environments are not accepted by the receiving Competent Authority as a valid file submission. Submissions to the test environment should only include records with DocTypeIndic in the range OECD10-OECD13, indicating test files.</p>
        <p class="description">If this file was intended to be submitted as a valid file, please resubmit with DocTypeIndic values in the range OECD0-OECD3. [If this file was intended as a test file, please correct the DocTypeIndic for all records and resubmit to the CTS test link.]</p>
    </pattern>

    <pattern id="rule-50009" errorType="File-level / Infrastructure" ruleId="50009" nonImplementable="true">
        <!-- Environment-level check (production vs test). -->
        <p class="rule">The referenced file contains one or more records with a DocTypeIndic value in the range OECD10-OECD13, indicating test data. As a result, the receiving Competent Authority cannot accept this file as a valid GIR submission.</p>
        <p class="description">If this file was intended to be submitted as a valid GIR file, please resubmit with DocTypeIndic values in the range OECD0-OECD3 .</p>
    </pattern>

    <pattern id="rule-50010" errorType="File-level / Infrastructure" ruleId="50010" nonImplementable="true">
        <p class="rule">The records contained in the payload file are not meant for the receiving Competent Authority, but should have been provided to another jurisdiction.</p>
        <p class="description">The file is to be immediately deleted by the initial, erroneous receiver and that receiving Competent Authority will promptly notify the sending Competent Authority about the erroneous transmission through the GIR Status Message XML Schema.</p>
    </pattern>

    <pattern id="rule-50011" errorType="File-level / Infrastructure" ruleId="50011" nonImplementable="true">
        <p class="rule">The recipient has detected one or more of the following errors: Data packet transmitted with ECB cipher mode (or any cipher mode other than CBC) Data packet does not include IV in Key File Combined (IV and AES) data packet key size is not 48 bytes Data packet does not contain the concatenated Key and IV.</p>
        <p class="description">The sending Competent Authority should resend the file (newly encrypted, with a new unique MessageRefID and with the correct AES key size).</p>
    </pattern>

    <pattern id="rule-60001" errorType="Severe record errors" ruleId="60001">
        <p class="rule">The MessageRefId must be in the correct format: [CountryCode of the sending jurisdiction][ReportingPeriod][CountryCode of the receiving jurisdiction][UniqueID]</p>
        <p class="description">The structure of the MessageRefID is not in the correct format. Please ensure the MessageRefID follows structure defined in the GIR User Guide, and resubmit the file.</p>
        <rule context="g:MessageSpec/g:MessageRefId">
            <assert test="matches(., '^[A-Z]{2}\d{4}[A-Z]{2}.+$')">
                <value-of select="f:prefix('Severe record errors', 'MessageSpec', '60001', (
                    concat('MessageRefId=', .)
                ))"/> MessageRefId must follow the format: country code (2 letters), reporting year (4 digits), country code (2 letters), then a unique identifier.
            </assert>
            <assert test="not(matches(., '^[A-Z]{2}\d{4}[A-Z]{2}.+$'))
                          or (substring(., 1, 2) = normalize-space($transmittingCountry)
                              and substring(., 3, 4) = $reportingYear
                              and substring(., 7, 2) = normalize-space($receivingCountry))">
                <value-of select="f:prefix('Severe record errors', 'MessageSpec', '60001', (
                    concat('MessageRefId=', .),
                    concat('TransmittingCountry=', $transmittingCountry),
                    concat('ReportingPeriod=', $reportingPeriod),
                    concat('ReceivingCountry=', $receivingCountry)
                ))"/> MessageRefId must start with the TransmittingCountry (<value-of select="$transmittingCountry"/>), the reporting year (<value-of select="$reportingYear"/>) and the ReceivingCountry (<value-of select="$receivingCountry"/>), followed by a unique identifier.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60002" errorType="Severe record errors" ruleId="60002" nonImplementable="true">
        <p class="rule">The GIR Message Header has a duplicate MessageRefID value that was received on a previous file.</p>
        <p class="description">Please replace the MessageRefID field value with a new unique value (not containing all blanks), and resubmit the file.</p>
    </pattern>

    <pattern id="rule-60003" errorType="Severe record errors" ruleId="60003">
        <p class="rule">The ReportingPeriod YYYY value must be less than or equal to current year</p>
        <p class="description">Reporting period year must be less than or equal to current year.</p>
        <rule context="g:MessageSpec/g:ReportingPeriod[. castable as xs:date]">
            <assert test="year-from-date(xs:date(.)) &lt;= year-from-date(current-date())">
                <value-of select="f:prefix('Severe record errors', 'MessageSpec', '60003', (
                    concat('MessageRefId=', ../g:MessageRefId)
                ))"/> The ReportingPeriod year must be less than or equal to the current year.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60004" errorType="Severe record errors" ruleId="60004">
        <p class="rule">A message can contain either new records (OECD1) or corrections (OECD2 or OECD3), but should not contain a mixture of both.</p>
        <p class="description">This message contains a mix of new records (OECD1) and corrections (OECD2/OECD3). Please ensure the DocTypeIndic elements contain either new records (OECD1) or corrections (OECD2 or OECD3), but not a mixture of both.</p>
        <rule context="g:GLOBEBody">
            <assert test="not(
              (   g:FilingInfo/g:DocSpec/stf:DocTypeIndic = 'OECD1'
               or g:GeneralSection/g:DocSpec/stf:DocTypeIndic = 'OECD1'
               or g:Summary/g:DocSpec/stf:DocTypeIndic = 'OECD1'
               or g:JurisdictionSection/g:DocSpec/stf:DocTypeIndic = 'OECD1'
               or g:UTPRAttribution/g:DocSpec/stf:DocTypeIndic = 'OECD1'
              )
              and
              (   g:FilingInfo/g:DocSpec/stf:DocTypeIndic[. = 'OECD2' or . = 'OECD3']
               or g:GeneralSection/g:DocSpec/stf:DocTypeIndic[. = 'OECD2' or . = 'OECD3']
               or g:Summary/g:DocSpec/stf:DocTypeIndic[. = 'OECD2' or . = 'OECD3']
               or g:JurisdictionSection/g:DocSpec/stf:DocTypeIndic[. = 'OECD2' or . = 'OECD3']
               or g:UTPRAttribution/g:DocSpec/stf:DocTypeIndic[. = 'OECD2' or . = 'OECD3']
              )
            )">
                <value-of select="f:prefix('Severe record errors', 'GLOBEBody', '60004', (
                    concat('MessageRefId=', ancestor-or-self::g:GLOBE_OECD/g:MessageSpec/g:MessageRefId)
                ))"/> A message must not mix new records (OECD1) with corrections/deletions (OECD2/OECD3). All DocTypeIndic values must be either OECD1, or OECD2/OECD3.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60005" errorType="Severe record errors" ruleId="60005" nonImplementable="true">
        <!-- Requires lookup of which sub-section the prior DocRefId belongs to. -->
        <p class="rule">When DocTypeIndic is OECD2 or OECD3, the record must concern the same sub section (FilingInfo, General section, Summary, JuridictionSection or UTPRAttribution) as the CorrDocRefId.</p>
        <p class="description">The correction or deletion refers to a record of an other sub section.</p>
    </pattern>

    <pattern id="rule-60006" errorType="Severe record errors" ruleId="60006">
        <p class="rule">The same DocRefID cannot be corrected or deleted twice in the same message.</p>
        <p class="description">The same DocRefID cannot be corrected or deleted twice in the same message, therefore each CorrDocRefID must be unique within the same message.</p>
        <rule context="g:GLOBEBody/*/g:DocSpec/stf:CorrDocRefId">
            <assert test="empty(key('f:corrDocRefIdByValue', string(.)) except .)">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60006', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('CorrDocRefId=', .)
                ))"/> CorrDocRefId '<value-of select="."/>' appears more than once in the message. A given DocRefId may only be corrected or deleted once per message.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60007" errorType="Severe record errors" ruleId="60007" nonImplementable="true">
        <!-- Requires database of all prior DocRefIds. -->
        <p class="rule">The DocRefID is already used for another record.</p>
        <p class="description">The provided DocRefID has already been used for a pre-existing record, please relodge and ensure that the provided DocRefID is in accordance with the OECD GIR XML Schema User Guide and is 'unique in time and space'.</p>
    </pattern>

    <pattern id="rule-60008" errorType="Severe record errors" ruleId="60008" nonImplementable="true">
        <!-- Requires database of existing DocRefIds. -->
        <p class="rule">The CorrDocRefId refers to an unknown record.</p>
        <p class="description">The CorrDocRefId provided does not match to an existing record of a DocRefId, please relodge the file and ensure that the CorrDocRefId is an exact match to the DocRefId of the element which is subject to a correction</p>
    </pattern>

    <pattern id="rule-60009" errorType="Severe record errors" ruleId="60009" nonImplementable="true">
        <!-- Requires version tracking across submissions. -->
        <p class="rule">The CorrDocRefID must relate to the latest instance of the DocRefID. The CorrDocRefID cannot reference an invalidated or outdated version of the DocRefID (i.e. CorrDocRefID refers to the DocRefID of the original record, while a subsequent correction has been received which has a new DocRefID/CorrDocRefID)</p>
        <p class="description">The corrected record is no longer valid (invalidated or outdated by a previous correction message). As a consequence, no further information should have been received on this version of the record.</p>
    </pattern>

    <pattern id="rule-60010" errorType="Severe record errors" ruleId="60010" nonImplementable="true">
        <!-- Requires database of prior sub-section deletion history. -->
        <p class="rule">The FilingInfo cannot be deleted without deleting all related GeneralSection,Summary, JurisdictionSection and UTPRAttribution records</p>
        <p class="description">To delete the FilingInfo please ensure that a deletion request has been sent for all associated GeneralSection, Summary, JurisdictionSection and UTPRAttribution records.</p>
    </pattern>

    <pattern id="rule-60011" errorType="Severe record errors" ruleId="60011">
        <p class="rule">The DocRefId must be in the correct format: [CountryCode of the sending jurisdiction][ReportingYear][UniqueID]</p>
        <p class="description">The structure of the DocRefId is not in the correct format.</p>
        <rule context="g:GLOBEBody//stf:DocRefId">
            <assert test="matches(., '^[A-Z]{2}\d{4}.+$')">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60011', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('DocRefId=', .)
                ))"/> The DocRefId must follow the format: country code (2 uppercase letters) followed by the reporting year (4 digits) and a unique identifier.
            </assert>
            <assert test="not(matches(., '^[A-Z]{2}\d{4}.+$'))
                          or (substring(., 1, 2) = normalize-space($transmittingCountry)
                              and substring(., 3, 4) = $reportingYear)">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60011', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('DocRefId=', .),
                    concat('TransmittingCountry=', $transmittingCountry),
                    concat('ReportingPeriod=', $reportingPeriod)
                ))"/> DocRefId must start with the TransmittingCountry (<value-of select="$transmittingCountry"/>) and the reporting year (<value-of select="$reportingYear"/>), followed by a unique identifier.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60012-filinginfo" errorType="Severe record errors" ruleId="60012">
        <p class="rule">When DocTypeIndic is OECD1 or OECD0, the CorrDocRefId field must be omitted.</p>
        <p class="description">When an element has DocTypeIndic of OECD1 or OECD0, which indicates that a new lodgment or a resend is being made, the CorrDocRefId field must not be completed.</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:DocSpec">
            <assert test="if (stf:DocTypeIndic = 'OECD0' or stf:DocTypeIndic = 'OECD1') then not(stf:CorrDocRefId) else true()">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60012', (
                    'Section=FilingInfo',
                    concat('DocRefId=', stf:DocRefId)
                ))"/> When DocTypeIndic is OECD0 (resend) or OECD1 (new record) for FilingInfo, CorrDocRefId must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60012-generalsection" errorType="Severe record errors" ruleId="60012">
        <p class="rule">When DocTypeIndic is OECD1 or OECD0, the CorrDocRefId field must be omitted.</p>
        <p class="description">When an element has DocTypeIndic of OECD1 or OECD0, which indicates that a new lodgment or a resend is being made, the CorrDocRefId field must not be completed.</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:DocSpec">
            <assert test="if (stf:DocTypeIndic = 'OECD0' or stf:DocTypeIndic = 'OECD1') then not(stf:CorrDocRefId) else true()">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60012', (
                    'Section=GeneralSection',
                    concat('DocRefId=', stf:DocRefId)
                ))"/> When the GeneralSection DocTypeIndic is OECD0 (resend) or OECD1 (new record), CorrDocRefId must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60012-summary" errorType="Severe record errors" ruleId="60012">
        <p class="rule">When DocTypeIndic is OECD1 or OECD0, the CorrDocRefId field must be omitted.</p>
        <p class="description">When an element has DocTypeIndic of OECD1 or OECD0, which indicates that a new lodgment or a resend is being made, the CorrDocRefId field must not be completed.</p>
        <rule context="g:GLOBEBody/g:Summary/g:DocSpec">
            <assert test="if (stf:DocTypeIndic = 'OECD0' or stf:DocTypeIndic = 'OECD1') then not(stf:CorrDocRefId) else true()">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60012', (
                    'Section=Summary',
                    concat('DocRefId=', stf:DocRefId)
                ))"/> When the Summary DocTypeIndic is OECD0 (resend) or OECD1 (new record), CorrDocRefId must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60012-jurisdictionsection" errorType="Severe record errors" ruleId="60012">
        <p class="rule">When DocTypeIndic is OECD1 or OECD0, the CorrDocRefId field must be omitted.</p>
        <p class="description">When an element has DocTypeIndic of OECD1 or OECD0, which indicates that a new lodgment or a resend is being made, the CorrDocRefId field must not be completed.</p>
        <rule context="g:GLOBEBody/g:JurisdictionSection/g:DocSpec">
            <assert test="if (stf:DocTypeIndic = 'OECD0' or stf:DocTypeIndic = 'OECD1') then not(stf:CorrDocRefId) else true()">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60012', (
                    'Section=JurisdictionSection',
                    concat('DocRefId=', stf:DocRefId)
                ))"/> When the JurisdictionSection DocTypeIndic is OECD0 (resend) or OECD1 (new record), CorrDocRefId must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60012-utprattribution" errorType="Severe record errors" ruleId="60012">
        <p class="rule">When DocTypeIndic is OECD1 or OECD0, the CorrDocRefId field must be omitted.</p>
        <p class="description">When an element has DocTypeIndic of OECD1 or OECD0, which indicates that a new lodgment or a resend is being made, the CorrDocRefId field must not be completed.</p>
        <rule context="g:GLOBEBody/g:UTPRAttribution/g:DocSpec">
            <assert test="if (stf:DocTypeIndic = 'OECD0' or stf:DocTypeIndic = 'OECD1') then not(stf:CorrDocRefId) else true()">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60012', (
                    'Section=UTPRAttribution',
                    concat('DocRefId=', stf:DocRefId)
                ))"/> When the UTPRAttribution DocTypeIndic is OECD0 (resend) or OECD1 (new record), CorrDocRefId must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60013" errorType="Severe record errors" ruleId="60013">
        <p class="rule">The Resend option may only be used with respect to the FilingInfo element. The value of OECD0 is not an acceptable input in the DocTypeIndic for the GeneralSection, Summary, JurisdictionSection, UTPRAttribution</p>
        <p class="description">OECD0 is only a valid input for the DocTypeIndic of the FilingInfo and should not be used for any other element.</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:DocSpec/stf:DocTypeIndic |
                       g:GLOBEBody/g:Summary/g:DocSpec/stf:DocTypeIndic |
                       g:GLOBEBody/g:JurisdictionSection/g:DocSpec/stf:DocTypeIndic |
                       g:GLOBEBody/g:UTPRAttribution/g:DocSpec/stf:DocTypeIndic">
            <assert test=". != 'OECD0'">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60013', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('DocRefId=', ../stf:DocRefId)
                ))"/> OECD0 (resend) is only allowed for FilingInfo DocTypeIndic. It cannot be used for GeneralSection, Summary, JurisdictionSection, or UTPRAttribution.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60014" errorType="Severe record errors" ruleId="60014" nonImplementable="true">
        <!-- Requires database of prior FilingInfo with version state. -->
        <p class="rule">When the DocTypeIndic is OECD0 for the FilingInfo, The DocRefID must be the same as the DocRefID that was used for the latest version of the FilingInfo</p>
        <p class="description">An unknown or invalid DocRefID was specified for the Resend option (OECD0).</p>
    </pattern>

    <pattern id="rule-60015-filinginfo" errorType="Severe record errors" ruleId="60015">
        <p class="rule">The corrected element does not specify any CorrDocRefId (OECD2/3 without CorrDocRefId data).</p>
        <p class="description">When DocTypeIndic is "OECD2" or "OECD3", CorrDocRefId must be provided.</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:DocSpec/stf:DocTypeIndic[. = 'OECD2' or . = 'OECD3']">
            <assert test="../stf:CorrDocRefId">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60015', (
                    'Section=FilingInfo',
                    concat('DocRefId=', ../stf:DocRefId)
                ))"/> For a correction or deletion (OECD2/OECD3) in FilingInfo, CorrDocRefId must be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60015-generalsection" errorType="Severe record errors" ruleId="60015">
        <p class="rule">The corrected element does not specify any CorrDocRefId (OECD2/3 without CorrDocRefId data).</p>
        <p class="description">When DocTypeIndic is "OECD2" or "OECD3", CorrDocRefId must be provided.</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:DocSpec/stf:DocTypeIndic[. = 'OECD2' or . = 'OECD3']">
            <assert test="../stf:CorrDocRefId">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60015', (
                    'Section=GeneralSection',
                    concat('DocRefId=', ../stf:DocRefId)
                ))"/> For a correction or deletion (OECD2/OECD3) in GeneralSection, CorrDocRefId must be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60015-summary" errorType="Severe record errors" ruleId="60015">
        <p class="rule">The corrected element does not specify any CorrDocRefId (OECD2/3 without CorrDocRefId data).</p>
        <p class="description">When DocTypeIndic is "OECD2" or "OECD3", CorrDocRefId must be provided.</p>
        <rule context="g:GLOBEBody/g:Summary/g:DocSpec/stf:DocTypeIndic[. = 'OECD2' or . = 'OECD3']">
            <assert test="../stf:CorrDocRefId">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60015', (
                    'Section=Summary',
                    concat('DocRefId=', ../stf:DocRefId)
                ))"/> For a correction or deletion (OECD2/OECD3) in Summary, CorrDocRefId must be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60015-jurisdictionsection" errorType="Severe record errors" ruleId="60015">
        <p class="rule">The corrected element does not specify any CorrDocRefId (OECD2/3 without CorrDocRefId data).</p>
        <p class="description">When DocTypeIndic is "OECD2" or "OECD3", CorrDocRefId must be provided.</p>
        <rule context="g:GLOBEBody/g:JurisdictionSection/g:DocSpec/stf:DocTypeIndic[. = 'OECD2' or . = 'OECD3']">
            <assert test="../stf:CorrDocRefId">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60015', (
                    'Section=JurisdictionSection',
                    concat('DocRefId=', ../stf:DocRefId)
                ))"/> For a correction or deletion (OECD2/OECD3) in JurisdictionSection, CorrDocRefId must be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60015-utprattribution" errorType="Severe record errors" ruleId="60015">
        <p class="rule">The corrected element does not specify any CorrDocRefId (OECD2/3 without CorrDocRefId data).</p>
        <p class="description">When DocTypeIndic is "OECD2" or "OECD3", CorrDocRefId must be provided.</p>
        <rule context="g:GLOBEBody/g:UTPRAttribution/g:DocSpec/stf:DocTypeIndic[. = 'OECD2' or . = 'OECD3']">
            <assert test="../stf:CorrDocRefId">
                <value-of select="f:prefix('Severe record errors', 'DocSpec', '60015', (
                    'Section=UTPRAttribution',
                    concat('DocRefId=', ../stf:DocRefId)
                ))"/> For a correction or deletion (OECD2/OECD3) in UTPRAttribution, CorrDocRefId must be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60016" errorType="Severe record errors" ruleId="60016">
        <p class="rule">If the value of FilingInfo Doctypelndic element is OECD0, if General Section is provided, the value of GeneralSection DocTypeIndic element must not be OECD1.</p>
        <p class="description">A new General Section can't be filed if one already exists. Please process with a correction or deletion if the General Section has to be modified.</p>
        <rule context="g:GLOBEBody[g:FilingInfo/g:DocSpec/stf:DocTypeIndic = 'OECD0' and g:GeneralSection]">
            <assert test="g:GeneralSection/g:DocSpec/stf:DocTypeIndic != 'OECD1'">
                <value-of select="f:prefix('Severe record errors', 'GLOBEBody', '60016', (
                    concat('FilingInfo DocRefId=', g:FilingInfo/g:DocSpec/stf:DocRefId),
                    concat('GeneralSection DocRefId=', g:GeneralSection/g:DocSpec/stf:DocRefId)
                ))"/> When the FilingInfo DocTypeIndic is OECD0 and a GeneralSection is provided, the GeneralSection DocTypeIndic must not be OECD1. A new General Section cannot be filed if one already exists. Use a correction or deletion.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60017" errorType="Severe record errors" ruleId="60017">
        <p class="rule">If the value of FilingInfo Doctypelndic element is OECD1, the GeneralSection must be provided.</p>
        <p class="description">Each new GIR filing must contain a General Section.</p>
        <rule context="g:GLOBEBody[g:FilingInfo/g:DocSpec/stf:DocTypeIndic = 'OECD1']">
            <assert test="g:GeneralSection">
                <value-of select="f:prefix('Severe record errors', 'GLOBEBody', '60017', (
                    concat('FilingInfo DocRefId=', g:FilingInfo/g:DocSpec/stf:DocRefId)
                ))"/> When the FilingInfo DocTypeIndic is OECD1 (new lodgement), the GeneralSection must be provided. Each new GIR filing must contain a General Section.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60018-generalsection" errorType="Severe record errors" ruleId="60018">
        <p class="rule">At least one Country ISO Code in RecJurCode must be the same as the ReceivingCountry.</p>
        <p class="description">At least one Country ISO Code in RecJurCode must be the same as the ReceivingCountry.</p>
        <rule context="g:GeneralSection">
            <assert test="g:RecJurCode[. = $receivingCountry]">
                <value-of select="f:prefix('Severe record errors', 'RecJurCode', '60018', (
                    concat('GeneralSection DocRefId=', g:DocSpec/stf:DocRefId)
                ))"/> At least one RecJurCode in GeneralSection must match ReceivingCountry (<value-of select="$receivingCountry"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60018-summary" errorType="Severe record errors" ruleId="60018">
        <p class="rule">At least one Country ISO Code in RecJurCode must be the same as the ReceivingCountry.</p>
        <p class="description">At least one Country ISO Code in RecJurCode must be the same as the ReceivingCountry.</p>
        <rule context="g:Summary">
            <assert test="g:RecJurCode[. = $receivingCountry]">
                <value-of select="f:prefix('Severe record errors', 'RecJurCode', '60018', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId)
                ))"/> At least one RecJurCode in Summary must match ReceivingCountry (<value-of select="$receivingCountry"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60018-jurisdictionsection" errorType="Severe record errors" ruleId="60018">
        <p class="rule">At least one Country ISO Code in RecJurCode must be the same as the ReceivingCountry.</p>
        <p class="description">At least one Country ISO Code in RecJurCode must be the same as the ReceivingCountry.</p>
        <rule context="g:JurisdictionSection">
            <assert test="g:RecJurCode[. = $receivingCountry]">
                <value-of select="f:prefix('Severe record errors', 'RecJurCode', '60018', (
                    concat('JurisdictionSection DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction)
                ))"/> At least one RecJurCode in JurisdictionSection must match ReceivingCountry (<value-of select="$receivingCountry"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60018-utprattribution" errorType="Severe record errors" ruleId="60018">
        <p class="rule">At least one Country ISO Code in RecJurCode must be the same as the ReceivingCountry.</p>
        <p class="description">At least one Country ISO Code in RecJurCode must be the same as the ReceivingCountry.</p>
        <rule context="g:UTPRAttribution">
            <assert test="g:RecJurCode[. = $receivingCountry]">
                <value-of select="f:prefix('Severe record errors', 'RecJurCode', '60018', (
                    concat('UTPRAttribution DocRefId=', g:DocSpec/stf:DocRefId)
                ))"/> At least one RecJurCode in UTPRAttribution must match ReceivingCountry (<value-of select="$receivingCountry"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60019-generalsection" errorType="Severe record errors" ruleId="60019">
        <p class="rule">Where the Role of the Filing CE is GIR403, GIR404, GIR405, then the GIR is only a local lodgement and must not be exchanged.</p>
        <p class="description">The RecJurCode should be (name of the local jurisdiction) as the FilingCE role provide suggests that the GIR is only a local lodgment and must not be exchanged.</p>
        <rule context="g:GeneralSection[ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR403'
                                    or ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR404'
                                    or ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR405']
                       /g:RecJurCode">
            <assert test=". = $rule60019ReferenceCountry">
                <value-of select="f:prefix('Severe record errors', 'RecJurCode', '60019', (
                    concat('GeneralSection DocRefId=', ../g:DocSpec/stf:DocRefId),
                    concat('RecJurCode=', .)
                ))"/> When FilingCE Role is GIR403, GIR404, or GIR405 (local filing), RecJurCode must match <value-of select="$rule60019ReferenceName"/> (<value-of select="$rule60019ReferenceCountry"/>). Found: <value-of select="."/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60019-summary" errorType="Severe record errors" ruleId="60019">
        <p class="rule">Where the Role of the Filing CE is GIR403, GIR404, GIR405, then the GIR is only a local lodgement and must not be exchanged.</p>
        <p class="description">The RecJurCode should be (name of the local jurisdiction) as the FilingCE role provide suggests that the GIR is only a local lodgment and must not be exchanged.</p>
        <rule context="g:Summary[ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR403'
                              or ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR404'
                              or ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR405']
                       /g:RecJurCode">
            <assert test=". = $rule60019ReferenceCountry">
                <value-of select="f:prefix('Severe record errors', 'RecJurCode', '60019', (
                    concat('Summary DocRefId=', ../g:DocSpec/stf:DocRefId),
                    concat('RecJurCode=', .)
                ))"/> When FilingCE Role is GIR403, GIR404, or GIR405 (local filing), RecJurCode must match <value-of select="$rule60019ReferenceName"/> (<value-of select="$rule60019ReferenceCountry"/>). Found: <value-of select="."/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60019-jurisdictionsection" errorType="Severe record errors" ruleId="60019">
        <p class="rule">Where the Role of the Filing CE is GIR403, GIR404, GIR405, then the GIR is only a local lodgement and must not be exchanged.</p>
        <p class="description">The RecJurCode should be (name of the local jurisdiction) as the FilingCE role provide suggests that the GIR is only a local lodgment and must not be exchanged.</p>
        <rule context="g:JurisdictionSection[ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR403'
                                         or ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR404'
                                         or ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR405']
                       /g:RecJurCode">
            <assert test=". = $rule60019ReferenceCountry">
                <value-of select="f:prefix('Severe record errors', 'RecJurCode', '60019', (
                    concat('JurisdictionSection DocRefId=', ../g:DocSpec/stf:DocRefId),
                    string(../g:Jurisdiction),
                    concat('RecJurCode=', .)
                ))"/> When FilingCE Role is GIR403, GIR404, or GIR405 (local filing), RecJurCode must match <value-of select="$rule60019ReferenceName"/> (<value-of select="$rule60019ReferenceCountry"/>). Found: <value-of select="."/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60019-utprattribution" errorType="Severe record errors" ruleId="60019">
        <p class="rule">Where the Role of the Filing CE is GIR403, GIR404, GIR405, then the GIR is only a local lodgement and must not be exchanged.</p>
        <p class="description">The RecJurCode should be (name of the local jurisdiction) as the FilingCE role provide suggests that the GIR is only a local lodgment and must not be exchanged.</p>
        <rule context="g:UTPRAttribution[ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR403'
                                     or ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR404'
                                     or ancestor::g:GLOBEBody/g:FilingInfo/g:FilingCE/g:Role = 'GIR405']
                       /g:RecJurCode">
            <assert test=". = $rule60019ReferenceCountry">
                <value-of select="f:prefix('Severe record errors', 'RecJurCode', '60019', (
                    concat('UTPRAttribution DocRefId=', ../g:DocSpec/stf:DocRefId),
                    concat('RecJurCode=', .)
                ))"/> When FilingCE Role is GIR403, GIR404, or GIR405 (local filing), RecJurCode must match <value-of select="$rule60019ReferenceName"/> (<value-of select="$rule60019ReferenceCountry"/>). Found: <value-of select="."/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60020" errorType="Severe record errors" ruleId="60020">
        <p class="rule">Period start date must not be later than the Period end date</p>
        <p class="description">Period start date must be earlier than or same as Period end date.</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:Period/g:Start[. castable as xs:date][../g:End castable as xs:date]">
            <assert test="xs:date(.) &lt;= xs:date(../g:End)">
                <value-of select="f:prefix('Severe record errors', 'FilingInfo', '60020', (
                    concat('FilingInfo DocRefId=', ancestor::g:FilingInfo/g:DocSpec/stf:DocRefId)
                ))"/> The Period start date (<value-of select="."/>) must be earlier than or equal to the Period end date (<value-of select="../g:End"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60021" errorType="Severe record errors" ruleId="60021">
        <p class="rule">Reporting Period End Date must not be later than the Reporting Period in the Message Header.</p>
        <p class="description">The Reporting Period End Date must not be a date which is beyond the ReportingPeriod date in the MessageHeader</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:Period/g:End[. castable as xs:date]">
            <assert test="if ($reportingPeriod castable as xs:date) then xs:date(.) &lt;= xs:date($reportingPeriod) else true()">
                <value-of select="f:prefix('Severe record errors', 'FilingInfo', '60021', (
                    concat('FilingInfo DocRefId=', ancestor::g:FilingInfo/g:DocSpec/stf:DocRefId)
                ))"/> The Period end date (<value-of select="."/>) must not be later than the MessageSpec ReportingPeriod (<value-of select="$reportingPeriod"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60022" errorType="Severe record errors" ruleId="60022">
        <p class="rule">When the role is GIR401, the FilingCE TIN should match at least one of the TINs provided in the ID of the UPE element, whether it is OtherUPE or ExcludedUPE</p>
        <p class="description">When the UPE is lodging the GIR, then the contents of the FilingCE must match at least one of the TINs provided in the UPE element (either the OtherUPE or ExcludedUPE)</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:FilingCE[g:Role = 'GIR401']/g:TIN">
            <assert test="//g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:TIN[text() = current()/text()]
                        or //g:CorporateStructure/g:UPE/g:ExcludedUPE/g:ID/g:TIN[text() = current()/text()]">
                <value-of select="f:prefix('Severe record errors', 'FilingInfo', '60022', (
                    concat('FilingInfo DocRefId=', ancestor::g:FilingInfo/g:DocSpec/stf:DocRefId),
                    concat('FilingCE TIN=', .)
                ))"/> When Role is GIR401 (UPE), the FilingCE TIN (<value-of select="."/>) must match a TIN declared in OtherUPE/ID or ExcludedUPE/ID.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60023" errorType="Severe record errors" ruleId="60023">
        <p class="rule">The ResCountryCode of the FilingCE must match to the TransmittingCountry</p>
        <p class="description">The ResCountryCode of the FilingCE must match to the TransmittingCountry</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:FilingCE/g:ResCountryCode">
            <assert test=". = $transmittingCountry">
                <value-of select="f:prefix('Severe record errors', 'FilingInfo', '60023', (
                    concat('FilingInfo DocRefId=', ancestor::g:FilingInfo/g:DocSpec/stf:DocRefId)
                ))"/> The FilingCE ResCountryCode (<value-of select="."/>) must match the MessageSpec TransmittingCountry (<value-of select="$transmittingCountry"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60024" errorType="Severe record errors" ruleId="60024">
        <p class="rule">If the Summary contains any of the following elements: SafeHarbour, ETRRange, SBIE, QDMTTut, GLoBETut, then the JurWithTaxingRights/JurisdictionName must be provided.</p>
        <p class="description">If the Summary contains any of the following elements: SafeHarbour, ETRRange, SBIE, QDMTTut, GLoBETut, then the JurWithTaxingRights/JurisdictionName must be provided.</p>
        <rule context="g:Summary[g:SafeHarbour or g:ETRRange or g:SBIE or g:QDMTTut or g:GLoBETut]">
            <assert test="g:JurWithTaxingRights">
                <value-of select="f:prefix('Severe record errors', 'Summary', '60024', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When the Summary contains SafeHarbour, ETRRange, SBIE, QDMTTut, or GLoBETut, JurWithTaxingRights must be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60025" errorType="Severe record errors" ruleId="60025">
        <p class="rule">The ETRRate must be equal to the integer value reported at the AdjustedCoveredTax/Total element DIVIDED by the integer reported at the NetGloBEIncome/Total element. This rule does not apply if the NetGloBEIncome in the jurisdiction is zero (or negative). If AdjustedCoveredTax/Total element is not provided, then value assumed to be 0.</p>
        <p class="description">The ETRRate must equal AdjustedCoveredTax/Total (Divided by) NetGlobeIncome/Total</p>
        <rule context="g:OverallComputation[g:ETRRate]">
            <assert test="
                number(g:NetGlobeIncome/g:Total) &lt;= 0
                or format-number(number(g:AdjustedCoveredTax/g:Total) div number(g:NetGlobeIncome/g:Total), '0.0000')
                   = format-number(number(g:ETRRate), '0.0000')
            ">
                <value-of select="f:prefix('Severe record errors', 'JurisdictionSection - OverallComputation (ETR Calculation)', '60025', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction)
                ))"/> ETRRate must equal AdjustedCoveredTax/Total divided by NetGlobeIncome/Total.
                (ETRRate = <value-of select="g:ETRRate"/>,
                 AdjustedCoveredTax/Total = <value-of select="g:AdjustedCoveredTax/g:Total"/>,
                 NetGlobeIncome/Total = <value-of select="g:NetGlobeIncome/g:Total"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60026" errorType="Severe record errors" ruleId="60026">
        <p class="rule">TopUpTax must equal the following calculation: (TopUpTaxPercentage * ExcessProfits) + (NONArt.4.1.5/AdditionalTopUpTax + Art.4.1.5/AdditionalTopUpTax) - QDMTT/Amount. If any elements are not provided, these should be treated as a 0 value.</p>
        <p class="description">Note that AdditionalTopUpTax is an optional field and as such, if no AdditionalTopUpTax element is provided then the calculation should be read as: (TopUpTaxPercentage * ExcessProfits) + 0 - QDMTT/Amount</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:TopUpTax">
            <let name="expected" value="
                f:n(../g:TopUpTaxPercentage) * f:n(../g:ExcessProfits)
                + f:dsum(../g:AdditionalTopUpTax/g:NONArt4.1.5/g:AdditionalTopUpTax)
                + f:n(../g:AdditionalTopUpTax/g:Art4.1.5/g:AdditionalTopUpTax)
                - f:n(../g:QDMTT/g:Amount)
            "/>
            <assert test="f:integersWithin1pct(number(.), $expected)">
                <value-of select="f:prefix('Severe record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '60026', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction)
                ))"/> TopUpTax must equal (TopUpTaxPercentage * ExcessProfits) + AdditionalTopUpTax - QDMTT/Amount, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60027" errorType="Severe record errors" ruleId="60027">
        <p class="rule">The IIR/ParentEntity/TopUpTax integer must equal the following calculation: IIR/ParentEntity/TopUpTaxShare - IIROffSet</p>
        <p class="description">The IIR/ParentEntity/TopUpTax integer must equal the following calculation: TopUpTaxShare - IIROffSet</p>
        <rule context="g:LowTaxJurisdiction/g:LTCE/g:IIR/g:ParentEntity[g:TopUpTaxShare and g:IIROffSet]">
            <assert test="f:integersWithin1pct(number(g:TopUpTax), number(g:TopUpTaxShare) - number(g:IIROffSet))">
                <value-of select="f:prefix('Severe record errors', 'JurisdictionSection - UTPR', '60027', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction),
                    concat('LTCE TIN=', ancestor::g:LTCE/g:TIN)
                ))"/> ParentEntity TopUpTax must equal TopUpTaxShare - IIROffSet, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-60028" errorType="Severe record errors" ruleId="60028">
        <p class="rule">The Total must equal the following calculation: AdjustedFANIL/FANIL + (sum of all MainEntityPEandFTE/Additions elements) - (sum of all MainEntityPEandFTE/Reductions elements)</p>
        <p class="description">The Total must equal the following calculation: AdjustedFANIL/FANIL + (sum of all MainEntityPEandFTE/Additions elements) - (sum of all MainEntityPEandFTE/Reductions elements)</p>
        <rule context="g:CEComputation/g:AdjustedFANIL/g:Total">
            <let name="expected" value="
                f:n(../g:FANIL)
                + f:dsum(../g:Adjustment/g:MainEntityPEandFTE/g:Additions)
                - f:dsum(../g:Adjustment/g:MainEntityPEandFTE/g:Reductions)
            "/>
            <assert test="f:integersWithin1pct(number(.), $expected)">
                <value-of select="f:prefix('Severe record errors', 'CEComputation/AdjustedFANIL', '60028', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction),
                    concat('CE TIN=', ancestor::g:CEComputation/g:TIN)
                ))"/> AdjustedFANIL/Total must equal FANIL plus the sum of MainEntityPEandFTE Additions minus Reductions, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70001" errorType="Other record errors" ruleId="70001">
        <p class="rule">If TypeOfTIN is GIR3004 then TIN must contain the text 'NOTIN', flag Unknown must be TRUE and IssuedBy must not be provided</p>
        <p class="description">If TypeOfTIN is GIR3004 then TIN must contain the text 'NOTIN', flag Unknown must be TRUE and IssuedBy must not be provided</p>
        <rule context="g:TIN[@TypeOfTIN = 'GIR3004']">
            <let name="ids" value="(
                concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                concat('TIN=', .)
            )"/>
            <assert test="normalize-space(.) = 'NOTIN'">
                <value-of select="f:prefix('Other record errors', 'TIN', '70001', $ids)"/> TypeOfTIN is GIR3004: the TIN value must be 'NOTIN'.
            </assert>
            <assert test="@unknown = true()">
                <value-of select="f:prefix('Other record errors', 'TIN', '70001', $ids)"/> TypeOfTIN is GIR3004: the attribute unknown must be true.
            </assert>
            <assert test="not(@issuedBy)">
                <value-of select="f:prefix('Other record errors', 'TIN', '70001', $ids)"/> TypeOfTIN is GIR3004: the attribute issuedBy must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70002" errorType="Other record errors" ruleId="70002">
        <p class="rule">If TIN value is 'NOTIN' then TypeOfTIN must be GIR3004, flag Unknown must be TRUE and IssuedBy must not be provided.</p>
        <p class="description">If TIN value is 'NOTIN' then TypeOfTIN must be GIR3004, flag Unknown must be TRUE and IssuedBy must not be provided.</p>
        <rule context="g:TIN[normalize-space(.) = 'NOTIN']">
            <let name="ids" value="(
                concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                concat('TIN=', .)
            )"/>
            <assert test="@TypeOfTIN = 'GIR3004'">
                <value-of select="f:prefix('Other record errors', 'TIN', '70002', $ids)"/> TIN value is 'NOTIN': TypeOfTIN must be GIR3004.
            </assert>
            <assert test="@unknown = true()">
                <value-of select="f:prefix('Other record errors', 'TIN', '70002', $ids)"/> TIN value is 'NOTIN': the attribute unknown must be true.
            </assert>
            <assert test="not(@issuedBy)">
                <value-of select="f:prefix('Other record errors', 'TIN', '70002', $ids)"/> TIN value is 'NOTIN': the attribute issuedBy must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70003" errorType="Other record errors" ruleId="70003">
        <p class="rule">If flag Unknown is TRUE then TIN must be NOTIN, TypeOfTIN must be GIR3004 and IssuedBy must not be provided.</p>
        <p class="description">If flag Unknown is TRUE then TIN must be NOTIN, TypeOfTIN must be GIR3004 and IssuedBy must not be provided.</p>
        <rule context="g:TIN[@unknown = true()]">
            <let name="ids" value="(
                concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                concat('TIN=', .)
            )"/>
            <assert test="normalize-space(.) = 'NOTIN'">
                <value-of select="f:prefix('Other record errors', 'TIN', '70003', $ids)"/> unknown is true: the TIN value must be 'NOTIN'.
            </assert>
            <assert test="@TypeOfTIN = 'GIR3004'">
                <value-of select="f:prefix('Other record errors', 'TIN', '70003', $ids)"/> unknown is true: TypeOfTIN must be GIR3004.
            </assert>
            <assert test="not(@issuedBy)">
                <value-of select="f:prefix('Other record errors', 'TIN', '70003', $ids)"/> unknown is true: the attribute issuedBy must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70004" errorType="Other record errors" ruleId="70004" nonImplementable="true">
        <p class="rule">Where the TIN has the issuedby value of (local jurisdiction), then the TIN should be a valid TIN per the local jurisdiction</p>
        <p class="description">This validation is only to be applied by the jurisdiction issuing the TIN unless a TIN validation tool is available.</p>
    </pattern>

    <pattern id="rule-70005" errorType="Other record errors" ruleId="70005">
        <p class="rule">Attributes issuedBy and TypeofTIN must always be present, except that issuedBy is not required when TypeOfTIN is GIR3003 or GIR3004.</p>
        <p class="description">Attributes issuedBy and TypeofTIN must always be present, except that issuedBy is not required when TypeOfTIN is GIR3003 or GIR3004.</p>
        <rule context="g:TIN">
            <let name="ids" value="(
                concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                concat('TIN=', .)
            )"/>
            <assert test="@TypeOfTIN">
                <value-of select="f:prefix('Other record errors', 'TIN', '70005', $ids)"/> Every TIN must carry the TypeOfTIN attribute.
            </assert>
            <assert test="@issuedBy or @TypeOfTIN = 'GIR3003' or @TypeOfTIN = 'GIR3004'">
                <value-of select="f:prefix('Other record errors', 'TIN', '70005', $ids)"/> Every TIN must carry the issuedBy attribute, unless TypeOfTIN is GIR3003 or GIR3004.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70006" errorType="Other record errors" ruleId="70006">
        <p class="rule">The following TIN elements must not be completed using TypeofTIN GIR3004 and must not be flagged Unknown: GeneralSection/CorporateStructure/UPE/ExcludedUPE/ID/TIN GeneralSection/CorporateStructure/UPE/OtherUPE/ID/TIN GeneralSection/CorporateStructure/CE/ID/TIN (except when GloBEStatus contains the value of GIR316 or GIR318) GeneralSection/CorporateStructure/CE/QIIR/Exception/TIN JurisdictionSection/GLoBETax/ETR/ETRStatus/ETRComputation/CEComputation/Elections/AggregatedReporting/TaxConsolGroupTIN</p>
        <p class="description">The following TIN elements must not be completed using TypeofTIN GIR3004 and must not be flagged Unknown: GeneralSection/CorporateStructure/UPE/ExcludedUPE/ID/TIN GeneralSection/CorporateStructure/UPE/OtherUPE/ID/TIN GeneralSection/CorporateStructure/CE/ID/TIN (except when GloBEStatus contains the value of GIR316 or GIR318) GeneralSection/CorporateStructure/CE/QIIR/Exception/TIN JurisdictionSection/GLoBETax/ETRComputation/CEComputation/Elections/AggregatedReporting/TaxConsolGroupTIN</p>
        <rule context="g:CorporateStructure/g:CE/g:ID/g:TIN">
            <assert test="(not(@TypeOfTIN = 'GIR3004') and not(@unknown = true()))
                        or ../g:GlobeStatus = 'GIR316'
                        or ../g:GlobeStatus = 'GIR318'">
                <value-of select="f:prefix('Other record errors', 'TIN', '70006', (
                    'Path=CorporateStructure/CE/ID/TIN',
                    concat('TIN=', .)
                ))"/> TIN under CorporateStructure/CE/ID must not have TypeOfTIN GIR3004 or be flagged unknown, unless GlobeStatus is GIR316 (Excluded Entity) or GIR318 (Non-group Member).
            </assert>
        </rule>
        <rule context="g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:TIN">
            <let name="ids" value="(
                'Path=CorporateStructure/UPE/OtherUPE/ID/TIN',
                concat('TIN=', .)
            )"/>
            <assert test="not(@TypeOfTIN = 'GIR3004')">
                <value-of select="f:prefix('Other record errors', 'TIN', '70006', $ids)"/> TIN under CorporateStructure/UPE/OtherUPE/ID must not have TypeOfTIN GIR3004.
            </assert>
            <assert test="not(@unknown = true())">
                <value-of select="f:prefix('Other record errors', 'TIN', '70006', $ids)"/> TIN under CorporateStructure/UPE/OtherUPE/ID must not be flagged unknown.
            </assert>
        </rule>
        <rule context="g:CorporateStructure/g:UPE/g:ExcludedUPE/g:ID/g:TIN">
            <let name="ids" value="(
                'Path=CorporateStructure/UPE/ExcludedUPE/ID/TIN',
                concat('TIN=', .)
            )"/>
            <assert test="not(@TypeOfTIN = 'GIR3004')">
                <value-of select="f:prefix('Other record errors', 'TIN', '70006', $ids)"/> TIN under CorporateStructure/UPE/ExcludedUPE/ID must not have TypeOfTIN GIR3004.
            </assert>
            <assert test="not(@unknown = true())">
                <value-of select="f:prefix('Other record errors', 'TIN', '70006', $ids)"/> TIN under CorporateStructure/UPE/ExcludedUPE/ID must not be flagged unknown.
            </assert>
        </rule>
        <rule context="g:CEComputation/g:Elections/g:AggregatedReporting/g:TaxConsolGroupTIN">
            <let name="ids" value="(
                'Path=CEComputation/Elections/AggregatedReporting/TaxConsolGroupTIN',
                concat('CE TIN=', ancestor::g:CEComputation/g:TIN),
                concat('TaxConsolGroupTIN=', .)
            )"/>
            <assert test="not(@TypeOfTIN = 'GIR3004')">
                <value-of select="f:prefix('Other record errors', 'TIN', '70006', $ids)"/> TaxConsolGroupTIN must not have TypeOfTIN GIR3004.
            </assert>
            <assert test="not(@unknown = true())">
                <value-of select="f:prefix('Other record errors', 'TIN', '70006', $ids)"/> TaxConsolGroupTIN must not be flagged unknown.
            </assert>
        </rule>
        <rule context="g:CorporateStructure/g:CE/g:QIIR/g:Exception/g:TIN">
            <let name="ids" value="(
                'Path=CorporateStructure/CE/QIIR/Exception/TIN',
                concat('TIN=', .)
            )"/>
            <assert test="not(@TypeOfTIN = 'GIR3004')">
                <value-of select="f:prefix('Other record errors', 'TIN', '70006', $ids)"/> TIN under QIIR/Exception must not have TypeOfTIN GIR3004.
            </assert>
            <assert test="not(@unknown = true())">
                <value-of select="f:prefix('Other record errors', 'TIN', '70006', $ids)"/> TIN under QIIR/Exception must not be flagged unknown.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70007" errorType="Other record errors" ruleId="70007">
        <p class="rule">Where the TypeofTIN entered is GIR3003 a reference must be created in the format [P2JJYYYYMMDDCCCXXX where P2 is constant, JJ is the ISO Code of the jurisdiction of location of the Constituent Entity, YYYYMMDD refers to the date of creation of the reference, CCC is a three letter reference to the company or group, and XXX is a unique number for the entity within the GIR e.g. 001, 002, 003 to differentiate between multiple entites with designated references in the same report]. This reference is superseded only in the case that a government or administration issues a tax reference or functional equivalent for the entity.</p>
        <p class="description">Where the TypeofTIN entered is GIR3003 a reference must be created in the format [P2JJYYYYMMDDCCCXXX where P2 is constant, JJ is the ISO Code of the jurisdiction of location of the Constituent Entity, YYYYMMDD refers to the date of creation of the reference, CCC is a three letter reference to the company or group, and XXX is a unique number for the entity within the GIR e.g. 001, 002, 003 to differentiate between multiple entites with designated references in the same report]. This reference is superseded only in the case that a government or administration issues a tax reference or functional equivalent for the entity.</p>
        <rule context="g:TIN[@TypeOfTIN = 'GIR3003']">
            <assert test="matches(normalize-space(.), '^P2[A-Z]{2}\d{4}(0[1-9]|1[0-2])(0[1-9]|[12]\d|3[01])[A-Z]{3}\d{3}$')">
                <value-of select="f:prefix('Other record errors', 'TIN', '70007', (
                    concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                    concat('TIN=', .)
                ))"/> TypeOfTIN is GIR3003: the TIN must follow the format P2JJYYYYMMDDCCCXXX (P2 constant, JJ ISO jurisdiction code of the Constituent Entity, YYYYMMDD date, CCC three-letter reference, XXX three-digit unique number).
            </assert>
        </rule>
        <rule context="g:CorporateStructure/g:CE/g:ID/g:TIN[@TypeOfTIN = 'GIR3003']
                     | g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:TIN[@TypeOfTIN = 'GIR3003']
                     | g:CorporateStructure/g:UPE/g:ExcludedUPE/g:ID/g:TIN[@TypeOfTIN = 'GIR3003']">
            <assert test="substring(normalize-space(.), 3, 2) = ../g:ResCountryCode">
                <value-of select="f:prefix('Other record errors', 'TIN', '70007', (
                    concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                    concat('TIN=', .),
                    string(../g:ResCountryCode)
                ))"/> TypeOfTIN is GIR3003: the JJ portion of the TIN (<value-of select="substring(normalize-space(.), 3, 2)"/>) must match the entity's ResCountryCode (<value-of select="../g:ResCountryCode"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70008" errorType="Other record errors" ruleId="70008">
        <p class="rule">The Jurisdiction reported in the RecJurCode must be the UPE jurisdiction or one of the Jurisdictions reported in the JurisdictionName element of the repeatable JurWithTaxingRights element indicating the names of the jurisdictions that have taxing rights in respect of the jurisdiction for which the Jurisdictional Section is being prepared.</p>
        <p class="description">The Jurisdiction reported in the RecJurCode must be the UPE jurisdiction or one of the jurisdictions reported in the JurisdictionName element of the repeatable JurWithTaxingRights element.</p>
        <rule context="g:UTPRAttribution/g:RecJurCode">
            <assert test="(. = ancestor::g:GLOBEBody//g:UPE/g:OtherUPE/g:ID/g:ResCountryCode)
                       or (. = ancestor::g:GLOBEBody//g:UPE/g:ExcludedUPE/g:ID/g:ResCountryCode)
                       or (. = ancestor::g:GLOBEBody//g:JurWithTaxingRights/g:JurisdictionName)">
                <value-of select="f:prefix('Other record errors', 'RecJurCode', '70008', (
                    concat('UTPRAttribution DocRefId=', ancestor::g:UTPRAttribution/g:DocSpec/stf:DocRefId),
                    concat('RecJurCode=', .)
                ))"/> The Jurisdiction reported in the UTPRAttribution RecJurCode (<value-of select="."/>) must be the UPE jurisdiction or one of the jurisdictions reported in the JurisdictionName element of the JurWithTaxingRights element.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70009" errorType="Other record errors" ruleId="70009">
        <p class="rule">The UPE GloBEStatus should not accept the following values: GIR305, GIR307,GIR308, GIR309,GIR312,GIR313,GIR314,GIR315,GIR317, GIR318</p>
        <p class="description">An Invalid GloBE Status of the UPE was provided. Please ensure that the GloBEStatus of the UPE align with note 1.3.1.6 of the GIR.</p>
        <rule context="g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:GlobeStatus">
            <assert test="not(. = 'GIR305') and not(. = 'GIR307') and not(. = 'GIR308')
                       and not(. = 'GIR309') and not(. = 'GIR312') and not(. = 'GIR313')
                       and not(. = 'GIR314') and not(. = 'GIR315')
                       and not(. = 'GIR317') and not(. = 'GIR318')">
                <value-of select="f:prefix('Other record errors', 'General Section', '70009', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('OtherUPE TIN=', ../g:TIN),
                    concat('GlobeStatus=', .)
                ))"/> The Other UPE GlobeStatus must not contain GIR305, GIR307, GIR308, GIR309, GIR312, GIR313, GIR314, GIR315, GIR317, or GIR318.
            </assert>
        </rule>
        <rule context="g:CorporateStructure/g:UPE/g:ExcludedUPE/g:ID/g:GlobeStatus">
            <assert test="not(. = 'GIR305') and not(. = 'GIR307') and not(. = 'GIR308')
                       and not(. = 'GIR309') and not(. = 'GIR312') and not(. = 'GIR313')
                       and not(. = 'GIR314') and not(. = 'GIR315')
                       and not(. = 'GIR317') and not(. = 'GIR318')">
                <value-of select="f:prefix('Other record errors', 'General Section', '70009', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('ExcludedUPE TIN=', ../g:TIN),
                    concat('GlobeStatus=', .)
                ))"/> The Excluded UPE GlobeStatus must not contain GIR305, GIR307, GIR308, GIR309, GIR312, GIR313, GIR314, GIR315, GIR317, or GIR318.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70010" errorType="Other record errors" ruleId="70010">
        <p class="rule">Only one value is allowed for the ResCountryCode of the UPE/OtherUPE</p>
        <p class="description">The Filing Constituent Entity shall report the 2-character alphabetic country code based on the ISO 3166-1 Alpha 2 standard for the jurisdiction where the UPE/OtherUPE is located for GloBE purposes.</p>
        <rule context="g:CorporateStructure/g:UPE/g:OtherUPE/g:ID">
            <assert test="count(g:ResCountryCode) = 1">
                <value-of select="f:prefix('Other record errors', 'General Section', '70010', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('OtherUPE TIN=', g:TIN)
                ))"/> Only one ResCountryCode is allowed for the UPE.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70011" errorType="Other record errors" ruleId="70011">
        <p class="rule">Only one value is allowed for the ResCountryCode of the CE</p>
        <p class="description">The Filing Constituent Entity shall report the 2-character alphabetic country code based on the ISO 3166-1 Alpha 2 standard for the jurisdiction where the CE is located for GloBE purposes.</p>
        <rule context="g:CorporateStructure/g:CE/g:ID">
            <assert test="count(g:ResCountryCode) = 1">
                <value-of select="f:prefix('Other record errors', 'General Section', '70011', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN)
                ))"/> Only one ResCountryCode is allowed per CE.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70012" errorType="Other record errors" ruleId="70012">
        <p class="rule">All Entities (i.e. ExcludedUPE, OtherUPE or CEs) with residence in same Jurisdiction (same ResCountryCode) must have same Rules, unless the Rules element contains the Value GIR204 (QDMTT).</p>
        <p class="description">The 'rules' should be completed in accordance with GIR Note 1.3.2.1.3. Where the rules apply to all entities with residence in the same jurisdiction, the Rules Value should be the same. The rules value might be different where the QDMTT in that jurisdiction treats certain entities differently (e.g. where the QDMTT does not apply to investment entities, meaning that where GloBEStatus = GIR310, the rules value of GIR204 might not be an exact match.</p>
        <rule context="g:CorporateStructure/g:CE/g:ID[g:Rules]">
            <let name="thisCountry" value="g:ResCountryCode"/>
            <let name="thisRules" value="g:Rules[. != 'GIR204']"/>
            <assert test="every $otherEntity in (
                            ancestor::g:CorporateStructure/g:CE/g:ID[g:ResCountryCode = $thisCountry][g:Rules],
                            ancestor::g:CorporateStructure/g:UPE/g:OtherUPE/g:ID[g:ResCountryCode = $thisCountry][g:Rules]
                          ) satisfies (
                            (every $otherRule in $otherEntity/g:Rules[. != 'GIR204'] satisfies $otherRule = $thisRules)
                            and (every $thisRule in $thisRules satisfies $thisRule = $otherEntity/g:Rules)
                          )">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/ID', '70012', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN),
                    concat('ResCountryCode=', $thisCountry),
                    concat('Rules=', string-join(g:Rules, ' '))
                ))"/> All entities in the same jurisdiction must have the same Rules values, unless the Rules value is GIR204 (QDMTT).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70013" errorType="Other record errors" ruleId="70013">
        <p class="rule">When the GloBEStatus contains the value of GIR313, the value of GIR314 must not also be reported for the same CE</p>
        <p class="description">A CE element has been completed with a GloBE Status which indicates that an entity is both a JV and a JV Subsidiary, please ensure that the GloBEStatus of the same CE does not contain GIR313 and GIR314</p>
        <rule context="g:CorporateStructure/g:CE/g:ID">
            <assert test="not(g:GlobeStatus = 'GIR313' and g:GlobeStatus = 'GIR314')">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/ID', '70013', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN)
                ))"/> GIR313 (JV) and GIR314 (JV Subsidiary) are mutually exclusive within the same CE.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70014" errorType="Other record errors" ruleId="70014">
        <p class="rule">When the GloBEStatus contains the value of GIR307, the value of GIR308 must not also be reported for the same CE</p>
        <p class="description">A CE has been identified as having the GloBE Status of both a Minority-Owned Parent Entity and a Minority-Owned Subsidiary, please ensure that the GloBEStatus of the same CE does not contain GIR307 and GIR308</p>
        <rule context="g:CorporateStructure/g:CE/g:ID">
            <assert test="not(g:GlobeStatus = 'GIR307' and g:GlobeStatus = 'GIR308')">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/ID', '70014', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN)
                ))"/> GIR307 (MOPE) and GIR308 (MOS) are mutually exclusive within the same CE.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70015" errorType="Other record errors" ruleId="70015">
        <p class="rule">When the GloBEStatus contains the value of GIR308, then there must be another CE in the corporate structure which contains the value of GIR307 (i.e. when CE/ID/GloBEStatus = GIR308, must also be a separate CE element which contains CE/ID/GloBEStatus=GIR307)</p>
        <p class="description">A Minority-Owned Subsidiary has been identified in the Corporate Structue and there is no other CE reported in the corporate Structure which is a Minority-Owned Parent Entity.</p>
        <rule context="g:CorporateStructure/g:CE/g:ID[g:GlobeStatus = 'GIR308']">
            <assert test="ancestor::g:CorporateStructure/g:CE/g:ID[g:GlobeStatus = 'GIR307']">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/ID', '70015', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN)
                ))"/> When GlobeStatus contains GIR308 (MOS), another CE must have GlobeStatus GIR307 (MOPE).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70016" errorType="Other record errors" ruleId="70016">
        <p class="rule">When the GloBEStatus contains the value of GIR307, the value of GIR309 should also be reported in the GloBEStatus</p>
        <p class="description">A Minority-Owned Parent Entity must also be a Minority-Owned Constituent Entity, as a result when the value of GIR307 is selected for the GloBEStatus then the value of GIR309 must also be provided.</p>
        <rule  context="g:CorporateStructure/g:CE/g:ID[g:GlobeStatus = 'GIR307']">
            <assert test="g:GlobeStatus = 'GIR309'">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/ID', '70016', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN)
                ))"/> When GlobeStatus contains GIR307 (Minority-Owned Parent Entity), GIR309 (MOCE) must also be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70017" errorType="Other record errors" ruleId="70017">
        <p class="rule">When the GloBEStatus contains the value of GIR308, the value of GIR309 should also be reported in the GloBEStatus</p>
        <p class="description">A Minority-Owned Subsidiary must also be a Minority-Owned Constituent Entity, as a result when GIR308 is selected for the GloBEStatus then the value of GIR309 must also be selected</p>
        <rule context="g:CorporateStructure/g:CE/g:ID[g:GlobeStatus = 'GIR308']">
            <assert test="g:GlobeStatus = 'GIR309'">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/ID', '70017', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN)
                ))"/> When GlobeStatus contains GIR308 (MOS), GIR309 (MOCE) must also be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70018" errorType="Other record errors" ruleId="70018">
        <p class="rule">When the GloBEStatus contains the value of GIR305, the value of GIR306 must not also be reported for the same CE</p>
        <p class="description">A CE has been identified as having the GloBE Status of both a Permanent Establishment and a Main entity, whereas the same CE cannot have the GloBE Status of PE and ME.</p>
        <rule context="g:CorporateStructure/g:CE/g:ID">
            <assert test="not(g:GlobeStatus = 'GIR305' and g:GlobeStatus = 'GIR306')">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/ID', '70018', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN)
                ))"/> GIR305 (PE) and GIR306 (Main Entity) are mutually exclusive within the same CE.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70019" errorType="Other record errors" ruleId="70019">
        <p class="rule">When the GloBEStatus contains the value of GIR305, then there must be another CE which contains the GloBEStatus of GIR306 (i.e. when CE/ID/GloBEStatus = GIR305, there must also be a separate CE element which contains CE/ID/GloBEStatus = GIR306)</p>
        <p class="description">A permanent establishment has been reported in the Corporate Structure of the GIR, and no main entity has been reported.</p>
        <rule context="g:CorporateStructure/g:CE/g:ID[g:GlobeStatus = 'GIR305']">
            <assert test="ancestor::g:CorporateStructure/g:CE/g:ID[g:GlobeStatus = 'GIR306']">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/ID', '70019', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN)
                ))"/> When GlobeStatus contains GIR305 (PE), another CE must have GlobeStatus GIR306 (Main Entity).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70020" errorType="Other record errors" ruleId="70020">
        <p class="rule">If the GloBEStatus contains the value of GIR316 or GIR318, then there should be no other value in the GloBEStatus (if GloBEStatus = GIR316 - GloBEStatus can only contain the value of GIR316 and if GloBEStatus = GIR318 - GloBEStatus can only contain the value of GIR318)</p>
        <p class="description">A Non-Group member or excluded entity was reported in the GloBEStatus and at least one additional GloBEStatus was reported. When the CE element has the GloBEStatus of GIR316 or GIR318, it can only contain the single value in the GloBEStatus (i.e. only GIR316 or only GIR318)</p>
        <rule context="g:CorporateStructure/g:CE/g:ID[g:GlobeStatus = 'GIR316']">
            <assert test="count(g:GlobeStatus) = 1">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/ID', '70020', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN),
                    'GlobeStatus=GIR316'
                ))"/> When GlobeStatus is GIR316 (Excluded Entity), it must be the only GlobeStatus value.
            </assert>
        </rule>
        <rule context="g:CorporateStructure/g:CE/g:ID[g:GlobeStatus = 'GIR318']">
            <assert test="count(g:GlobeStatus) = 1">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/ID', '70020', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN),
                    'GlobeStatus=GIR318'
                ))"/> When GlobeStatus is GIR318 (Non-group Member), it must be the only GlobeStatus value.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70021" errorType="Other record errors" ruleId="70021">
        <p class="rule">The GloBEStatus element cannot contain the value of GIR316 or GIR318, unless there is a completed OwnershipChange for the CE element (i.e., when CorporateStructure/CE/ID/TIN matches to CorporateStructure/CE/OwnershipChange/PreOwnership/TIN).</p>
        <p class="description">The GloBE Status of a CE can only contain the value of 'Excluded Entity' or 'Non-Group Member' when there has been a change in the GloBE Status of the reported CE. Therefore, there must be a completed OwnerhshipChange element which indicates the GloBEStatus before the entity became an Excluded Entity or a 'Non-Group Member'</p>
        <rule context="g:CorporateStructure/g:CE[g:ID/g:GlobeStatus = 'GIR316' or g:ID/g:GlobeStatus = 'GIR318']">
            <assert test="g:OwnershipChange/g:PreOwnership/g:TIN[
                            text() = ancestor::g:CorporateStructure/g:CE/g:ID/g:TIN
                         or text() = ancestor::g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:TIN
                         or text() = ancestor::g:CorporateStructure/g:UPE/g:ExcludedUPE/g:ID/g:TIN]">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/ID', '70021', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:ID/g:TIN)
                ))"/> When the CE GlobeStatus contains GIR316 (Excluded Entity) or GIR318 (Non-group Member), there must be a completed OwnershipChange whose PreOwnership/TIN points to an existing entity in the CorporateStructure (a CE/ID/TIN, OtherUPE/ID/TIN or ExcludedUPE/ID/TIN).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70022" errorType="Other record errors" ruleId="70022">
        <p class="rule">The ChangeDate must not be a date which takes place before the Period Start date as reported in the Filing Info</p>
        <p class="description">An ownership change has a change date which takes place before the reporting fiscal year</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE/g:OwnershipChange/g:ChangeDate[. castable as xs:date][ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:Start castable as xs:date]">
            <assert test="xs:date(.) &gt;= xs:date(ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:Start)">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/OwnershipChange', '70022', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN)
                ))"/> The ChangeDate (<value-of select="."/>) must not precede the Period Start date (<value-of select="ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:Start"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70023" errorType="Other record errors" ruleId="70023">
        <p class="rule">The ChangeDate must not be a date which takes place after the Period End date as reported in the Filing Info</p>
        <p class="description">An ownership change has a change date which takes place after the reporting fiscal year</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE/g:OwnershipChange[g:ChangeDate castable as xs:date][ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End castable as xs:date]">
            <assert test="xs:date(g:ChangeDate) &lt;= xs:date(ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End)">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/OwnershipChange', '70023', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN)
                ))"/> The ChangeDate (<value-of select="g:ChangeDate"/>) must not be after the Period End date (<value-of select="ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70024" errorType="Other record errors" ruleId="70024">
        <p class="rule">The PreOwnership must not be completed when the PreGlobeStatus has the value of GIR719</p>
        <p class="description">Where an entity was an excluded entity before the change, then the PreOwnership element should not be completed.</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE/g:OwnershipChange[g:PreGlobeStatus = 'GIR719']">
            <assert test="not(g:PreOwnership)">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/OwnershipChange', '70024', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN)
                ))"/> When PreGlobeStatus is GIR719 (Excluded Entity), PreOwnership must not be completed.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70025" errorType="Other record errors" ruleId="70025">
        <p class="rule">When the OwnershipType contains the value of GIR805 or GIR806, then the TypeOfTIN must contain the value GIR3004 and the TIN must contain the text, 'NOTIN'</p>
        <p class="description">When the OwnershipType indicates that the ownership interests are held in the aggregate by Non-Group Members or Excluded Entities, the TIN should not reported and as such the TypeOfTIN must be GIR3004.</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE/g:OwnershipChange/g:PreOwnership[g:OwnershipType = 'GIR805' or g:OwnershipType = 'GIR806']">
            <let name="ids" value="(
                concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN),
                concat('OwnershipType=', g:OwnershipType)
            )"/>
            <assert test="g:TIN/@TypeOfTIN = 'GIR3004'">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/OwnershipChange', '70025', $ids)"/> When PreOwnership OwnershipType is <value-of select="g:OwnershipType"/> (aggregate ownership), TypeOfTIN must be GIR3004.
            </assert>
            <assert test="g:TIN = 'NOTIN'">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/OwnershipChange', '70025', $ids)"/> When PreOwnership OwnershipType is <value-of select="g:OwnershipType"/> (aggregate ownership), the TIN value must be 'NOTIN'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70026" errorType="Other record errors" ruleId="70026">
        <p class="rule">When the GloBEStatus contains the value of GIR305, then the OwnershipPercentage must equal 100%</p>
        <p class="description">The ownership percentage of a PE must equal 100%</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE[g:ID/g:GlobeStatus = 'GIR305']/g:Ownership">
            <assert test="number(g:OwnershipPercentage) = 1">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/Ownership', '70026', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN)
                ))"/> When GlobeStatus is GIR305 (PE), OwnershipPercentage must be 100% (value 1). Current: <value-of select="g:OwnershipPercentage"/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70027" errorType="Other record errors" ruleId="70027">
        <p class="rule">When the GloBEStatus contains the value of GIR318, then the OwnershipPercentage should have the value of 0%, the TIN value should be NOTIN and OwnershipType should be GIR806.</p>
        <p class="description">When the GloBEStatus is a 'Non-Group Member' as a result of completion of the OwnershipChange element, then Ownershipercentage as reported in the OwnershipElement should be 0%</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE[g:ID/g:GlobeStatus = 'GIR318']/g:Ownership">
            <let name="ids" value="(
                concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN)
            )"/>
            <assert test="number(g:OwnershipPercentage) = 0">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/Ownership', '70027', $ids)"/> When GlobeStatus is GIR318 (Non-Group Member), OwnershipPercentage must be 0%. Current: <value-of select="g:OwnershipPercentage"/>.
            </assert>
            <assert test="g:TIN = 'NOTIN'">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/Ownership', '70027', $ids)"/> When GlobeStatus is GIR318 (Non-Group Member), TIN must be 'NOTIN'. Current: <value-of select="g:TIN"/>.
            </assert>
            <assert test="g:OwnershipType = 'GIR806'">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/Ownership', '70027', $ids)"/> When GlobeStatus is GIR318 (Non-Group Member), OwnershipType must be GIR806. Current: <value-of select="g:OwnershipType"/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70028" errorType="Other record errors" ruleId="70028">
        <p class="rule">Unless the GloBEStatus contains the value of GIR318, then the OwnershipPercentage must not be 0%</p>
        <p class="description">The OwnershipPercentage should not be 0% unless the reported ownership percentage is in respect of a Non-Group Member.</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE[not(g:ID/g:GlobeStatus = 'GIR318')]/g:Ownership">
            <assert test="number(g:OwnershipPercentage) != 0">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/Ownership', '70028', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN)
                ))"/> OwnershipPercentage must not be 0% unless GlobeStatus is GIR318 (Non-Group Member).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70029" errorType="Other record errors" ruleId="70029">
        <p class="rule">When the OwnershipType contains the value of GIR801, then the Ownership/TIN provided in the Ownership element must match at least one of the TINs that was reported in either the OtherUPE/ID/TIN or ExcludedUPE/ID/TIN</p>
        <p class="description">The ownership type was identified as being the UPE, the TIN of the UPE provided at label 1.3.2.1.9 does match the TIN reported at 1.3.1.4. Please ensure that the ownership TIN matches to a TIN reported in the corporate structure.</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE/g:Ownership[g:OwnershipType = 'GIR801']">
            <assert test="ancestor::g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:TIN[text() = current()/g:TIN]
                        or ancestor::g:CorporateStructure/g:UPE/g:ExcludedUPE/g:ID/g:TIN[text() = current()/g:TIN]">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/Ownership', '70029', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN),
                    concat('Ownership TIN=', g:TIN)
                ))"/> When OwnershipType is GIR801 (UPE), the Ownership TIN (<value-of select="g:TIN"/>) must match a TIN in OtherUPE/ID or ExcludedUPE/ID.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70030" errorType="Other record errors" ruleId="70030">
        <p class="rule">When the OwnershipType contains the value of GIR802, GIR803 or GIR804, then the Ownership/TIN provided in the Ownership element must match to a TIN that was reported in the CE element via the ID/TIN.</p>
        <p class="description">The ownership type was identified as being a CE, JV or JV Subsidiary, the TIN provided at label 1.3.2.1.9 does not match to a TIN reported in the corporate structure at 1.3.2.1.5. Please ensure that the ownership TIN matches to a TIN reported in the corporate structure.</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE/g:Ownership[g:OwnershipType = 'GIR802' or g:OwnershipType = 'GIR803' or g:OwnershipType = 'GIR804']">
            <assert test="ancestor::g:CorporateStructure/g:CE/g:ID/g:TIN[text() = current()/g:TIN]">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/Ownership', '70030', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN),
                    concat('Ownership TIN=', g:TIN)
                ))"/> When OwnershipType is <value-of select="g:OwnershipType"/>, the Ownership TIN (<value-of select="g:TIN"/>) must match a TIN in CE/ID in the CorporateStructure.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70031" errorType="Other record errors" ruleId="70031">
        <p class="rule">When the CorporateStructure/CE/ID/GloBEStatus contains the value of GIR305, then the Ownership/TIN must be equal at least one TIN of the entity which reported the GloBEStatus of GIR306 either in CorporateStructure/CE/ID/TIN, or CorporateStructure/UPE/OtherUPE/ID/GlobeStatus.</p>
        <p class="description">The ownership TIN of a CE identified as being a PE is not held by a CE which is a main entity</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE[g:ID/g:GlobeStatus = 'GIR305']/g:Ownership/g:TIN">
            <assert test="ancestor::g:CorporateStructure/g:CE[g:ID/g:GlobeStatus = 'GIR306']/g:ID/g:TIN[text() = current()/text()]
                        or ancestor::g:CorporateStructure/g:UPE/g:OtherUPE[g:ID/g:GlobeStatus = 'GIR306']/g:ID/g:TIN[text() = current()/text()]">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/Ownership', '70031', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN),
                    concat('Ownership TIN=', .)
                ))"/> When GlobeStatus is GIR305 (PE), the Ownership TIN (<value-of select="."/>) must match the TIN of an entity reporting GlobeStatus GIR306 (Main Entity) in either CE/ID or UPE/OtherUPE/ID.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70032" errorType="Other record errors" ruleId="70032">
        <p class="rule">When the QIIR element is provided, then the Rules element as provided in the CE element must contain either GIR201 or GIR202.</p>
        <p class="description">The QIIR element has been provided for a CE which is in a jurisdiction which does not have a QIIR selected in the Rules element.</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE[g:QIIR]">
            <assert test="g:ID/g:Rules = 'GIR201' or g:ID/g:Rules = 'GIR202'">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/QIIR', '70032', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:ID/g:TIN)
                ))"/> When QIIR is provided, CE Rules must contain GIR201 or GIR202. Current Rules: <value-of select="string-join(g:ID/g:Rules, ', ')"/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70033" errorType="Other record errors" ruleId="70033">
        <p class="rule">The TIN provided must match with a TIN reported for any other CE in the CorporateStructure.</p>
        <p class="description">The TIN provided to identify either the POPE or IPE does not match with an existing TIN in the corporate structure</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE/g:QIIR/g:Exception/g:TIN">
            <assert test="ancestor::g:CorporateStructure/g:CE/g:ID/g:TIN[text() = current()/text()]
                        or ancestor::g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:TIN[text() = current()/text()]
                        or ancestor::g:CorporateStructure/g:UPE/g:ExcludedUPE/g:ID/g:TIN[text() = current()/text()]">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/QIIR', '70033', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN),
                    concat('Exception TIN=', .)
                ))"/> The QIIR Exception TIN (<value-of select="."/>) must match a TIN in the CorporateStructure.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70034" errorType="Other record errors" ruleId="70034">
        <p class="rule">If the POPE-IPE element has the value of “GIR902 – IPE” and the Exception element is completed because an exception applies, the Art.2.1.3 element must have the status of TRUE</p>
        <p class="description">The exception under article 2.1.3 should be selected in relation to identifying another IPE which is required to apply the QIIR</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE/g:QIIR[g:POPE-IPE = 'GIR902' and g:Exception]">
            <assert test="g:Exception/g:ExceptionRule/g:Art2.1.3 = true()">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/QIIR', '70034', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN)
                ))"/> When POPE-IPE is GIR902 (IPE) and Exception is completed, Art2.1.3 must be true.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70035" errorType="Other record errors" ruleId="70035">
        <p class="rule">If the POPE-IPE element has the value of “GIR901 – POPE” and the Exception element is completed because an exception applies, the Art.2.1.5 element must have the status of TRUE</p>
        <p class="description">The exception under article 2.1.5 should be selected in relation to identifying another POPE which is required to apply the QIIR</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:CorporateStructure/g:CE/g:QIIR[g:POPE-IPE = 'GIR901' and g:Exception]">
            <assert test="g:Exception/g:ExceptionRule/g:Art2.1.5 = true()">
                <value-of select="f:prefix('Other record errors', 'General Section - CE/QIIR', '70035', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', ancestor::g:CE/g:ID/g:TIN)
                ))"/> When POPE-IPE is GIR901 (POPE) and Exception is completed, Art2.1.5 must be true.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70036" errorType="Other record errors" ruleId="70036">
        <p class="rule">If there is more than one Subgroup per Jurisdiction the whole Summary must be repeated. The subgroup element can be different as the computation can be different for each subgroup.</p>
        <p class="description">If more than one Subgroup element is provided, then the number of Subgroup elements must match the number of Summary sections provided for that Jurisdiction. For example, if there are 3 Subgroup elements reported for a jurisdiction, then there must be 3 Summary sections for that jurisdiction, each one with 3 reported Subgroup elements.</p>
        <rule context="g:Summary/g:Jurisdiction[count(g:Subgroup) &gt; 1]">
            <assert test="false()">
                <value-of select="f:prefix('Other record errors', 'Summary', '70036', (
                    concat('Summary DocRefId=', ancestor::g:Summary/g:DocSpec/stf:DocRefId),
                    string(g:JurisdictionName)
                ))"/> When more than one Subgroup exists for a Jurisdiction, the entire Summary must be repeated for each Subgroup. Multiple Subgroup children within a single Jurisdiction are not allowed.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70037" errorType="Other record errors" ruleId="70037">
        <p class="rule">Where a subgroup element is completed in the 'Summary', then Subgroup element in the 'JurisdictionSection' should also be completed. The TIN must match to the corresponding TIN in the JurisdictionSection/GLoBETax/ETR/SubGroup. Rule only applicable where a JurisdictionSection which relates to the same 'Jurisdiction' of the Summary is provided (i.e., Summary/Jurisdiction/JurisdictionName = JurisdictionSection/Jurisdiction).</p>
        <p class="description">The summary section for a jurisdiction indicates that there is a subgroup with a separate ETR or Top-up Tax computation, while for the same jurisdiction in the Jurisdiction Section, no separate set of subgroup calculations has been provided.</p>
        <rule context="g:Summary[g:Jurisdiction/g:Subgroup]">
            <let name="jur" value="g:Jurisdiction/g:JurisdictionName"/>
            <assert test="every $sgTin in g:Jurisdiction/g:Subgroup/g:TIN satisfies
                           ancestor::g:GLOBEBody/g:JurisdictionSection[
                               g:Jurisdiction = $jur
                               and (g:GLoBETax/g:ETR/g:SubGroup/g:TIN = $sgTin
                                    or empty(g:GLoBETax/g:ETR/g:SubGroup))
                           ]">
                <value-of select="f:prefix('Other record errors', 'Summary', '70037', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When a Subgroup is declared in the Summary, a JurisdictionSection with the same Jurisdiction and a matching ETR SubGroup TIN must also be provided. A JurisdictionSection ETR with no SubGroup id (single-subgroup case) is treated as a match.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70038" errorType="Other record errors" ruleId="70038">
        <p class="rule">When the ReportingPeriod or Period End Date is later than 30/06/2028, then the SafeHarbour element cannot have the input of GIR1203, GIR1204 or GIR1205.</p>
        <p class="description">The Transitional CbCR Safe Harbour has been selected for a reporting fiscal year that is beyond the transitional period</p>
        <rule context="g:Summary/g:SafeHarbour[. = 'GIR1203' or . = 'GIR1204' or . = 'GIR1205']">
            <let name="reportingPeriod"
                 value="ancestor::g:GLOBE_OECD/g:MessageSpec/g:ReportingPeriod[. castable as xs:date]"/>
            <let name="periodEnd"
                 value="ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End[. castable as xs:date]"/>
            <assert test="not(xs:date($reportingPeriod) &gt; xs:date('2028-06-30'))
                           and not(xs:date($periodEnd) &gt; xs:date('2028-06-30'))">
                <value-of select="f:prefix('Other record errors', 'Summary', '70038', (
                    concat('Summary DocRefId=', ancestor::g:Summary/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:Summary/g:Jurisdiction/g:JurisdictionName),
                    concat('SafeHarbour=', .)
                ))"/> When ReportingPeriod or Period End is after 30/06/2028, SafeHarbour cannot be GIR1203, GIR1204, or GIR1205 (Transitional CbCR Safe Harbour).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70039" errorType="Other record errors" ruleId="70039">
        <p class="rule">When the ReportingPeriod or Period End Date is later than 31/12/2026, then the SafeHarbour element cannot have the input of GIR1206</p>
        <p class="description">The Transitional UTPR Safe Harbour has been selected for a reporting fiscal year that is beyond the transitional period.</p>
        <rule context="g:Summary/g:SafeHarbour[. = 'GIR1206']">
            <let name="reportingPeriod"
                 value="ancestor::g:GLOBE_OECD/g:MessageSpec/g:ReportingPeriod[. castable as xs:date]"/>
            <let name="periodEnd"
                 value="ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End[. castable as xs:date]"/>
            <assert test="not(xs:date($reportingPeriod) &gt; xs:date('2026-12-31'))
                           and not(xs:date($periodEnd) &gt; xs:date('2026-12-31'))">
                <value-of select="f:prefix('Other record errors', 'Summary', '70039', (
                    concat('Summary DocRefId=', ancestor::g:Summary/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:Summary/g:Jurisdiction/g:JurisdictionName),
                    'SafeHarbour=GIR1206'
                ))"/> When ReportingPeriod or Period End is after 31/12/2026, SafeHarbour cannot be GIR1206 (Transitional UTPR Safe Harbour).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70040" errorType="Other record errors" ruleId="70040">
        <p class="rule">The SafeHarbour element can only have the input of GIR1206 in the UPE jurisdiction. (i.e., Summary/Jurisdiction/JurisdictionName must be equal to the ResCountryCode reported in the UPE ID, so equal to CorporateStructure/UPE/OtherUPE/ID/ResCountryCode)</p>
        <p class="description">The Transitional UTPR Safe Harbour has been applied in a jurisdiction which is not the UPE Jurisdiction</p>
        <rule context="g:Summary[g:SafeHarbour = 'GIR1206']">
            <let name="summaryJur"
                 value="g:Jurisdiction/g:JurisdictionName"/>
            <let name="upeCountry"
                 value="ancestor::g:GLOBEBody/g:GeneralSection
                          /g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:ResCountryCode"/>
            <assert test="$summaryJur = $upeCountry">
                <value-of select="f:prefix('Other record errors', 'Summary', '70040', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string($summaryJur)
                ))"/> SafeHarbour GIR1206 (Transitional UTPR Safe Harbour) can only be applied in the UPE jurisdiction. The Summary JurisdictionName must match the OtherUPE ResCountryCode.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70041" errorType="Other record errors" ruleId="70041">
        <p class="rule">When the FilingInfo CFSofUPE has the input of GIR502 or GIR504, then SafeHarbour element cannot have the input of GIR1207, GIR1208 or GIR1209.</p>
        <p class="description">The Non-material Constituent Entity (NMCE) Simplified Calculations can only be completed where the UPE prepares Consolidated Financial Statements as defined by paragraphs (a) and (c) of the Consolidated Financial Statements definition in Article 10.1.1</p>
        <rule context="g:Summary/g:SafeHarbour[. = 'GIR1207' or . = 'GIR1208' or . = 'GIR1209']">
            <let name="cfsOfUPE"
                 value="ancestor::g:GLOBEBody/g:FilingInfo/g:AccountingInfo/g:CFSofUPE"/>
            <assert test="not($cfsOfUPE = 'GIR502' or $cfsOfUPE = 'GIR504')">
                <value-of select="f:prefix('Other record errors', 'Summary', '70041', (
                    concat('Summary DocRefId=', ancestor::g:Summary/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:Summary/g:Jurisdiction/g:JurisdictionName),
                    concat('SafeHarbour=', .)
                ))"/> When CFSofUPE is GIR502 or GIR504, SafeHarbour cannot be GIR1207, GIR1208, or GIR1209 (Permanent Safe Harbour).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70042" errorType="Other record errors" ruleId="70042">
        <p class="rule">If the JurWithTaxingRights element is completed, and the Safe Harbour element is not completed or only has the value of GIR1206, then the elements ETRRange, SBIE, QDMTTut and GLoBETut must be completed</p>
        <p class="description">If one or several jurisdictions have taxing rights, and no Safe Harbour is applied or only the UTPR Safe Harbour is applied, then all other elements of the summary section must be completed</p>
        <rule context="g:Summary[g:JurWithTaxingRights and (not(g:SafeHarbour) or g:SafeHarbour = 'GIR1206')]">
            <assert test="g:ETRRange">
                <value-of select="f:prefix('Other record errors', 'Summary', '70042', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When JurWithTaxingRights is completed and either no SafeHarbour is applied or only the UTPR Safe Harbour (GIR1206) is applied, the Summary must contain ETRRange.
            </assert>
            <assert test="g:SBIE">
                <value-of select="f:prefix('Other record errors', 'Summary', '70042', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When JurWithTaxingRights is completed and either no SafeHarbour is applied or only the UTPR Safe Harbour (GIR1206) is applied, the Summary must contain SBIE.
            </assert>
            <assert test="g:QDMTTut">
                <value-of select="f:prefix('Other record errors', 'Summary', '70042', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When JurWithTaxingRights is completed and either no SafeHarbour is applied or only the UTPR Safe Harbour (GIR1206) is applied, the Summary must contain QDMTTut.
            </assert>
            <assert test="g:GLoBETut">
                <value-of select="f:prefix('Other record errors', 'Summary', '70042', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When JurWithTaxingRights is completed and either no SafeHarbour is applied or only the UTPR Safe Harbour (GIR1206) is applied, the Summary must contain GLoBETut.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70043" errorType="Other record errors" ruleId="70043">
        <p class="rule">If the JurWithTaxingRights element is completed, and the Safe Harbour element has the value of GIR1202, then the elements ETRRange, SBIE and QDMTTut must be completed</p>
        <p class="description">As a QDMTT SafeHarbour has been applied for the jurisdiction, then all other elements except GloBETut of the summary section must be completed</p>
        <rule context="g:Summary[g:JurWithTaxingRights and g:SafeHarbour = 'GIR1202']">
            <assert test="g:ETRRange and g:SBIE and g:QDMTTut">
                <value-of select="f:prefix('Other record errors', 'Summary', '70043', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When JurWithTaxingRights is completed and SafeHarbour has the value of GIR1202 (QDMTT Safe Harbour), the Summary must contain ETRRange, SBIE, and QDMTTut.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70044" errorType="Other record errors" ruleId="70044">
        <p class="rule">When the ETRStatus is completed, it must contain at least one of ETRException or ETRComputation.</p>
        <p class="description">Part 2 or Part 3 of the GIR must be completed</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus">
            <assert test="g:ETRException or g:ETRComputation">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection', '70044', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction)
                ))"/> When ETRStatus is completed, it must contain at least one ETRException or ETRComputation.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70045" errorType="Other record errors" ruleId="70045">
        <p class="rule">When the SafeHarbour element has the input of GIR1203, GIR1204 or GIR1205 for a jurisdiction (or for a subgroup), then the TransitionalCbCRSafeHarbour element for that jurisdiction (or for that subgroup) must be completed (i.e., where the Summary/Jurisdiction/JurisdictionName = JurisdictionSection/Jurisdiction, or if Summary/Jurisdiction/Subgroup is completed, then also match where Summary/Jurisdiction/Subgroup/TIN = JurisdictionSection/GLoBETax/ETR/SubGroup/TIN)</p>
        <p class="description">A Transitional CbCR Safe Harbour has been selected in the summary section of the GIR, but no completed TransitionalCbCR element with the relevant CbCR calculations for the Tested Jurisdiction has been provided</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR">
            <let name="jur" value="ancestor::g:JurisdictionSection/g:Jurisdiction"/>
            <let name="etrTin" value="g:SubGroup/g:TIN"/>
            <let name="matchingSummary" value="
                ancestor::g:GLOBEBody/g:Summary[
                    g:Jurisdiction/g:JurisdictionName = $jur
                    and (
                        g:Jurisdiction/g:Subgroup/g:TIN = $etrTin
                        or (empty(g:Jurisdiction/g:Subgroup) and empty($etrTin))
                    )
                ]"/>
            <assert test="not($matchingSummary/g:SafeHarbour[. = 'GIR1203' or . = 'GIR1204' or . = 'GIR1205'])
                          or g:ETRStatus/g:ETRException/g:TransitionalCbCRSafeHarbour">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - ETRException', '70045', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string($jur),
                    concat('Subgroup TIN=', $etrTin)
                ))"/> When SafeHarbour is GIR1203, GIR1204, or GIR1205 for the matching jurisdiction or subgroup, TransitionalCbCRSafeHarbour must be completed in ETRException.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70046" errorType="Other record errors" ruleId="70046">
        <p class="rule">When the TransitionalCbCRSafeHarbour is completed for a jurisdiction, then Subgroup element of the ETR must be completed, the TypeofSubGroup must contain either GIR1607 or GIR1608.</p>
        <p class="description">The TypeofSubgroup element must be completed and it cannot contain a value other than GIR1607 or GIR1608.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR[g:ETRStatus/g:ETRException/g:TransitionalCbCRSafeHarbour]">
            <assert test="g:SubGroup/g:TypeofSubGroup[. = 'GIR1607' or . = 'GIR1608']">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - ETRException', '70046', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction)
                ))"/> When TransitionalCbCRSafeHarbour is completed, SubGroup must contain TypeofSubGroup GIR1607 or GIR1608.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70047" errorType="Other record errors" ruleId="70047">
        <p class="rule">When the SafeHarbour element has the input of GIR1203 for a jurisdiction (or for a subgroup), then the revenue element must be completed for that jurisdiction (or for that subgroup) (i.e., where the Summary/Jurisdiction/JurisdictionName = JurisdictionSection/Jurisdiction, or if Summary/Jurisdiction/Subgroup is completed, then also match where Summary/Jurisdiction/Subgroup/TIN = JurisdictionSection/GLoBETax/ETR/SubGroup/TIN)</p>
        <p class="description">As the Deminimis CbCR safe harbour has been completed, the Revenue element for the tested jurisdiction must also be provided</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRException/g:TransitionalCbCRSafeHarbour">
            <let name="jur" value="ancestor::g:JurisdictionSection/g:Jurisdiction"/>
            <let name="etrTin" value="ancestor::g:ETR/g:SubGroup/g:TIN"/>
            <let name="matchingSummary" value="
                ancestor::g:GLOBEBody/g:Summary[
                    g:Jurisdiction/g:JurisdictionName = $jur
                    and (
                        g:Jurisdiction/g:Subgroup/g:TIN = $etrTin
                        or (empty(g:Jurisdiction/g:Subgroup) and empty($etrTin))
                    )
                ]"/>
            <assert test="not($matchingSummary/g:SafeHarbour = 'GIR1203') or g:Revenue">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - ETRException', '70047', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string($jur),
                    concat('Subgroup TIN=', $etrTin)
                ))"/> When SafeHarbour is GIR1203 (de minimis test) for the matching jurisdiction or subgroup, Revenue must be provided in the TransitionalCbCRSafeHarbour.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70048" errorType="Other record errors" ruleId="70048">
        <p class="rule">When the SafeHarbour element has the input of GIR1204 for a jurisdiction (or for a subgroup), then the IncomeTax element must be completed for that jurisdiction (or for that subgroup) (i.e., where the Summary/Jurisdiction/JurisdictionName = JurisdictionSection/Jurisdiction, or if Summary/Jurisdiction/Subgroup is completed, then also match where Summary/Jurisdiction/Subgroup/TIN = JurisdictionSection/GLoBETax/ETR/SubGroup/TIN)</p>
        <p class="description">As the Simplified ETR Test has been selected for the Tested Jurisdiction, the IncomeTax element must also be provided.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRException/g:TransitionalCbCRSafeHarbour">
            <let name="jur" value="ancestor::g:JurisdictionSection/g:Jurisdiction"/>
            <let name="etrTin" value="ancestor::g:ETR/g:SubGroup/g:TIN"/>
            <let name="matchingSummary" value="
                ancestor::g:GLOBEBody/g:Summary[
                    g:Jurisdiction/g:JurisdictionName = $jur
                    and (
                        g:Jurisdiction/g:Subgroup/g:TIN = $etrTin
                        or (empty(g:Jurisdiction/g:Subgroup) and empty($etrTin))
                    )
                ]"/>
            <assert test="not($matchingSummary/g:SafeHarbour = 'GIR1204') or g:IncomeTax">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - ETRException', '70048', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string($jur),
                    concat('Subgroup TIN=', $etrTin)
                ))"/> When SafeHarbour is GIR1204 (simplified ETR test) for the matching jurisdiction or subgroup, IncomeTax must be provided in the TransitionalCbCRSafeHarbour.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70049" errorType="Other record errors" ruleId="70049">
        <p class="rule">When the SafeHarbour element has the input of GIR1206 for a jurisdiction (or for a subgroup), then the UTPRSafeHarbour element must be completed for that jurisdiction (or for that subgroup). (i.e., where the Summary/Jurisdiction/JurisdictionName = JurisdictionSection/Jurisdiction, or if Summary/Jurisdiction/Subgroup is completed, then also match where Summary/Jurisdiction/Subgroup/TIN = JurisdictionSection/GLoBETax/ETR/SubGroup/TIN)</p>
        <p class="description">The UTPR safe harbour has been selected for a jurisdiction, therefore the UTPRSafeHarbour element must be completed and the CIT rate provided.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus">
            <let name="jur" value="ancestor::g:JurisdictionSection/g:Jurisdiction"/>
            <let name="etrTin" value="ancestor::g:ETR/g:SubGroup/g:TIN"/>
            <let name="matchingSummary" value="
                ancestor::g:GLOBEBody/g:Summary[
                    g:Jurisdiction/g:JurisdictionName = $jur
                    and (
                        g:Jurisdiction/g:Subgroup/g:TIN = $etrTin
                        or (empty(g:Jurisdiction/g:Subgroup) and empty($etrTin))
                    )
                ]"/>
            <assert test="not($matchingSummary/g:SafeHarbour = 'GIR1206') or g:ETRException/g:UTPRSafeHarbour/g:CITRate">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - ETRException', '70049', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string($jur),
                    concat('Subgroup TIN=', $etrTin)
                ))"/> When SafeHarbour is GIR1206 (Transitional UTPR) for the matching jurisdiction or subgroup, UTPRSafeHarbour and CITRate must be provided in ETRException.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70050" errorType="Other record errors" ruleId="70050">
        <p class="rule">When the SafeHarbour element has the input of GIR1207, GIR1208 or GIR1209 for a jurisdiction (or for a subgroup), then the Non-MaterialCE element must be completed for that jurisdiction (or for that subgroup) (i.e., where the Summary/Jurisdiction/JurisdictionName = JurisdictionSection/Jurisdiction, or if Summary/Jurisdiction/Subgroup is completed, then also match where Summary/Jurisdiction/Subgroup/TIN = JurisdictionSection/GLoBETax/ETR/SubGroup/TIN)</p>
        <p class="description">When the SafeHarbour element has the input of GIR1207, GIR1208 or GIR1209 for a jurisdiction (or for a subgroup), then the Non-MaterialCE element must be completed for that jurisdiction (or for that subgroup)</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus">
            <let name="jur" value="ancestor::g:JurisdictionSection/g:Jurisdiction"/>
            <let name="etrTin" value="ancestor::g:ETR/g:SubGroup/g:TIN"/>
            <let name="matchingSummary" value="
                ancestor::g:GLOBEBody/g:Summary[
                    g:Jurisdiction/g:JurisdictionName = $jur
                    and (
                        g:Jurisdiction/g:Subgroup/g:TIN = $etrTin
                        or (empty(g:Jurisdiction/g:Subgroup) and empty($etrTin))
                    )
                ]"/>
            <assert test="not($matchingSummary/g:SafeHarbour[. = 'GIR1207' or . = 'GIR1208' or . = 'GIR1209'])
                          or g:ETRComputation/g:Non-MaterialCE">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - ETRException', '70050', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string($jur),
                    concat('Subgroup TIN=', $etrTin)
                ))"/> When SafeHarbour is GIR1207, GIR1208, or GIR1209 (Permanent Safe Harbour) for the matching jurisdiction or subgroup, Non-MaterialCE must be provided in ETRComputation.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70051" errorType="Other record errors" ruleId="70051">
        <p class="rule">When the SafeHarbour element has the input of GIR1208 for a jurisdiction (or for a subgroup), then the AggregateSimplified element must be completed for that jurisdiction (or for that subgroup) (i.e., where the Summary/Jurisdiction/JurisdictionName = JurisdictionSection/Jurisdiction, or if Summary/Jurisdiction/Subgroup is completed, then also match where Summary/Jurisdiction/Subgroup/TIN = JurisdictionSection/GLoBETax/ETR/SubGroup/TIN)</p>
        <p class="description">When the SafeHarbour element has the input of GIR1208 for a jurisdiction (or for a subgroup), then the AggregateSimplified element must be completed for that jurisdiction (or for that subgroup)</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:Non-MaterialCE">
            <let name="jur" value="ancestor::g:JurisdictionSection/g:Jurisdiction"/>
            <let name="etrTin" value="ancestor::g:ETR/g:SubGroup/g:TIN"/>
            <let name="matchingSummary" value="
                ancestor::g:GLOBEBody/g:Summary[
                    g:Jurisdiction/g:JurisdictionName = $jur
                    and (
                        g:Jurisdiction/g:Subgroup/g:TIN = $etrTin
                        or (empty(g:Jurisdiction/g:Subgroup) and empty($etrTin))
                    )
                ]"/>
            <assert test="not($matchingSummary/g:SafeHarbour = 'GIR1208') or g:RFY/g:AggregateSimplified">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - ETRException', '70051', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string($jur),
                    concat('Subgroup TIN=', $etrTin)
                ))"/> When SafeHarbour is GIR1208 (permanent ETR test) for the matching jurisdiction or subgroup, AggregateSimplified must be provided in Non-MaterialCE/RFY.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70052" errorType="Other record errors" ruleId="70052">
        <p class="rule">When the SafeHarbour element has the input of GIR1209 for a jurisdiction (or for a subgroup), then the SubstanceExclusion element must be completed for that jurisdiction (or for that subgroup) (i.e., where the Summary/Jurisdiction/JurisdictionName = JurisdictionSection/Jurisdiction, or if Summary/Jurisdiction/Subgroup is completed, then also match where Summary/Jurisdiction/Subgroup/TIN = JurisdictionSection/GLoBETax/ETR/SubGroup/TIN)</p>
        <p class="description">The Routine Profit Test for NMCEs requires the SubstanceExclusion element to be completed</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus">
            <let name="jur" value="ancestor::g:JurisdictionSection/g:Jurisdiction"/>
            <let name="etrTin" value="ancestor::g:ETR/g:SubGroup/g:TIN"/>
            <let name="matchingSummary" value="
                ancestor::g:GLOBEBody/g:Summary[
                    g:Jurisdiction/g:JurisdictionName = $jur
                    and (
                        g:Jurisdiction/g:Subgroup/g:TIN = $etrTin
                        or (empty(g:Jurisdiction/g:Subgroup) and empty($etrTin))
                    )
                ]"/>
            <assert test="not($matchingSummary/g:SafeHarbour = 'GIR1209') or g:ETRComputation/g:OverallComputation/g:SubstanceExclusion">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - ETRException', '70052', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string($jur),
                    concat('Subgroup TIN=', $etrTin)
                ))"/> When SafeHarbour is GIR1209 (permanent routine profit test) for the matching jurisdiction or subgroup, SubstanceExclusion must be provided in OverallComputation.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70053" errorType="Other record errors" ruleId="70053">
        <p class="rule">When the SafeHarbour element has the input of GIR1205 for a jurisdiction (or for a subgroup) then the SubstanceExclusion element must be completed for that jurisdiction (or for a subgroup). Unless the Profit element is either 0 or a negative value (i.e., where the Summary/Jurisdiction/JurisdictionName = JurisdictionSection/Jurisdiction, or if Summary/Jurisdiction/Subgroup is completed, then also match where Summary/Jurisdiction/Subgroup/TIN = JurisdictionSection/GLoBETax/ETR/SubGroup/TIN)</p>
        <p class="description">The Routine Profits Test for the Transitional CbCR safe harbour must be completed, unless the Profit for the jurisdiction is 0 or a negative value.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus">
            <let name="jur" value="ancestor::g:JurisdictionSection/g:Jurisdiction"/>
            <let name="etrTin" value="ancestor::g:ETR/g:SubGroup/g:TIN"/>
            <let name="matchingSummary" value="
                ancestor::g:GLOBEBody/g:Summary[
                    g:Jurisdiction/g:JurisdictionName = $jur
                    and (
                        g:Jurisdiction/g:Subgroup/g:TIN = $etrTin
                        or (empty(g:Jurisdiction/g:Subgroup) and empty($etrTin))
                    )
                ]"/>
            <let name="profit" value="g:ETRException/g:TransitionalCbCRSafeHarbour/g:Profit"/>
            <assert test="not($matchingSummary/g:SafeHarbour = 'GIR1205')
                          or g:ETRComputation/g:OverallComputation/g:SubstanceExclusion
                          or number($profit) &lt;= 0">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - ETRException', '70053', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string($jur),
                    concat('Subgroup TIN=', $etrTin)
                ))"/> When SafeHarbour is GIR1205 (transitional routine profit test) for the matching jurisdiction or subgroup, SubstanceExclusion must be provided in OverallComputation, unless Profit is zero or negative.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70054" errorType="Other record errors" ruleId="70054">
        <p class="rule">RevocationYear is only to be provided when the status is FALSE</p>
        <p class="description">RevocationYear is only to be provided when the status is FALSE. When the Status is TRUE, the election has been made and has not been revoked. When the Status is FALSE, this indicates that the election has been revoked, as such the RevocationYear is only to be provided when the status is FALSE.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:Election/*/g:RevocationYear[../g:Status castable as xs:boolean]">
            <assert test="xs:boolean(../g:Status) = false()">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - Elections', '70054', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> RevocationYear should only be provided when Status is 'false'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70055" errorType="Other record errors" ruleId="70055">
        <p class="rule">The OutstandingBalance should be equal to the following calculation: QualOwnerIntentBalance + Additions - Reductions</p>
        <p class="description">The OutStandingBalance amount does not equal the provided figures.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:Election/g:Art3.2.1.c/g:OutstandingBalance">
            <assert test="f:integersWithin1pct(number(.), number(../g:QualOwnerIntentBalance) + number(../g:Additions) - number(../g:Reductions))">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - Elections', '70055', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> OutstandingBalance must equal QualOwnerIntentBalance + Additions - Reductions, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70056" errorType="Other record errors" ruleId="70056">
        <p class="rule">RevocationYear is only to be provided when the status is FALSE</p>
        <p class="description">RevocationYear is only to be provided when the status is FALSE. When the Status is TRUE, the election has been made and has not been revoked. When the Status is FALSE, this indicates that the election has been revoked, as such the RevocationYear is only to be provided when the status is FALSE.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:CEComputation/g:Elections/*/g:RevocationYear[../g:Status castable as xs:boolean]">
            <assert test="xs:boolean(../g:Status) = false()">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - Elections', '70056', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> In CEComputation Elections, RevocationYear should only be provided when Status is 'false'.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70057" errorType="Other record errors" ruleId="70057">
        <p class="rule">If the AggregatedReporting is completed, then the CEComputations TIN should match to a TIN of the tax consolidated group used for purposes of Covered Taxes in the jurisdiction, if available.</p>
        <p class="description">The TIN provided for the CE Computations must match to a TIN of the tax consolidated group used for purposes of Covered Taxes in the jurisdiction, if available.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:CEComputation[g:Elections/g:AggregatedReporting]">
            <assert test="g:TIN = g:Elections/g:AggregatedReporting/g:TaxConsolGroupTIN">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - Elections', '70057', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When AggregatedReporting is present, the CEComputation TIN must match TaxConsolGroupTIN.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70058" errorType="Other record errors" ruleId="70058">
        <p class="rule">The InvestmentEntityTIN must not match the CEComputations TIN</p>
        <p class="description">The CE who is making the election under article 7.6 must be different from the investment entity who the election is made in respect of (i.e. label 3.2.4.5.1 of the GIR must be different from 3.2.4.5.2.)</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:CEComputation/g:Elections/g:Art7.6/g:InvestmentEntityTIN">
            <assert test=". != ancestor::g:CEComputation/g:TIN">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - Elections', '70058', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> The InvestmentEntityTIN must not be the same as the CEComputation TIN.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70059" errorType="Other record errors" ruleId="70059">
        <p class="rule">Each code for this AdjustmentItem element cannot be used more than once per ETR element in the Jurisdiction Section.</p>
        <p class="description">Each code for this AdjustmentItem element cannot be used more than once per ETR element in the Jurisdiction Section.</p>
        <rule context="g:OverallComputation/g:NetGlobeIncome/g:Adjustments/g:AdjustmentItem">
            <assert test="not(../preceding-sibling::g:Adjustments/g:AdjustmentItem = .)">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (ETR Calculation)', '70059', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> Each code for this AdjustmentItem element cannot be used more than once per ETR element in the JurisdictionSection.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70060" errorType="Other record errors" ruleId="70060">
        <p class="rule">When the 'AdjustmentItem' element contains the value GIR2025 then the 'IntShippingIncome' element must be completed</p>
        <p class="description">An adjustment under article 3.3 has been made without completing the relevant table at 3.2.4.4.a.</p>
        <rule context="g:OverallComputation/g:NetGlobeIncome/g:Adjustments[g:AdjustmentItem = 'GIR2025']">
            <assert test="exists(../g:IntShippingIncome)">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (ETR Calculation)', '70060', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> When AdjustmentItem is GIR2025, IntShippingIncome must be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70061" errorType="Other record errors" ruleId="70061">
        <p class="rule">When the 'Art4.6.1' election has the value of TRUE, the AdjustmentItem for the AdjustedCoveredTax must contain GIR2711 and the 'amount' must be a negative</p>
        <p class="description">When the 'Art4.6.1' election has the value of TRUE, the AdjustmentItem for the AdjustedCoveredTax must contain GIR2711 and the 'amount' must be a negative</p>
        <rule context="g:OverallComputation/g:AdjustedCoveredTax/g:Adjustments[
            ancestor::g:ETR/g:Election/*[local-name() = 'Art4.6.1'] = true()
        ]">
            <assert test="
                ../g:Adjustments[g:AdjustmentItem = 'GIR2711']
            ">
                <value-of select="f:prefix('Other record errors', 'OverallComputation (ETR Calculation) - AdjustedCoveredTax', '70061', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> When Art4.6.1 election is active, AdjustedCoveredTax Adjustments must contain AdjustmentItem GIR2711.
            </assert>
        </rule>
        <rule context="g:OverallComputation/g:AdjustedCoveredTax/g:Adjustments[g:AdjustmentItem = 'GIR2711']">
            <assert test="number(g:Amount) &lt; 0">
                <value-of select="f:prefix('Other record errors', 'OverallComputation (ETR Calculation) - AdjustedCoveredTax', '70061', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> The Amount for AdjustmentItem GIR2711 must be negative. (Amount = <value-of select="g:Amount"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70062" errorType="Other record errors" ruleId="70062">
        <p class="rule">If the AdjustmentItem element has the value of GIR2720, then the total of the AdjustedCoveredTax for the jurisdiction cannot be a negative.</p>
        <p class="description">The Excess Negative Tax Expense cannot reduce the AdjustedCoveredTaxes for a jurisdiction below 0</p>
        <rule context="g:OverallComputation/g:AdjustedCoveredTax[g:Adjustments/g:AdjustmentItem = 'GIR2720']">
            <assert test="number(g:Total) &gt;= 0">
                <value-of select="f:prefix('Other record errors', 'OverallComputation (ETR Calculation) - AdjustedCoveredTax', '70062', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> When AdjustmentItem GIR2720 is present, AdjustedCoveredTax/Total must not be negative. (Total = <value-of select="g:Total"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70063" errorType="Other record errors" ruleId="70063">
        <p class="rule">Each code for this AdjustmentItem element cannot be used more than once per ETR element in the Jurisdiction Section.</p>
        <p class="description">Each code for this AdjustmentItem element cannot be used more than once per ETR element in the Jurisdiction Section.</p>
        <rule context="g:OverallComputation/g:AdjustedCoveredTax/g:Adjustments/g:AdjustmentItem">
            <assert test="
                count(../../g:Adjustments/g:AdjustmentItem[. = current()]) = 1
            ">
                <value-of select="f:prefix('Other record errors', 'OverallComputation (ETR Calculation) - AdjustedCoveredTax', '70063', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> Each AdjustmentItem code must be used only once in AdjustedCoveredTax Adjustments. (Duplicate: <value-of select="."/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70064" errorType="Other record errors" ruleId="70064">
        <p class="rule">The PostFilingAdjust / DeferTaxAsset / Total should equal the following calculation: sum of all 'PostFilingAdjust / DeferTaxAsset / AmountAttributed / Amount'</p>
        <p class="description">The PostFilingAdjust / DeferTaxAsset / Total should equal the following calculation: sum of all 'PostFilingAdjust / DeferTaxAsset / AmountAttributed / Amount'</p>
        <rule context="g:PostFilingAdjust/g:DeferTaxAsset[g:AmountAttributed]">
            <assert test="f:integersWithin1pct(number(g:Total), sum(g:AmountAttributed/g:Amount))">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - PostFilingAdjust', '70064', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> DeferTaxAsset/Total must equal the sum of AmountAttributed/Amount, within 1% margin.
                (Total = <value-of select="g:Total"/>,
                 sum = <value-of select="sum(g:AmountAttributed/g:Amount)"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70065" errorType="Other record errors" ruleId="70065">
        <p class="rule">The PostFilingAdjust / CoveredTaxRefund / Total should equal the following calculation: Sum of all 'PostFilingAdjust / CoveredTaxRefund / AmountAttributed / Amount'</p>
        <p class="description">The PostFilingAdjust / CoveredTaxRefund / Total should equal the following calculation: Sum of all 'PostFilingAdjust / CoveredTaxRefund / AmountAttributed / Amount'</p>
        <rule context="g:PostFilingAdjust/g:CoveredTaxRefund[g:AmountAttributed]">
            <assert test="f:integersWithin1pct(number(g:Total), sum(g:AmountAttributed/g:Amount))">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - PostFilingAdjust', '70065', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> CoveredTaxRefund/Total must equal the sum of AmountAttributed/Amount, within 1% margin.
                (Total = <value-of select="g:Total"/>,
                 sum = <value-of select="sum(g:AmountAttributed/g:Amount)"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70066" errorType="Other record errors" ruleId="70066">
        <p class="rule">The Year should correspond to or be before the YYYY value reported in the Period Start Date</p>
        <p class="description">The provided year for the Loss Carry Back must be a prior Fiscal Year and must be the same as or prior to the Reporting Fiscal Year.</p>
        <rule context="g:PostFilingAdjust/g:DeferTaxAsset/g:AmountAttributed/g:Year[. castable as xs:date][ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:Start castable as xs:date]">
            <assert test="
                xs:date(.) &lt; xs:date(ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:Start)
            ">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - PostFilingAdjust', '70066', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> DeferTaxAsset AmountAttributed Year must be before Period/Start.
                (Year = <value-of select="."/>,
                 Period/Start = <value-of select="ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:Start"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70067" errorType="Other record errors" ruleId="70067">
        <p class="rule">If more than one AmountAttributed is provided, the years cannot be the same</p>
        <p class="description">If more than one AmountAttributed is provided, the years cannot be the same</p>
        <rule context="g:PostFilingAdjust/g:DeferTaxAsset[count(g:AmountAttributed) &gt; 1]">
            <assert test="
                count(g:AmountAttributed/g:Year) = count(distinct-values(g:AmountAttributed/g:Year))
            ">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - PostFilingAdjust', '70067', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> DeferTaxAsset AmountAttributed Years must be unique.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70068" errorType="Other record errors" ruleId="70068">
        <p class="rule">The Year should correspond to or be before the YYYY value reported in the Period Start Date</p>
        <p class="description">The provided year for the Loss Carry Back must be a prior Fiscal Year and must be the same as or prior to the Reporting Fiscal Year.</p>
        <rule context="g:PostFilingAdjust/g:CoveredTaxRefund/g:AmountAttributed/g:Year[. castable as xs:date][ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:Start castable as xs:date]">
            <assert test="
                xs:date(.) &lt; xs:date(ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:Start)
            ">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - PostFilingAdjust', '70068', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> CoveredTaxRefund AmountAttributed Year must be before Period/Start.
                (Year = <value-of select="."/>,
                 Period/Start = <value-of select="ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:Start"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70069" errorType="Other record errors" ruleId="70069">
        <p class="rule">If more than one AmountAttributed is provided, the years cannot be the same</p>
        <p class="description">If more than one AmountAttributed is provided, the years cannot be the same</p>
        <rule context="g:PostFilingAdjust/g:CoveredTaxRefund[count(g:AmountAttributed) &gt; 1]">
            <assert test="
                count(g:AmountAttributed/g:Year) = count(distinct-values(g:AmountAttributed/g:Year))
            ">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - PostFilingAdjust', '70069', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> CoveredTaxRefund AmountAttributed Years must be unique.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70070" errorType="Other record errors" ruleId="70070">
        <p class="rule">The year cannot be a date which is after the Period End Date</p>
        <p class="description">The deemed distribution tax election under article 7.3.1 has been elected for a year which is not the Reporting Fiscal Year or a prior Fiscal Year</p>
        <rule context="g:DeemedDistTax/g:Election/g:Recapture/g:Year[. castable as xs:date][ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End castable as xs:date]">
            <assert test="
                xs:date(.) &lt;= xs:date(ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End)
            ">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeemedDistTax', '70070', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> Recapture Year must not be after Period End.
                (Year = <value-of select="."/>,
                 Period/End = <value-of select="ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70071" errorType="Other record errors" ruleId="70071">
        <p class="rule">The year cannot contain a date which is 4 years or more before the Period End Date (i.e. Reporting Fiscal Year and previous 3 Fiscal Years)</p>
        <p class="description">The year cannot contain a date which is 4 years or more before the Period End Date (i.e. Reporting Fiscal Year and previous 3 Fiscal Years)</p>
        <rule context="g:DeemedDistTax/g:Election/g:Recapture[g:Year castable as xs:date][ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End castable as xs:date]">
            <assert test="
                year-from-date(xs:date(ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End))
                - year-from-date(xs:date(g:Year)) &lt;= 3
            ">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeemedDistTax', '70071', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> Recapture Year must be within 3 fiscal years before Period End.
                (Year = <value-of select="g:Year"/>,
                 Period/End = <value-of select="ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70072" errorType="Other record errors" ruleId="70072">
        <p class="rule">The EndAmount is equal to the following calculation: StartAmount - TotalDDT</p>
        <p class="description">The EndAmount is equal to the following calculation: StartAmount - TotalDDT</p>
        <rule context="g:DeemedDistTax/g:Election/g:Recapture">
            <assert test="f:integersWithin1pct(number(g:EndAmount), number(g:StartAmount) - number(g:TotalDDT))">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeemedDistTax', '70072', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> EndAmount must equal StartAmount - TotalDDT, within 1% margin.
                (EndAmount = <value-of select="g:EndAmount"/>,
                 StartAmount = <value-of select="g:StartAmount"/>,
                 TotalDDT = <value-of select="g:TotalDDT"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70073" errorType="Other record errors" ruleId="70073">
        <p class="rule">The EndAmount must not be a negative.</p>
        <p class="description">The EndAmount must not be a negative.</p>
        <rule context="g:DeemedDistTax/g:Election/g:Recapture/g:EndAmount">
            <assert test="number(.) &gt;= 0">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeemedDistTax', '70073', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> Recapture EndAmount must not be negative. (EndAmount = <value-of select="."/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70074" errorType="Other record errors" ruleId="70074">
        <p class="rule">The TotalDDT is equal to the following calculation: DDTYear-0 + DDTYear-1 + DDTYear-2 + DDTYear-3</p>
        <p class="description">The TotalDDT is equal to the following calculation: DDTYear-0 + DDTYear-1 + DDTYear-2 + DDTYear-3</p>
        <rule context="g:DeemedDistTax/g:Election/g:Recapture">
            <let name="expected" value="
                number(*[local-name() = 'DDTYear-0'])
                + number(*[local-name() = 'DDTYear-1'])
                + number(*[local-name() = 'DDTYear-2'])
                + number(*[local-name() = 'DDTYear-3'])
            "/>
            <assert test="f:integersWithin1pct(number(g:TotalDDT), $expected)">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeemedDistTax', '70074', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> TotalDDT must equal DDTYear-0 + DDTYear-1 + DDTYear-2 + DDTYear-3, within 1% margin.
                (TotalDDT = <value-of select="g:TotalDDT"/>,
                 DDTYear-0 = <value-of select="*[local-name() = 'DDTYear-0']"/>,
                 DDTYear-1 = <value-of select="*[local-name() = 'DDTYear-1']"/>,
                 DDTYear-2 = <value-of select="*[local-name() = 'DDTYear-2']"/>,
                 DDTYear-3 = <value-of select="*[local-name() = 'DDTYear-3']"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70075" errorType="Other record errors" ruleId="70075">
        <p class="rule">When the Year equals YYYY value reported in the Period End Date, then the following elements should be completed by entering "0": DDTYear-0, DDTYear-1, DDTYear-2 and DDTYear-3</p>
        <p class="description">When the Year equals YYYY value reported in the Period End Date, then the following elements should be completed by entering "0": DDTYear-0, DDTYear-1, DDTYear-2 and DDTYear-3</p>
        <rule context="g:DeemedDistTax/g:Election/g:Recapture[g:Year castable as xs:date][ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End castable as xs:date][
            year-from-date(xs:date(g:Year)) = year-from-date(xs:date(ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End))
        ]">
            <assert test="
                number(*[local-name() = 'DDTYear-0']) = 0
                and number(*[local-name() = 'DDTYear-1']) = 0
                and number(*[local-name() = 'DDTYear-2']) = 0
                and number(*[local-name() = 'DDTYear-3']) = 0
            ">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeemedDistTax', '70075', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> When Recapture Year matches Period End, DDTYear-0 through DDTYear-3 must all be 0.
                (Year = <value-of select="g:Year"/>,
                 Period/End = <value-of select="ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70076" errorType="Other record errors" ruleId="70076">
        <p class="rule">The TransBlendCFC total should equal the following calculation: Sum of all 'AggAllocTax'</p>
        <p class="description">The TransBlendCFC total should equal the following calculation: Sum of all 'AggAllocTax'</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdjustedCoveredTax/g:TransBlendCFC/g:Total">
            <assert test="f:integersWithin1pct(number(.), sum(../g:CFCJur/g:Allocation/g:AggAllocTax))">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - TransBlendCFC', '70076', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> TransBlendCFC Total must equal the sum of all CFCJur/Allocation/AggAllocTax values, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70077" errorType="Other record errors" ruleId="70077">
        <p class="rule">The total element should be equal to the following calculation: PreRecast + Recast/Lower - Recast/Higher If Recast/Lower and/or Recast/Higher is not provided, then assumed to be 0.</p>
        <p class="description">The total element should be equal to the following calculation: PreRecast + Recast/Lower - Recast/Higher. If Recast/Lower and/or Recast/Higher is not provided, then assumed to be 0.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Total">
            <let name="expected" value="
                f:n(../g:PreRecast)
                + f:n(../g:Recast/g:Lower)
                - f:n(../g:Recast/g:Higher)
            "/>
            <assert test="f:integersWithin1pct(number(.), $expected)">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeferTaxAdjustAmt', '70077', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> DeferTaxAdjustAmt Total must equal PreRecast + Recast/Lower - Recast/Higher, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70078" errorType="Other record errors" ruleId="70078">
        <p class="rule">The BefRecastAdjust element should be equal to the following calculation: DefTaxAmt - DiffCarryValue + GLoBEValue.</p>
        <p class="description">The BefRecastAdjust element should be equal to the following calculation: DefTaxAmt - DiffCarryValue + GLoBEValue</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:BefRecastAdjust">
            <assert test="f:integersWithin1pct(number(.), number(../g:DefTaxAmt) - number(../g:DiffCarryValue) + number(../g:GLoBEValue))">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeferTaxAdjustAmt', '70078', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> BefRecastAdjust must equal DefTaxAmt - DiffCarryValue + GLoBEValue, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70079" errorType="Other record errors" ruleId="70079">
        <p class="rule">The PreRecast element should be equal to the following calculation: BefRecastAdjust + TotalAdjust</p>
        <p class="description">The PreRecast element should be equal to the following calculation: BefRecastAdjust + TotalAdjust</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:PreRecast">
            <assert test="f:integersWithin1pct(number(.), number(../g:BefRecastAdjust) + number(../g:TotalAdjust))">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeferTaxAdjustAmt', '70079', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> PreRecast must equal BefRecastAdjust + TotalAdjust, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70080" errorType="Other record errors" ruleId="70080">
        <p class="rule">Each code for this AdjustmentItem element cannot be used more than once per ETR element in the Jurisdiction Section.</p>
        <p class="description">Each code for this AdjustmentItem element cannot be used more than once per ETR element in the Jurisdiction Section.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustments/g:AdjustmentItem">
            <assert test="not(../preceding-sibling::g:Adjustments/g:AdjustmentItem[. = current()])">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeferTaxAdjustAmt', '70080', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> Each AdjustmentItem code must be used only once in DeferTaxAdjustAmt.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70081" errorType="Other record errors" ruleId="70081">
        <p class="rule">The total element should be equal to the following calculation: DeferredTaxAssetStart - DeferredTaxAssetExcluded OR DeferredTaxAssetRecast - DeferredTaxAssetExcluded</p>
        <p class="description">The total element should be equal to the following calculation: DeferredTaxAssetStart - DeferredTaxAssetExcluded OR DeferredTaxAssetRecast - DeferredTaxAssetExcluded</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Transition/g:DeferredTaxAssets/g:Total">
            <assert test="
                f:integersWithin1pct(number(.), number(../g:DeferredTaxAssetStart) - number(../g:DeferredTaxAssetExcluded))
                or
                f:integersWithin1pct(number(.), number(../g:DeferredTaxAssetRecast) - number(../g:DeferredTaxAssetExcluded))
            ">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeferTaxAdjustAmt', '70081', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> DeferredTaxAssets Total must equal either DeferredTaxAssetStart - DeferredTaxAssetExcluded or DeferredTaxAssetRecast - DeferredTaxAssetExcluded, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70082" errorType="Other record errors" ruleId="70082">
        <p class="rule">When the DeferredTaxAssets element is provided, then one of DeferredTaxAssetStart or DeferredTaxAssetRecast must contain the value of '0'</p>
        <p class="description">To calculate the Deferred tax assets taken into account for GloBE purposes, ensure that either the DeferredTaxAsset at the start of the year or the DefferedTaxAsset recast at the minimum rate is used, both values cannot be used. Therefore, ensure that when calculating the DeferredTaxAsset/total element, that one of DeferredTaxAssetStart or DeferredTaxAssetRecast contains the value of 0</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Transition/g:DeferredTaxAssets">
            <assert test="number(g:DeferredTaxAssetStart) = 0 or number(g:DeferredTaxAssetRecast) = 0">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - DeferTaxAdjustAmt', '70082', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> One of DeferredTaxAssetStart or DeferredTaxAssetRecast must be 0.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70083" errorType="Other record errors" ruleId="70083">
        <p class="rule">The Remaining value should equal the following calculation: PriorYearBalance + GeneratedInRFY - UtilizedInRFY</p>
        <p class="description">The Remaining value should equal the following calculation: PriorYearBalance + GeneratedInRFY - UtilizedInRFY</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:ExcessNegTaxExpense/g:Remaining">
            <assert test="f:integersWithin1pct(number(.), number(../g:PriorYearBalance) + number(../g:GeneratedInRFY) - number(../g:UtilizedInRFY))">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - ExcessNegTaxExpense', '70083', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> Remaining must equal PriorYearBalance + GeneratedInRFY - UtilizedInRFY, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70084" errorType="Other record errors" ruleId="70084">
        <p class="rule">If the AdjustmentItem element has the value of GIR2719, then the value reported in the 'amount' element should be the same as the integer reported in the GeneratedInRFY element</p>
        <p class="description">In the 'AdjustedCoveredTax' element, a lodger can select from a list of possible adjustments, and must report the following 'Name of adjustment (enumeration) and the amount of said adjustment'. If the selected 'adjustment' has the 'AdjustmentItem' value of 'GIR2719', then the value which is entered into the 'amount' element should then be an exact match to the integer reported in the GeneratedInRFY element .</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:ExcessNegTaxExpense/g:GeneratedInRFY">
            <assert test="not(ancestor::g:OverallComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustments[g:AdjustmentItem = 'GIR2719'])
                          or f:integersWithin1pct(number(.), number(ancestor::g:OverallComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustments[g:AdjustmentItem = 'GIR2719']/g:Amount))">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - ExcessNegTaxExpense', '70084', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> If AdjustmentItem GIR2719 is present, its Amount must match GeneratedInRFY, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70085" errorType="Other record errors" ruleId="70085">
        <p class="rule">If the AdjustmentItem element has the value of GIR2720, then the value reported in the 'amount' element should be the same as the integer reported in the UtilizedInRFY element</p>
        <p class="description">If the AdjustedItem element has the value of GIR2720, then the value reported in the 'amount' element should be the same as the integer reported in the UtilizedInRFY element</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:ExcessNegTaxExpense/g:UtilizedInRFY">
            <assert test="not(ancestor::g:OverallComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustments[g:AdjustmentItem = 'GIR2720'])
                          or f:integersWithin1pct(number(.), number(ancestor::g:OverallComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustments[g:AdjustmentItem = 'GIR2720']/g:Amount))">
                <value-of select="f:prefix('Other record errors', 'AdjustedCoveredTax - ExcessNegTaxExpense', '70085', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> If AdjustmentItem GIR2720 is present, its Amount must match UtilizedInRFY, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70086" errorType="Other record errors" ruleId="70086">
        <p class="rule">The ExcessProfits integer is equal to the following calculation: NetGlobeIncome/Total - SubstanceExclusion/Total. If SubstanceExclusion/Total is not provided, then should be treated as a 0 value. If the NetGlobeIncome/Total - SubstanceExclusion/Total results in a number less than 0, then ExcessProfits must equal to 0.</p>
        <p class="description">The ExcessProfits integer is equal to the following calculation: NetGlobeIncome/Total - SubstanceExclusion/Total. If SubstanceExclusion/Total is not provided, then should be treated as a 0 value. If the NetGlobeIncome/Total - SubstanceExclusion/Total results in a number less than 0, then ExcessProfits must equal to 0.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:ExcessProfits">
            <let name="diff" value="
                f:n(../g:NetGlobeIncome/g:Total)
                - f:n(../g:SubstanceExclusion/g:Total)
            "/>
            <assert test="
                if ($diff &gt; 0)
                then f:integersWithin1pct(number(.), $diff)
                else number(.) = 0
            ">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '70086', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> ExcessProfits must equal max(0, NetGlobeIncome/Total - SubstanceExclusion/Total): when positive, within 1% margin, and otherwise exactly 0.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70087" errorType="Other record errors" ruleId="70087">
        <p class="rule">The Total integer for the SubstanceExclusion is equal to the following calculation: PayrollCost * PayrollMarkUp + TangibleAssetValue * TangibleAssetMarkup</p>
        <p class="description">The Total integer for the SubstanceExclusion is equal to the following calculation: PayrollCost * PayrollMarkUp + TangibleAssetValue * TangibleAssetMarkup</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:SubstanceExclusion/g:Total">
            <let name="expected" value="
                number(../g:PayrollCost) * number(../g:PayrollMarkUp)
                + number(../g:TangibleAssetValue) * number(../g:TangibleAssetMarkup)
            "/>
            <assert test="f:integersWithin1pct(number(.), $expected)">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '70087', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> SubstanceExclusion/Total must equal (PayrollCost * PayrollMarkUp) + (TangibleAssetValue * TangibleAssetMarkup), within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70088" errorType="Other record errors" ruleId="70088">
        <p class="rule">The Art4.1.5 element must be completed if the OverallComputation/NetGlobeIncome/Total is a negative value</p>
        <p class="description">The Art4.1.5 element must be completed if the OverallComputation/NetGlobeIncome/Total is a negative value</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation">
            <assert test="
                if (number(g:NetGlobeIncome/g:Total) &lt; 0)
                then exists(g:AdditionalTopUpTax/g:Art4.1.5)
                else true()">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '70088', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> If NetGlobeIncome/Total is negative, Art4.1.5 must be provided in AdditionalTopUpTax.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70089" errorType="Other record errors" ruleId="70089">
        <p class="rule">The AdjustedCoveredTax value should be a negative value</p>
        <p class="description">The AdjustedCoveredTax value should be a negative value</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdditionalTopUpTax/g:Art4.1.5/g:AdjustedCoveredTax">
            <assert test="number(.) &lt;= 0">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '70089', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> AdjustedCoveredTax in Art4.1.5 must be negative.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70090" errorType="Other record errors" ruleId="70090">
        <p class="rule">The GlobeLoss element must be the same as OverallComputation/NetGlobeIncome/Total value.</p>
        <p class="description">The GlobeLoss element must be the same as OverallComputation/NetGlobeIncome/Total value.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdditionalTopUpTax/g:Art4.1.5/g:GlobeLoss">
            <assert test="f:integersWithin1pct(number(.), number(ancestor::g:OverallComputation/g:NetGlobeIncome/g:Total))">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '70090', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> GlobeLoss must equal NetGlobeIncome/Total, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70091" errorType="Other record errors" ruleId="70091">
        <p class="rule">The ExpectedAdjustedCoveredTax must be equal to the following calculation: GlobeLoss * 15%</p>
        <p class="description">The ExpectedAdjustedCoveredTax must be equal to the following calculation: GlobeLoss * 15%</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdditionalTopUpTax/g:Art4.1.5/g:ExpectedAdjustedCoveredTax">
            <assert test="f:integersWithin1pct(number(.), number(../g:GlobeLoss) * 1.5e-1)">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '70091', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> ExpectedAdjustedCoveredTax must equal GlobeLoss multiplied by 15%, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70092" errorType="Other record errors" ruleId="70092">
        <p class="rule">The AdditionalTopUpTax integer is equal to the following calculation: ExpectedAdjustedCoveredTax – AdjustedCoveredTax. If the ExpectedAdjustedCoveredTax - AdjustedCoveredTax results in a number less than 0, then AdditionalTopUpTax must equal to 0.</p>
        <p class="description">The AdditionalTopUpTax integer is equal to the following calculation: ExpectedAdjustedCoveredTax - AdjustedCoveredTax. If the ExpectedAdjustedCoveredTax - AdjustedCoveredTax results in a number less than 0, then AdditionalTopUpTax must equal to 0.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdditionalTopUpTax/g:Art4.1.5/g:AdditionalTopUpTax">
            <assert test="
                if (number(../g:AdjustedCoveredTax) &lt; number(../g:ExpectedAdjustedCoveredTax))
                then f:integersWithin1pct(number(.), number(../g:ExpectedAdjustedCoveredTax) - number(../g:AdjustedCoveredTax))
                else number(.) = 0
            ">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '70092', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> AdditionalTopUpTax must be exactly 0 unless AdjustedCoveredTax is less than ExpectedAdjustedCoveredTax, in which case it must equal the difference (within 1% margin).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70093" errorType="Other record errors" ruleId="70093">
        <p class="rule">The Year must not be greater than the YYYY value reported in the Period End Date</p>
        <p class="description">The Year must not be greater than the YYYY value reported in the Period End Date</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdditionalTopUpTax/g:NONArt4.1.5/g:Year[. castable as xs:date][ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End castable as xs:date]">
            <assert test="xs:date(.) &lt;= xs:date(ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End)">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '70093', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> Year must not be greater than the YYYY value reported in the Period End Date.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70094" errorType="Other record errors" ruleId="70094">
        <p class="rule">When the Articles contain the value of GIR2605, then the Year should be at least '4 years' before the YYYY value reported in the Period End Date.</p>
        <p class="description">When the Articles contain the value of GIR2605, then the Year should be at least '4 years' before the YYYY value reported in the Period End Date</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdditionalTopUpTax/g:NONArt4.1.5[g:Articles = 'GIR2605']/g:Year[. castable as xs:date][ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End castable as xs:date]">
            <assert test="
                year-from-date(xs:date(.)) &lt;= year-from-date(xs:date(ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End)) - 4">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '70094', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> When Articles is GIR2605, Year must be at least 4 years before Period End.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70095" errorType="Other record errors" ruleId="70095">
        <p class="rule">When the Articles contain the value of GIR2602, then the Year should be the fifth Fiscal Year preceding the YYYY value reported in the Period End Date.</p>
        <p class="description">When the Articles contain the value of GIR2602, then the Year should be the fifth Fiscal Year preceding the YYYY value reported in the Period End Date</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdditionalTopUpTax/g:NONArt4.1.5[g:Articles = 'GIR2602']/g:Year[. castable as xs:date][ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End castable as xs:date]">
            <assert test="year-from-date(xs:date(.)) = year-from-date(xs:date(ancestor::g:GLOBEBody/g:FilingInfo/g:Period/g:End)) - 5">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '70095', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> When the Articles contain the value of GIR2602, the Year should be the fifth Fiscal Year preceding the YYYY value reported in the Period End Date.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70096" errorType="Other record errors" ruleId="70096">
        <p class="rule">AdditionalTopUpTax is calculated as follows: Recalculated/TopUpTax - Previous/TopUpTax</p>
        <p class="description">AdditionalTopUpTax is calculated as follows: Recalculated/TopUpTax - Previous/TopUpTax</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:AdditionalTopUpTax/g:NONArt4.1.5/g:AdditionalTopUpTax">
            <assert test="f:integersWithin1pct(number(.), number(../g:Recalculated/g:TopUpTax) - number(../g:Previous/g:TopUpTax))">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - OverallComputation (Top Up Tax Calculation)', '70096', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction)))"/> AdditionalTopUpTax must equal Recalculated/TopUpTax minus Previous/TopUpTax, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70097" errorType="Other record errors" ruleId="70097">
        <p class="rule">The InclusionRatio must equal the following calculation: (NetGlobeIncome - OtherOwnershipAllocation) DIVIDED by NetGlobeIncome</p>
        <p class="description">The InclusionRatio must equal the following calculation: (NetGlobeIncome - OtherOwnershipAllocation) DIVIDED by NetGlobeIncome</p>
        <rule context="g:LowTaxJurisdiction/g:LTCE/g:IIR/g:ParentEntity">
            <assert test="not(../g:NetGlobeIncome) or number(../g:NetGlobeIncome) = 0 or
                           f:integersWithin1pct(
                             number(g:InclusionRatio),
                             (number(../g:NetGlobeIncome) - number(g:OtherOwnershipAllocation))
                              div number(../g:NetGlobeIncome)
                           )">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - IIR', '70097', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('LTCE TIN=', ancestor::g:LTCE/g:TIN)))"/> InclusionRatio must equal (NetGlobeIncome - OtherOwnershipAllocation) / NetGlobeIncome, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70098" errorType="Other record errors" ruleId="70098">
        <p class="rule">The IIR/ParentEntity/TopUpTaxShare must equal the following calculation: IIR/TopUpTax * InclusionRatio</p>
        <p class="description">The IIR/ParentEntity/TopUpTaxShare must equal the following calculation: TopUpTax * InclusionRatio</p>
        <rule context="g:LowTaxJurisdiction/g:LTCE/g:IIR/g:ParentEntity[g:InclusionRatio]">
            <assert test="f:integersWithin1pct(number(g:TopUpTaxShare), number(../g:TopUpTax) * number(g:InclusionRatio))">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - IIR', '70098', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('LTCE TIN=', ancestor::g:LTCE/g:TIN)))"/> TopUpTaxShare must equal TopUpTax * InclusionRatio, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <!--
        Rule 70099 — strict spec compliance (PDF, p.62).

        Known concern: per rule 70103, UTPRPercentage = 0% indicates a carry-forward absorption
        (UTPRTopUpTaxCarryForward > 0), and per rule 70104, UTPRTopUpTaxAttributed can be
        non-zero in that case (carry-forward portion). TotalUTPRTopUpTax is current-period only,
        so summing UTPRTopUpTaxAttributed unfiltered may include prior-period carry-forwards on
        the right-hand side and yield false positives. The PDF text gives no filter clause, so we
        implement it literally — flag here in case OECD clarifies the intent later.
    -->
    <pattern id="rule-70099" errorType="Other record errors" ruleId="70099">
        <p class="rule">The sum of 'UTPRTopUpTaxAttributed' should be equal to the sum of TotalUTPRTopUpTax amount in the JurisdictionSection element in respect to all jurisdictions.</p>
        <p class="description">The sum of 'UTPRTopUpTaxAttributed' should be equal to the sum of TotalUTPRTopUpTax amount in the JurisdictionSection element in respect to all jurisdictions.</p>
        <rule context="g:GLOBEBody[g:UTPRAttribution]">
            <assert test="f:integersWithin1pct(
                            sum(g:JurisdictionSection/g:LowTaxJurisdiction/g:UTPR/g:UTPRCalculation/g:TotalUTPRTopUpTax),
                            sum(g:UTPRAttribution/g:Attribution/g:UTPRTopUpTaxAttributed)
                          )">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - UTPR', '70099', ())"/> The sum of UTPRTopUpTaxAttributed must equal the sum of TotalUTPRTopUpTax across all low-tax jurisdictions, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70100" errorType="Other record errors" ruleId="70100">
        <p class="rule">When the UTPRCalculation is provided and the TotalUTPRTopUpTax element contains a value greater than 0 then the UTPRAttribution must be completed.</p>
        <p class="description">A UTPR Top up tax has been reported and the corresponding attribution of the UTRP has not been reported. Please complete the UTPRAttribution element.</p>
        <rule context="g:GLOBEBody[g:JurisdictionSection/g:LowTaxJurisdiction/g:UTPR/g:UTPRCalculation
                                 /g:TotalUTPRTopUpTax[number(.) &gt; 0]]">
            <assert test="g:UTPRAttribution">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - UTPR', '70100', ())"/> When TotalUTPRTopUpTax is greater than 0, UTPRAttribution must be completed.
            </assert>
        </rule>
    </pattern>

    <!--
        Rules 70101 / 70102 — PDF contradiction (p.62):
            Rule text says "...must be completed unless UTPRTopUpTaxCarryForward contains '0'",
            which literally means: required when CarryForward != 0.
            Error message says "must be completed as there is no carry forward amount..."
            which means: required when CarryForward = 0 (or absent).

        We follow the error message + business logic (consistent with 70103/70104):
        when CarryForward = 0 / missing, the jurisdiction is participating in fresh
        UTPR allocation, so substance metrics (Employees, TangibleAssetValue) are needed.
        The literal rule-text reading would invert the semantics and conflict with 70103.
    -->
    <pattern id="rule-70101" errorType="Other record errors" ruleId="70101">
        <p class="rule">The Employees must be completed unless the UTPRTopUpTaxCarryForward contains the value of '0'</p>
        <p class="description">The employees element must be completed as there is no carry forward amount that still needs to be allocated to this jurisdiction</p>
        <rule context="g:UTPRAttribution/g:Attribution[not(g:UTPRTopUpTaxCarryForward) or
                                                   number(g:UTPRTopUpTaxCarryForward) = 0]">
            <assert test="g:Employees">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - UTPR', '70101', (concat('UTPRAttribution DocRefId=', ancestor::g:UTPRAttribution/g:DocSpec/stf:DocRefId)))"/> Employees must be completed unless UTPRTopUpTaxCarryForward is provided and non-zero.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70102" errorType="Other record errors" ruleId="70102">
        <p class="rule">The TangibleAssetValue must be completed unless the UTPRTopUpTaxCarryForward contains the value of '0'</p>
        <p class="description">The TangibleAssetValue element must be completed as there is no carry forward amount that still needs to be allocated to this jurisdiction</p>
        <rule context="g:UTPRAttribution/g:Attribution[not(g:UTPRTopUpTaxCarryForward) or
                                                   number(g:UTPRTopUpTaxCarryForward) = 0]">
            <assert test="g:TangibleAssetValue">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - UTPR', '70102', (concat('UTPRAttribution DocRefId=', ancestor::g:UTPRAttribution/g:DocSpec/stf:DocRefId)))"/> TangibleAssetValue must be completed unless UTPRTopUpTaxCarryForward is provided and non-zero.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70103" errorType="Other record errors" ruleId="70103">
        <p class="rule">The UTPRPercentage must be 0% when the UTPRTopUpTaxCarryForward is greater than 0. If the UTPRTopUpTaxCarryForward is 0, then the UTPRPercentage can only be 0% when all UTPR jurisdictions have a UTPR Percentage of 0 in the Reporting Fiscal Year.</p>
        <p class="description">The UTPRPercentage must be 0% when the UTPRTopUpTaxCarryForward is greater than 0. If the UTPRTopUpTaxCarryForward is 0, then the UTPRPercentage can only be 0% when all UTPR jurisdictions have a UTPR Percentage of 0 in the Reporting Fiscal Year.</p>
        <rule context="g:UTPRAttribution/g:Attribution[number(g:UTPRTopUpTaxCarryForward) &gt; 0]">
            <assert test="number(g:UTPRPercentage) = 0">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - UTPR', '70103', (concat('UTPRAttribution DocRefId=', ancestor::g:UTPRAttribution/g:DocSpec/stf:DocRefId)))"/> UTPRPercentage must be 0% when UTPRTopUpTaxCarryForward is greater than 0.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70104" errorType="Other record errors" ruleId="70104">
        <p class="rule">The UTPRTopUpTaxCarriedForward cannot be a negative value.</p>
        <p class="description">The UTPRTopUpTaxCarriedForward must be a positive value</p>
        <rule context="g:UTPRAttribution/g:Attribution/g:UTPRTopUpTaxCarriedForward">
            <assert test="number(.) &gt;= 0">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - UTPR', '70104', (concat('UTPRAttribution DocRefId=', ancestor::g:UTPRAttribution/g:DocSpec/stf:DocRefId)))"/> UTPRTopUpTaxCarriedForward must be a non-negative value.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70105" errorType="Other record errors" ruleId="70105">
        <p class="rule">The UTPRTopUpTaxCarriedForward is equal to the following calculation UTPRTopUpTaxCarryForward + UTPRTopUpTaxAttributed - AddCashTaxExpense</p>
        <p class="description">The UTPRTopUpTaxCarriedForward is equal to the following calculation UTPRTopUpTaxCarryForward + UTPRTopUpTaxAttributed - AddCashTaxExpense</p>
        <rule context="g:UTPRAttribution/g:Attribution[g:UTPRTopUpTaxCarriedForward]">
            <assert test="f:rule70105Holds(
                            number(g:UTPRTopUpTaxCarriedForward),
                            number(g:UTPRTopUpTaxCarryForward)
                            + number(g:UTPRTopUpTaxAttributed)
                            - number(g:AddCashTaxExpense))">
                <value-of select="f:prefix('Other record errors', 'JurisdictionSection - UTPR', '70105', (concat('UTPRAttribution DocRefId=', ancestor::g:UTPRAttribution/g:DocSpec/stf:DocRefId)))"/> UTPRTopUpTaxCarriedForward must equal UTPRTopUpTaxCarryForward + UTPRTopUpTaxAttributed - AddCashTaxExpense<value-of select="f:parameterChoice('rule70105Comparison', $rule70105Comparison, map{
                    'exact':             '',
                    'integer-tolerance': ', within 1% margin'
                })"/>.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70106" errorType="Other record errors" ruleId="70106">
        <p class="rule">The OtherTIN must not be the same as the CEComputations/TIN.</p>
        <p class="description">The OtherTIN must not be the same as the CEComputations/TIN.</p>
        <rule context="g:CEComputation/g:AdjustedFANIL/g:Adjustment/g:CrossBorderAdjustments/g:OtherTIN">
            <assert test="text() != ancestor::g:CEComputation/g:TIN/text()">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedFANIL', '70106', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> OtherTIN in CrossBorderAdjustments must not be the same as the CEComputation TIN.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70107" errorType="Other record errors" ruleId="70107">
        <p class="rule">Where the Exception element is TRUE, then the CrossBorderAdjustements must not be provided for that CEComputation section.</p>
        <p class="description">When the UPE is wholly owned by holders of Ownership Interests in respect of which Article 7.1 applies, and the Filing Constituent Entity reported “exception, wholly-owned” in column 3.2.4.1.d.5, the Filing Constituent Entity shall not complete Table 3.2.4.1.c with respect to the UPE (and with respect to Tax Transparent Entities wholly owned by the UPE through a Tax Transparent Structure and located in the UPE jurisdiction to which Article 3.5.1(b) applies). (see note 3.2.4.1.c of the GIR)</p>
        <rule context="g:CEComputation/g:AdjustedFANIL/g:Adjustment/g:UPEAdjustments/g:Reductions/g:Exception[. castable as xs:boolean][xs:boolean(.)]">
            <assert test="not(ancestor::g:Adjustment/g:CrossBorderAdjustments)">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedFANIL', '70107', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When Exception is provided, CrossBorderAdjustments must not be completed for the UPE.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70108" errorType="Other record errors" ruleId="70108">
        <p class="rule">When the 'Basis' is GIR1901, GIR1902, GIR1905, GIR1906 then the 'EntityOwner/TaxRate' element or 'IndOwners/TaxRate' element must be completed</p>
        <p class="description">When the 'Basis' is GIR1901, GIR1902, GIR1905, GIR1906 then the 'EntityOwner/TaxRate' element or 'IndOwners/TaxRate' element must be completed</p>
        <rule context="g:CEComputation/g:AdjustedFANIL/g:Adjustment/g:UPEAdjustments[
            g:Basis = 'GIR1901' or g:Basis = 'GIR1902' or
            g:Basis = 'GIR1905' or g:Basis = 'GIR1906'
        ]/g:IdentificationOfOwners">
            <assert test="
                g:EntityOwner/g:TaxRate or g:IndOwners/g:TaxRate
            ">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedFANIL', '70108', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When Basis is GIR1901, GIR1902, GIR1905, or GIR1906, EntityOwner/TaxRate or IndOwners/TaxRate must be completed.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70109" errorType="Other record errors" ruleId="70109">
        <p class="rule">When the 'Basis' is GIR1907 then the 'ResCountryCode' element must be completed (i.e. the choice must be 'IndOwners')</p>
        <p class="description">When the 'Basis' is GIR1907 then the 'ResCountryCode' element must be completed (i.e. the choice must be 'IndOwners')</p>
        <rule context="g:CEComputation/g:AdjustedFANIL/g:Adjustment/g:UPEAdjustments[
            g:Basis = 'GIR1907'
        ]/g:IdentificationOfOwners">
            <assert test="g:IndOwners/g:ResCountryCode">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedFANIL', '70109', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When Basis is GIR1907, IndOwners/ResCountryCode must be completed.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70110" errorType="Other record errors" ruleId="70110">
        <p class="rule">When the 'Basis' is GIR1903 or GIR1908, then the IndOwners element must be completed</p>
        <p class="description">When the 'Basis' is GIR1903 or GIR1908, then the IndOwners element must be completed</p>
        <rule context="g:CEComputation/g:AdjustedFANIL/g:Adjustment/g:UPEAdjustments[
            g:Basis = 'GIR1903' or g:Basis = 'GIR1908'
        ]/g:IdentificationOfOwners">
            <assert test="g:IndOwners">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedFANIL', '70110', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When Basis is GIR1903 or GIR1908, IndOwners must be completed.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70111" errorType="Other record errors" ruleId="70111">
        <p class="rule">When the 'Basis' is GIR1904 or GIR1909, then the 'ExTypeOfEntity' must be completed (i.e. the choice must be 'EntityOwner')</p>
        <p class="description">When the 'Basis' is GIR1904 or GIR1909, then the 'ExTypeOfEntity' must be completed (i.e. the choice must be 'EntityOwner')</p>
        <rule context="g:CEComputation/g:AdjustedFANIL/g:Adjustment/g:UPEAdjustments[
            g:Basis = 'GIR1904' or g:Basis = 'GIR1909'
        ]/g:IdentificationOfOwners">
            <assert test="g:EntityOwner/g:ExTypeOfEntity">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedFANIL', '70111', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When Basis is GIR1904 or GIR1909, EntityOwner/ExTypeOfEntity must be completed.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70112" errorType="Other record errors" ruleId="70112">
        <p class="rule">When the 'Basis' is GIR1904, then the 'ExTypeOfEntity' must not contain the value of GIR2805.</p>
        <p class="description">When the 'Basis' is GIR1904, then the 'ExTypeOfEntity' must not contain the value of GIR2805.</p>
        <rule context="g:CEComputation/g:AdjustedFANIL/g:Adjustment/g:UPEAdjustments[
            g:Basis = 'GIR1904'
        ]/g:IdentificationOfOwners/g:EntityOwner/g:ExTypeOfEntity">
            <assert test=". != 'GIR2805'">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedFANIL', '70112', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When Basis is GIR1904, ExTypeOfEntity must not be GIR2805.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70113" errorType="Other record errors" ruleId="70113">
        <p class="rule">When the 'Basis' is GIR1909, then the 'ExTypeOfEntity' must not contain the value of GIR2804.</p>
        <p class="description">When the 'Basis' is GIR1909, then the 'ExTypeOfEntity' must not contain the value of GIR2804.</p>
        <rule context="g:CEComputation/g:AdjustedFANIL/g:Adjustment/g:UPEAdjustments[
            g:Basis = 'GIR1909'
        ]/g:IdentificationOfOwners/g:EntityOwner/g:ExTypeOfEntity">
            <assert test=". != 'GIR2804'">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedFANIL', '70113', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When Basis is GIR1909, ExTypeOfEntity must not be GIR2804.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70114" errorType="Other record errors" ruleId="70114">
        <p class="rule">If two values are provided for the 'Amount', then one value must be negative and the other value positive (i.e. both values of the integer cannot be positive or negative)</p>
        <p class="description">If two values are provided for the 'Amount', then one value must be negative and the other value positive (i.e. both values of the integer cannot be positive or negative)</p>
        <rule context="g:CEComputation/g:NetGlobeIncome/g:Adjustments[count(g:Amount) = 2]">
            <assert test="f:amountPairHasOppositeSigns(g:Amount)">
                <value-of select="f:prefix('Other record errors', 'CEComputation/NetGlobeIncome', '70114', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> If two Amount values are provided, one must be negative and the other positive.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70115" errorType="Other record errors" ruleId="70115">
        <p class="rule">When the 'AdjustmentItem' element contains the value GIR2022 and/or GIR2023 then the 'UPEAdjustments' element must be completed</p>
        <p class="description">An adjustment under article 7.1 or 7.2 can only be selected when the table at 3.2.4.1.d has been completed.</p>
        <rule context="g:CEComputation/g:NetGlobeIncome/g:Adjustments[
            g:AdjustmentItem = 'GIR2022' or g:AdjustmentItem = 'GIR2023'
        ]">
            <assert test="ancestor::g:CEComputation/g:AdjustedFANIL/g:Adjustment/g:UPEAdjustments">
                <value-of select="f:prefix('Other record errors', 'CEComputation/NetGlobeIncome', '70115', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When AdjustmentItem is GIR2022 or GIR2023, UPEAdjustments must be completed.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70116" errorType="Other record errors" ruleId="70116">
        <p class="rule">When the 'AdjustmentItem' element contains the value GIR2025 then the 'IntShippingIncome' element must be completed</p>
        <p class="description">An adjustment under article 3.3 has been made without completing the relevant table at 3.2.4.4.a.</p>
        <rule context="g:CEComputation/g:NetGlobeIncome/g:Adjustments[
            g:AdjustmentItem = 'GIR2025'
        ]">
            <assert test="ancestor::g:CEComputation/g:NetGlobeIncome/g:IntShippingIncome">
                <value-of select="f:prefix('Other record errors', 'CEComputation/NetGlobeIncome', '70116', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When AdjustmentItem is GIR2025, IntShippingIncome must be completed.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70117" errorType="Other record errors" ruleId="70117">
        <p class="rule">When the 'AdjustmentItem' element contains the value GIR2024 then the 'Art7.6' element must be completed</p>
        <p class="description">An adjustment under article 7.6 has been made without completing the relevant table at 3.2.4.5.</p>
        <rule context="g:CEComputation/g:NetGlobeIncome/g:Adjustments[
            g:AdjustmentItem = 'GIR2024'
        ]">
            <assert test="ancestor::g:CEComputation/g:Elections/g:Art7.6">
                <value-of select="f:prefix('Other record errors', 'CEComputation/NetGlobeIncome', '70117', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When AdjustmentItem is GIR2024, Art7.6 must be completed in CEComputation Elections.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70118" errorType="Other record errors" ruleId="70118">
        <p class="rule">If two values are provided for the 'Amount', then one value must be negative and the other value positive (i.e. both values of the integer cannot be positive or negative)</p>
        <p class="description">If two values are provided for the 'Amount', then one value must be negative and the other value positive (i.e. both values of the integer cannot be positive or negative)</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:CEComputation/g:AdjustedCoveredTax/g:Adjustments[count(g:Amount) = 2]">
            <assert test="f:amountPairHasOppositeSigns(g:Amount)">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedCoveredTax', '70118', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When two Amount values are provided in Adjustments, one must be negative and the other positive.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70119" errorType="Other record errors" ruleId="70119">
        <p class="rule">Each code for this AdjustmentItem element cannot be used more than once per ETR element in the Jurisdiction Section.</p>
        <p class="description">Each code for this AdjustmentItem element cannot be used more than once per ETR element in the Jurisdiction Section.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:CEComputation/g:AdjustedCoveredTax/g:Adjustments/g:AdjustmentItem">
            <assert test="not(
                ancestor::g:CEComputation
                    /g:AdjustedCoveredTax/g:Adjustments/g:AdjustmentItem
                    [. = current() and generate-id() != generate-id(current())]
            )">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedCoveredTax', '70119', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> Each AdjustmentItem code in CEComputation/AdjustedCoveredTax/Adjustments must be used only once per CEComputation.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70120" errorType="Other record errors" ruleId="70120">
        <p class="rule">The Total element shall equal the following calculation: DeferTaxExpense + Sum of all values reported in Adjustments/Amount + Recast/Higher + Recast/Lower (if any element is not provided, it is treated as a 0 value)</p>
        <p class="description">The Total element shall equal the following calculation: DeferTaxExpense + Sum of all values reported in Adjustments/Amount + Recast/Higher + Recast/Lower (if any element is not provided, it is treated as a 0 value)</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:CEComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Total">
            <let name="expected" value="
                f:n(../g:DeferTaxExpense)
                + f:dsum(../g:Adjustment/g:Amount)
                + f:dsum(../g:Adjustment/g:Recast/g:Higher)
                + f:dsum(../g:Adjustment/g:Recast/g:Lower)
            "/>
            <assert test="f:integersWithin1pct(number(.), $expected)">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedCoveredTax', '70120', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> DeferTaxAdjustAmt/Total must equal DeferTaxExpense plus the sum of Adjustment/Amount, Recast/Higher, and Recast/Lower, within 1% margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70121" errorType="Other record errors" ruleId="70121">
        <p class="rule">Each code for this AdjustmentItem element cannot be used more than once per ETR element in the Jurisdiction Section.</p>
        <p class="description">Each code for this AdjustmentItem element cannot be used more than once per ETR element in the Jurisdiction Section.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:CEComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment/g:AdjustmentItem">
            <assert test="not(
                ancestor::g:CEComputation
                    /g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment/g:AdjustmentItem
                    [. = current() and generate-id() != generate-id(current())]
            )">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedCoveredTax', '70121', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> Each AdjustmentItem code in CEComputation/DeferTaxAdjustAmt/Adjustment must be used only once per CEComputation.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70122" errorType="Other record errors" ruleId="70122">
        <p class="rule">If two values are provided for the Amount element, then one value must be negative and the other value positive (i.e. the values of the integer cannot be both positive or negative)</p>
        <p class="description">If two values are provided for the Amount element, then one value must be negative and the other value positive (i.e. the values of the integer cannot be both positive or negative)</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:CEComputation/g:AdjustedCoveredTax/g:DeferTaxAdjustAmt/g:Adjustment[count(g:Amount) = 2]">
            <assert test="f:amountPairHasOppositeSigns(g:Amount)">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedCoveredTax', '70122', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> When two Amount values are provided in DeferTaxAdjustAmt/Adjustment, one must be negative and the other positive.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70123" errorType="Other record errors" ruleId="70123">
        <p class="rule">The Additions element must not have a negative value.</p>
        <p class="description">The Additions element must not have a negative value.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:CEComputation/g:AdjustedIncomeTax/g:CrossAllocation/g:Additions">
            <assert test="number(.) &gt;= 0">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedIncomeTax', '70123', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> CrossAllocation Additions must not be negative.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-70124" errorType="Other record errors" ruleId="70124">
        <p class="rule">The Reductions element must not be a positive value.</p>
        <p class="description">The Reductions element must not be a positive value.</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:CEComputation/g:AdjustedIncomeTax/g:CrossAllocation/g:Reductions">
            <assert test="number(.) &lt;= 0">
                <value-of select="f:prefix('Other record errors', 'CEComputation/AdjustedIncomeTax', '70124', (concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId), string(ancestor::g:JurisdictionSection/g:Jurisdiction), concat('CE TIN=', ancestor::g:CEComputation/g:TIN)))"/> CrossAllocation Reductions must not be positive.
            </assert>
        </rule>
    </pattern>

</schema>
