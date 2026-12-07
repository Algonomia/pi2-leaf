<?xml version="1.0" encoding="UTF-8"?>
<!-- The GIRs come as escaped text so that each is parsed on its own and an unreadable one is named. -->
<xsl:stylesheet version="3.0"
                xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:map="http://www.w3.org/2005/xpath-functions/map"
                xmlns:t="urn:algoreg:gir-tools:v1"
                xmlns:f="urn:local:functions"
                exclude-result-prefixes="#all">
    <xsl:output method="text"/>

    <xsl:variable name="OECD_NS" select="'urn:oecd:ties:globe:v2'"/>
    <xsl:variable name="TEST_DOC_TYPES" select="('OECD10', 'OECD11', 'OECD12', 'OECD13')"/>
    <xsl:variable name="HEADER_INVARIANTS" select="('TransmittingCountry', 'ReceivingCountry', 'MessageType', 'ReportingPeriod')"/>
    <xsl:variable name="BODY_ORDER" select="('FilingInfo', 'GeneralSection', 'Summary', 'JurisdictionSection', 'UTPRAttribution')"/>
    <xsl:variable name="XML_INDENTED" select="map {'method': 'xml', 'encoding': 'UTF-8', 'omit-xml-declaration': false(), 'indent': true()}"/>

    <xsl:mode name="output" on-no-match="shallow-copy"/>

    <xsl:template match="/t:Request">
        <xsl:variable name="girsByTimestamp" as="map(*)*">
            <xsl:perform-sort select="f:readOecdGirs(.)">
                <xsl:sort select="?timestamp"/>
            </xsl:perform-sort>
        </xsl:variable>
        <xsl:variable name="consistentGirs" select="f:withConsistentHeaders($girsByTimestamp)"/>
        <xsl:variable name="state" select="f:replay($consistentGirs)"/>
        <xsl:variable name="consolidation">
            <xsl:apply-templates select="$girsByTimestamp[last()]?globe" mode="output">
                <xsl:with-param name="state" select="$state" tunnel="yes"/>
                <xsl:with-param name="messageRefId" select="@messageRefId" tunnel="yes"/>
                <xsl:with-param name="timestamp" select="@timestamp" tunnel="yes"/>
            </xsl:apply-templates>
        </xsl:variable>
        <xsl:value-of select="
            if (empty($girsByTimestamp)) then f:fail('noInput', 'No GIR to consolidate.')
            else serialize($consolidation, $XML_INDENTED)"/>
    </xsl:template>

    <xsl:function name="f:readOecdGirs" as="map(*)*">
        <xsl:param name="request" as="element(t:Request)"/>
        <xsl:sequence select="for $index in 1 to count($request/t:Gir) return f:readOecdGir($request/t:Gir[$index], $index)"/>
    </xsl:function>

    <xsl:function name="f:readOecdGir" as="map(*)">
        <xsl:param name="gir" as="element(t:Gir)"/>
        <xsl:param name="index" as="xs:integer"/>
        <xsl:variable name="name" select="string($gir/@name)"/>
        <xsl:variable name="doc" select="f:parse($gir)"/>
        <xsl:variable name="globe" select="$doc/*"/>
        <xsl:variable name="messageSpec" select="f:child($globe, 'MessageSpec')"/>
        <xsl:variable name="timestamp" select="f:text(f:child($messageSpec, 'Timestamp'))"/>
        <xsl:sequence select="
            if (local-name($globe) ne 'GLOBE_OECD') then
                if (exists($doc//*[local-name() = 'GLOBE_OECD']))
                then f:fail('notOecd', $name || ': the root element is ' || local-name($globe) || ', not GLOBE_OECD. Convert national GIRs with their pipeline''s toOecd first.')
                else f:fail('missingGlobe', $name || ': the root element is ' || local-name($globe) || ', not GLOBE_OECD.')
            else if (namespace-uri($globe) ne $OECD_NS) then
                f:fail('notOecd', $name || ': GLOBE_OECD is in namespace ''' || namespace-uri($globe) || ''', not ''' || $OECD_NS || '''. Convert national GIRs with their pipeline''s toOecd first.')
            else if (empty($messageSpec)) then f:fail('missingMessageSpec', $name || ': no MessageSpec.')
            else if (not($timestamp castable as xs:dateTime)) then
                f:fail('invalidTimestamp', $name || ': missing or invalid MessageSpec/Timestamp ''' || $timestamp || '''.')
            else map {'name': $name, 'index': $index, 'globe': $globe, 'messageSpec': $messageSpec, 'timestamp': xs:dateTime($timestamp)}"/>
    </xsl:function>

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

    <xsl:function name="f:withConsistentHeaders" as="map(*)*">
        <xsl:param name="girs" as="map(*)*"/>
        <xsl:variable name="latestGir" select="$girs[last()]"/>
        <xsl:iterate select="$girs">
            <xsl:param name="messageRefIdOwners" as="map(*)" select="map {}"/>
            <xsl:on-completion select="$girs"/>
            <xsl:variable name="gir" select="."/>
            <xsl:variable name="mismatchedHeader" select="$HEADER_INVARIANTS[f:header($gir, .) ne f:header($latestGir, .)][1]"/>
            <xsl:variable name="messageRefId" select="f:header($gir, 'MessageRefId')"/>
            <xsl:sequence select="
                if (exists($mismatchedHeader)) then f:fail('headerMismatch', 'MessageSpec/' || $mismatchedHeader || ' differs: '''
                    || f:header($gir, $mismatchedHeader) || ''' in ' || $gir?name || ', ''' || f:header($latestGir, $mismatchedHeader) || ''' in ' || $latestGir?name || '.')
                else if ($messageRefId ne '' and map:contains($messageRefIdOwners, $messageRefId)) then f:fail('duplicateMessage', 'MessageRefId '''
                    || $messageRefId || ''' is used by both ' || $messageRefIdOwners($messageRefId) || ' and ' || $gir?name || ': the same message is given twice.')
                else ()"/>
            <xsl:next-iteration>
                <xsl:with-param name="messageRefIdOwners" select="map:put($messageRefIdOwners, $messageRefId, $gir?name)"/>
            </xsl:next-iteration>
        </xsl:iterate>
    </xsl:function>

    <xsl:function name="f:header" as="xs:string">
        <xsl:param name="gir" as="map(*)"/>
        <xsl:param name="name" as="xs:string"/>
        <xsl:sequence select="f:text(f:child($gir?messageSpec, $name))"/>
    </xsl:function>

    <!-- usedDocRefIds: every DocRefId met, current or not: a DocRefId is never reused. -->
    <xsl:function name="f:replay" as="map(*)">
        <xsl:param name="girs" as="map(*)*"/>
        <xsl:iterate select="$girs">
            <xsl:param name="state" as="map(*)" select="map {'records': map {}, 'bodies': map {}, 'bodyOrder': (), 'usedDocRefIds': map {}, 'filingDeletedBodies': (), 'insertion': 0}"/>
            <xsl:on-completion select="$state"/>
            <xsl:variable name="gir" select="."/>
            <xsl:variable name="stateAfterBodies" as="map(*)">
                <xsl:iterate select="$gir?globe/*[local-name() = 'GLOBEBody']">
                    <xsl:param name="state" as="map(*)" select="$state"/>
                    <xsl:on-completion select="$state"/>
                    <xsl:variable name="bodyId" select="$gir?index || '-' || position()"/>
                    <xsl:next-iteration>
                        <xsl:with-param name="state" select="f:applyBody($state, $gir, ., $bodyId)"/>
                    </xsl:next-iteration>
                </xsl:iterate>
            </xsl:variable>
            <xsl:next-iteration>
                <xsl:with-param name="state" select="f:dropDeletedBodies($stateAfterBodies, $gir)"/>
            </xsl:next-iteration>
        </xsl:iterate>
    </xsl:function>

    <xsl:function name="f:applyBody" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="gir" as="map(*)"/>
        <xsl:param name="body" as="element()"/>
        <xsl:param name="bodyId" as="xs:string"/>
        <xsl:iterate select="$body/*[f:child(., 'DocSpec')]">
            <xsl:param name="state" as="map(*)" select="$state"/>
            <xsl:param name="targetBodyId" as="xs:string?" select="()"/>
            <xsl:on-completion select="$state"/>
            <xsl:variable name="record" select="f:readRecord($gir, .)"/>
            <xsl:variable name="recordApplied" select="f:applyRecord($state, $record, $body, $bodyId, $targetBodyId)"/>
            <xsl:next-iteration>
                <xsl:with-param name="state" select="$recordApplied?state"/>
                <xsl:with-param name="targetBodyId" select="$recordApplied?targetBodyId"/>
            </xsl:next-iteration>
        </xsl:iterate>
    </xsl:function>

    <xsl:function name="f:readRecord" as="map(*)">
        <xsl:param name="gir" as="map(*)"/>
        <xsl:param name="element" as="element()"/>
        <xsl:variable name="docSpec" select="f:child($element, 'DocSpec')"/>
        <xsl:variable name="docType" select="f:text(f:child($docSpec, 'DocTypeIndic'))"/>
        <xsl:variable name="docRefId" select="f:text(f:child($docSpec, 'DocRefId'))"/>
        <xsl:variable name="corrDocRefId" select="f:text(f:child($docSpec, 'CorrDocRefId'))"/>
        <xsl:variable name="where" select="$gir?name || ': ' || local-name($element)"/>
        <xsl:sequence select="
            if ($docType = $TEST_DOC_TYPES) then f:fail('testData', $where || ' holds test data (' || $docType || ').')
            else if (not($docType = ('OECD0', 'OECD1', 'OECD2', 'OECD3'))) then f:fail('unknownDocType', $where || ': unknown DocTypeIndic ''' || $docType || '''.')
            else if ($docRefId eq '') then f:fail('missingDocRefId', $where || ' ' || $docType || ': no DocRefId.')
            else if ($docType = ('OECD2', 'OECD3') and $corrDocRefId eq '') then f:fail('missingCorrDocRefId', $where || ' ' || $docType || ' ''' || $docRefId || ''': no CorrDocRefId.')
            else map {'element': $element, 'section': local-name($element), 'docType': $docType, 'docRefId': $docRefId, 'corrDocRefId': $corrDocRefId,
                      'where': $where || ' ' || $docType}"/>
    </xsl:function>

    <xsl:function name="f:applyRecord" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="record" as="map(*)"/>
        <xsl:param name="body" as="element()"/>
        <xsl:param name="bodyId" as="xs:string"/>
        <xsl:param name="targetBodyId" as="xs:string?"/>
        <xsl:sequence select="
            if ($record?docType eq 'OECD1') then f:addRecord($state, $record, $body, $bodyId, $targetBodyId)
            else if ($record?docType eq 'OECD0') then f:resendRecord($state, $record)
            else if ($record?docType eq 'OECD2') then f:correctRecord($state, $record, $targetBodyId)
            else f:deleteRecord($state, $record, $targetBodyId)"/>
    </xsl:function>

    <xsl:function name="f:addRecord" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="record" as="map(*)"/>
        <xsl:param name="body" as="element()"/>
        <xsl:param name="bodyId" as="xs:string"/>
        <xsl:param name="targetBodyId" as="xs:string?"/>
        <xsl:variable name="placement" select="f:placement($state, $record, $body, $bodyId, $targetBodyId)"/>
        <xsl:variable name="claimedState" select="f:claimDocRefId($placement?state, $record)"/>
        <xsl:variable name="insertion" select="$claimedState?insertion + 1"/>
        <xsl:variable name="addedRecord" select="map {'element': $record?element, 'bodyId': $placement?targetBodyId, 'insertion': $insertion}"/>
        <xsl:variable name="stateWithRecord" select="f:withRecord($claimedState, $record?docRefId, $addedRecord) => map:put('insertion', $insertion)"/>
        <xsl:sequence select="map {'state': $stateWithRecord, 'targetBodyId': $placement?targetBodyId}"/>
    </xsl:function>

    <xsl:function name="f:placement" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="record" as="map(*)"/>
        <xsl:param name="body" as="element()"/>
        <xsl:param name="bodyId" as="xs:string"/>
        <xsl:param name="targetBodyId" as="xs:string?"/>
        <xsl:sequence select="
            if ($record?section eq 'FilingInfo') then map {'state': f:withNewBody($state, $body, $bodyId), 'targetBodyId': $bodyId}
            else if (exists($targetBodyId)) then map {'state': $state, 'targetBodyId': $targetBodyId}
            else if (empty($state?bodyOrder)) then map {'state': f:withNewBody($state, $body, $bodyId), 'targetBodyId': $bodyId}
            else if (count($state?bodyOrder) eq 1) then map {'state': $state, 'targetBodyId': $state?bodyOrder}
            else f:fail('ambiguousBody', $record?where || ': its GLOBEBody has no FilingInfo to tell which of the '
                || count($state?bodyOrder) || ' consolidated GLOBEBody it adds to.')"/>
    </xsl:function>

    <xsl:function name="f:withNewBody" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="body" as="element()"/>
        <xsl:param name="bodyId" as="xs:string"/>
        <xsl:sequence select="$state
            => map:put('bodies', map:put($state?bodies, $bodyId, $body))
            => map:put('bodyOrder', ($state?bodyOrder, $bodyId))"/>
    </xsl:function>

    <xsl:function name="f:claimDocRefId" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="record" as="map(*)"/>
        <xsl:variable name="docRefId" select="$record?docRefId"/>
        <xsl:sequence select="if (map:contains($state?usedDocRefIds, $docRefId))
            then f:fail('duplicateDocRefId', $record?where || ': DocRefId ''' || $docRefId || ''' was already used (' || $state?usedDocRefIds($docRefId) || ').')
            else map:put($state, 'usedDocRefIds', map:put($state?usedDocRefIds, $docRefId, $record?where))"/>
    </xsl:function>

    <xsl:function name="f:withRecord" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="docRefId" as="xs:string"/>
        <xsl:param name="currentRecord" as="map(*)"/>
        <xsl:sequence select="map:put($state, 'records', map:put($state?records, $docRefId, $currentRecord))"/>
    </xsl:function>

    <xsl:function name="f:resendRecord" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="record" as="map(*)"/>
        <xsl:variable name="resentRecord" select="$state?records($record?docRefId)"/>
        <xsl:variable name="targetBodyId" select="
            if (exists($resentRecord)) then
                if (local-name($resentRecord?element) ne $record?section)
                then f:fail('sectionMismatch', $record?where || ': DocRefId ''' || $record?docRefId || ''' refers to a ' || local-name($resentRecord?element) || '.')
                else $resentRecord?bodyId
            else if (count($state?bodyOrder) eq 1) then $state?bodyOrder
            else f:fail(if (empty($state?bodyOrder)) then 'unknownCorrDocRefId' else 'ambiguousBody', $record?where || ': resends DocRefId '''
                || $record?docRefId || ''', which matches no record, and the consolidation has ' || count($state?bodyOrder) || ' GLOBEBody.')"/>
        <xsl:sequence select="map {'state': $state, 'targetBodyId': $targetBodyId}"/>
    </xsl:function>

    <xsl:function name="f:correctRecord" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="record" as="map(*)"/>
        <xsl:param name="targetBodyId" as="xs:string?"/>
        <xsl:variable name="correctedRecord" select="f:referencedRecord($state, $record)"/>
        <xsl:variable name="claimedState" select="if ($record?docRefId ne $record?corrDocRefId) then f:claimDocRefId($state, $record) else $state"/>
        <xsl:variable name="correction" select="map:put($correctedRecord, 'element', $record?element)"/>
        <xsl:variable name="correctedState" select="f:withoutRecord($claimedState, $record?corrDocRefId) => f:withRecord($record?docRefId, $correction)"/>
        <xsl:variable name="nextTargetBodyId" select="if ($record?section eq 'FilingInfo') then $correctedRecord?bodyId else $targetBodyId"/>
        <xsl:sequence select="map {'state': $correctedState, 'targetBodyId': $nextTargetBodyId}"/>
    </xsl:function>

    <xsl:function name="f:referencedRecord" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="record" as="map(*)"/>
        <xsl:variable name="referencedRecord" select="$state?records($record?corrDocRefId)"/>
        <xsl:sequence select="
            if (empty($referencedRecord)) then f:fail('unknownCorrDocRefId', $record?where || ': CorrDocRefId ''' || $record?corrDocRefId || ''' '
                || (if (map:contains($state?usedDocRefIds, $record?corrDocRefId))
                    then 'was already corrected or deleted; corrections must refer to the latest DocRefId.'
                    else 'matches no record of the earlier GIRs.'))
            else if (local-name($referencedRecord?element) ne $record?section) then f:fail('sectionMismatch', $record?where || ': CorrDocRefId '''
                || $record?corrDocRefId || ''' refers to a ' || local-name($referencedRecord?element) || ', not a ' || $record?section || '.')
            else $referencedRecord"/>
    </xsl:function>

    <xsl:function name="f:withoutRecord" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="docRefId" as="xs:string"/>
        <xsl:sequence select="map:put($state, 'records', map:remove($state?records, $docRefId))"/>
    </xsl:function>

    <xsl:function name="f:deleteRecord" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="record" as="map(*)"/>
        <xsl:param name="targetBodyId" as="xs:string?"/>
        <xsl:variable name="deletedRecord" select="f:referencedRecord($state, $record)"/>
        <xsl:variable name="claimedState" select="f:claimDocRefId($state, $record)"/>
        <xsl:variable name="stateWithoutRecord" select="f:withoutRecord($claimedState, $record?corrDocRefId)"/>
        <xsl:variable name="filingDeletedBodies" select="($stateWithoutRecord?filingDeletedBodies, $deletedRecord?bodyId)"/>
        <xsl:sequence select="if ($record?section eq 'FilingInfo')
            then map {'state': map:put($stateWithoutRecord, 'filingDeletedBodies', $filingDeletedBodies), 'targetBodyId': $deletedRecord?bodyId}
            else map {'state': $stateWithoutRecord, 'targetBodyId': $targetBodyId}"/>
    </xsl:function>

    <xsl:function name="f:dropDeletedBodies" as="map(*)">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="gir" as="map(*)"/>
        <xsl:variable name="orphanDocRefIds" select="$state?filingDeletedBodies ! f:docRefIdsOfBody($state, .)"/>
        <xsl:variable name="keptBodyOrder" select="$state?bodyOrder[not(. = $state?filingDeletedBodies)]"/>
        <xsl:sequence select="if (exists($orphanDocRefIds))
            then f:fail('orphanRecords', $gir?name || ': deletes a FilingInfo, but its GLOBEBody keeps ' || count($orphanDocRefIds) || ' record(s): '
                || string-join(sort($orphanDocRefIds) ! (local-name($state?records(.)?element) || ' ' || .), ', ') || '.')
            else $state => map:put('bodyOrder', $keptBodyOrder) => map:put('filingDeletedBodies', ())"/>
    </xsl:function>

    <xsl:function name="f:docRefIdsOfBody" as="xs:string*">
        <xsl:param name="state" as="map(*)"/>
        <xsl:param name="bodyId" as="xs:string"/>
        <xsl:sequence select="map:keys($state?records)[$state?records(.)?bodyId eq $bodyId]"/>
    </xsl:function>

    <xsl:template match="/*[local-name() = 'GLOBE_OECD']" mode="output">
        <xsl:param name="state" tunnel="yes" as="map(*)?"/>
        <xsl:copy>
            <xsl:apply-templates select="@*, *[local-name() = 'MessageSpec']" mode="#current"/>
            <xsl:for-each select="$state?bodyOrder">
                <xsl:variable name="bodyId" select="."/>
                <xsl:variable name="bodyRecords" select="f:docRefIdsOfBody($state, $bodyId) ! $state?records(.)"/>
                <xsl:copy select="$state?bodies($bodyId)">
                    <xsl:sequence select="@*"/>
                    <xsl:for-each select="$bodyRecords">
                        <xsl:sort select="f:rank($BODY_ORDER, local-name(?element))"/>
                        <xsl:sort select="?insertion"/>
                        <xsl:apply-templates select="?element" mode="output"/>
                    </xsl:for-each>
                </xsl:copy>
            </xsl:for-each>
        </xsl:copy>
    </xsl:template>

    <xsl:function name="f:rank" as="xs:integer">
        <xsl:param name="order" as="xs:string*"/>
        <xsl:param name="name" as="xs:string"/>
        <xsl:sequence select="(index-of($order, $name), count($order) + 1)[1]"/>
    </xsl:function>

    <xsl:template match="text()[not(normalize-space())]" mode="output"/>

    <xsl:template match="*[local-name() = 'MessageSpec']/*[local-name() = 'MessageTypeIndic']" mode="output">
        <xsl:copy>GIR101</xsl:copy>
    </xsl:template>

    <xsl:template match="*[local-name() = 'MessageSpec']/*[local-name() = 'CorrMessageRefId']" mode="output"/>

    <xsl:template match="*[local-name() = 'MessageSpec']/*[local-name() = 'MessageRefId']" mode="output">
        <xsl:param name="messageRefId" tunnel="yes" as="attribute()?"/>
        <xsl:copy><xsl:value-of select="($messageRefId, .)[1]"/></xsl:copy>
    </xsl:template>

    <xsl:template match="*[local-name() = 'MessageSpec']/*[local-name() = 'Timestamp']" mode="output">
        <xsl:param name="timestamp" tunnel="yes" as="attribute()?"/>
        <xsl:copy><xsl:value-of select="($timestamp, .)[1]"/></xsl:copy>
    </xsl:template>

    <xsl:template match="*[local-name() = 'DocSpec']/*[local-name() = 'DocTypeIndic']" mode="output">
        <xsl:copy>OECD1</xsl:copy>
    </xsl:template>

    <xsl:template match="*[local-name() = 'DocSpec']/*[local-name() = ('CorrDocRefId', 'CorrMessageRefId')]" mode="output"/>
</xsl:stylesheet>
