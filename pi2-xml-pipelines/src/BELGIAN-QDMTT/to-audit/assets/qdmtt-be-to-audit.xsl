<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:audit="urn:algoreg:audit:v1"
    exclude-result-prefixes="audit">

    <xsl:output method="xml" indent="yes" encoding="UTF-8"/>

    <!-- ============================================================ -->
    <!--                       TOP-LEVEL ACCESSORS                    -->
    <!-- ============================================================ -->

    <xsl:variable name="body"               select="/*[local-name()='Declaration_Pillar2']/*[local-name()='QdmttBody']"/>
    <xsl:variable name="bodyPath"           select="'/Declaration_Pillar2[1]/QdmttBody[1]'"/>
    <xsl:variable name="identification"     select="$body/*[local-name()='Identification']"/>
    <xsl:variable name="identificationPath" select="concat($bodyPath, '/Identification[1]')"/>
    <xsl:variable name="cfs"                select="$identification/*[local-name()='CFS']"/>
    <xsl:variable name="groupStructure"     select="$body/*[local-name()='GroupStructure']"/>
    <xsl:variable name="groupStructurePath" select="concat($bodyPath, '/GroupStructure[1]')"/>
    <xsl:variable name="subgroups"          select="$body/*[local-name()='SubGroup']"/>
    <xsl:variable name="prepayments"        select="$body/*[local-name()='Prepayments']"/>
    <xsl:variable name="prepaymentsPath"    select="concat($bodyPath, '/Prepayments[1]')"/>
    <xsl:variable name="computation"        select="$body/*[local-name()='ComputationModule']"/>
    <xsl:variable name="computationPath"    select="concat($bodyPath, '/ComputationModule[1]')"/>
    <xsl:variable name="contact"            select="$body/*[local-name()='PointOfContact']"/>
    <xsl:variable name="contactPath"        select="concat($bodyPath, '/PointOfContact[1]')"/>
    <xsl:variable name="presentationCurrency"
                  select="normalize-space($cfs/*[local-name()='CfsCurrencyNotEuro' or local-name()='CfsCurrencyEuro'][1]/*[local-name()='CfsCurrency'])"/>

    <xsl:template name="abs-path">
        <xsl:param name="node" select="."/>
        <xsl:for-each select="$node[1]/ancestor-or-self::*">
            <xsl:variable name="nm" select="local-name()"/>
            <xsl:value-of select="concat('/', $nm, '[', count(preceding-sibling::*[local-name()=$nm]) + 1, ']')"/>
        </xsl:for-each>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                      CELLS AND ROWS                           -->
    <!-- ============================================================ -->

    <xsl:template name="type">
        <xsl:param name="kind"/>
        <xsl:param name="unit" select="''"/>
        <xsl:choose>
            <xsl:when test="$kind = 'beTin'"><audit:string pattern="[0-9]{{10}}"/></xsl:when>
            <xsl:when test="$kind = 'tin'"><audit:string minLength="1" maxLength="200"/></xsl:when>
            <xsl:when test="$kind = 'name'"><audit:string minLength="1" maxLength="256"/></xsl:when>
            <xsl:when test="$kind = 'text'"><audit:string minLength="1" maxLength="200"/></xsl:when>
            <xsl:when test="$kind = 'country'"><audit:string minLength="2" maxLength="2" pattern="[A-Z]{{2}}"/></xsl:when>
            <xsl:when test="$kind = 'currency'"><audit:string minLength="3" maxLength="3" pattern="[A-Z]{{3}}"/></xsl:when>
            <xsl:when test="$kind = 'iban'"><audit:string pattern="[A-Z]{{2}}[0-9]{{2}}[A-Z0-9]{{11,30}}"/></xsl:when>
            <xsl:when test="$kind = 'bic'"><audit:string pattern="[a-zA-Z0-9]{{8}}|[a-zA-Z0-9]{{11}}"/></xsl:when>
            <xsl:when test="$kind = 'email'"><audit:string minLength="1" maxLength="200" pattern="\S+@\S+"/></xsl:when>
            <xsl:when test="$kind = 'dialCode'"><audit:string pattern="[0-9]{{1,3}}"/></xsl:when>
            <xsl:when test="$kind = 'phone'"><audit:string pattern="[0-9]{{1,14}}"/></xsl:when>
            <xsl:when test="$kind = 'boolean'"><audit:boolean/></xsl:when>
            <xsl:when test="$kind = 'date'"><audit:date/></xsl:when>
            <xsl:when test="$kind = 'amount'">
                <audit:decimal precision="2">
                    <xsl:if test="$unit != ''"><xsl:attribute name="unit"><xsl:value-of select="$unit"/></xsl:attribute></xsl:if>
                </audit:decimal>
            </xsl:when>
            <xsl:when test="$kind = 'percentage'"><audit:decimal min="0" max="1" precision="4"/></xsl:when>
            <xsl:when test="$kind = 'percentage2'"><audit:decimal min="0" max="1" precision="6"/></xsl:when>
            <xsl:when test="$kind = 'exchangeRate'"><audit:decimal precision="6"/></xsl:when>
            <xsl:when test="$kind = 'globeStatusUpe'">
                <audit:enum>
                    <audit:allowed value="GIR301" viewValue="qdmttBeAudit.GIR301"/>
                    <audit:allowed value="GIR302" viewValue="qdmttBeAudit.GIR302"/>
                    <audit:allowed value="GIR303" viewValue="qdmttBeAudit.GIR303"/>
                    <audit:allowed value="GIR304" viewValue="qdmttBeAudit.GIR304"/>
                    <audit:allowed value="GIR306" viewValue="qdmttBeAudit.GIR306"/>
                    <audit:allowed value="GIR310" viewValue="qdmttBeAudit.GIR310"/>
                    <audit:allowed value="GIR311" viewValue="qdmttBeAudit.GIR311"/>
                    <audit:allowed value="GIR316" viewValue="qdmttBeAudit.GIR316"/>
                </audit:enum>
            </xsl:when>
            <xsl:when test="$kind = 'globeStatus'">
                <audit:enum>
                    <audit:allowed value="GIR301" viewValue="qdmttBeAudit.GIR301"/>
                    <audit:allowed value="GIR302" viewValue="qdmttBeAudit.GIR302"/>
                    <audit:allowed value="GIR303" viewValue="qdmttBeAudit.GIR303"/>
                    <audit:allowed value="GIR304" viewValue="qdmttBeAudit.GIR304"/>
                    <audit:allowed value="GIR305" viewValue="qdmttBeAudit.GIR305"/>
                    <audit:allowed value="GIR306" viewValue="qdmttBeAudit.GIR306"/>
                    <audit:allowed value="GIR307" viewValue="qdmttBeAudit.GIR307"/>
                    <audit:allowed value="GIR308" viewValue="qdmttBeAudit.GIR308"/>
                    <audit:allowed value="GIR309" viewValue="qdmttBeAudit.GIR309"/>
                    <audit:allowed value="GIR310" viewValue="qdmttBeAudit.GIR310"/>
                    <audit:allowed value="GIR311" viewValue="qdmttBeAudit.GIR311"/>
                    <audit:allowed value="GIR312" viewValue="qdmttBeAudit.GIR312"/>
                    <audit:allowed value="GIR313" viewValue="qdmttBeAudit.GIR313"/>
                    <audit:allowed value="GIR314" viewValue="qdmttBeAudit.GIR314"/>
                    <audit:allowed value="GIR315" viewValue="qdmttBeAudit.GIR315"/>
                </audit:enum>
            </xsl:when>
            <xsl:when test="$kind = 'excludedUpeType'">
                <audit:enum>
                    <audit:allowed value="GIR601" viewValue="qdmttBeAudit.GIR601"/>
                    <audit:allowed value="GIR602" viewValue="qdmttBeAudit.GIR602"/>
                    <audit:allowed value="GIR603" viewValue="qdmttBeAudit.GIR603"/>
                    <audit:allowed value="GIR604" viewValue="qdmttBeAudit.GIR604"/>
                    <audit:allowed value="GIR605" viewValue="qdmttBeAudit.GIR605"/>
                    <audit:allowed value="GIR606" viewValue="qdmttBeAudit.GIR606"/>
                </audit:enum>
            </xsl:when>
            <xsl:when test="$kind = 'excludedEntityType'">
                <audit:enum>
                    <audit:allowed value="GIR1001" viewValue="qdmttBeAudit.GIR1001"/>
                    <audit:allowed value="GIR1002" viewValue="qdmttBeAudit.GIR1002"/>
                    <audit:allowed value="GIR1003" viewValue="qdmttBeAudit.GIR1003"/>
                    <audit:allowed value="GIR1004" viewValue="qdmttBeAudit.GIR1004"/>
                    <audit:allowed value="GIR1005" viewValue="qdmttBeAudit.GIR1005"/>
                    <audit:allowed value="GIR1006" viewValue="qdmttBeAudit.GIR1006"/>
                    <audit:allowed value="GIR1007" viewValue="qdmttBeAudit.GIR1007"/>
                    <audit:allowed value="GIR1008" viewValue="qdmttBeAudit.GIR1008"/>
                </audit:enum>
            </xsl:when>
            <xsl:when test="$kind = 'ownershipType'">
                <audit:enum>
                    <audit:allowed value="GIR801" viewValue="qdmttBeAudit.GIR801"/>
                    <audit:allowed value="GIR802" viewValue="qdmttBeAudit.GIR802"/>
                    <audit:allowed value="GIR803" viewValue="qdmttBeAudit.GIR803"/>
                    <audit:allowed value="GIR804" viewValue="qdmttBeAudit.GIR804"/>
                    <audit:allowed value="GIR805" viewValue="qdmttBeAudit.GIR805"/>
                    <audit:allowed value="GIR806" viewValue="qdmttBeAudit.GIR806"/>
                </audit:enum>
            </xsl:when>
            <xsl:when test="$kind = 'subgroupType'">
                <audit:enum>
                    <audit:allowed value="GIR1601" viewValue="qdmttBeAudit.GIR1601"/>
                    <audit:allowed value="GIR1602" viewValue="qdmttBeAudit.GIR1602"/>
                    <audit:allowed value="GIR1603" viewValue="qdmttBeAudit.GIR1603"/>
                    <audit:allowed value="GIR1604" viewValue="qdmttBeAudit.GIR1604"/>
                    <audit:allowed value="GIR1605" viewValue="qdmttBeAudit.GIR1605"/>
                    <audit:allowed value="GIR1607" viewValue="qdmttBeAudit.GIR1607"/>
                    <audit:allowed value="GIR1608" viewValue="qdmttBeAudit.GIR1608"/>
                </audit:enum>
            </xsl:when>
            <xsl:when test="$kind = 'safeHarbour'">
                <audit:enum>
                    <audit:allowed value="GIR1203" viewValue="qdmttBeAudit.GIR1203"/>
                    <audit:allowed value="GIR1204" viewValue="qdmttBeAudit.GIR1204"/>
                    <audit:allowed value="GIR1205" viewValue="qdmttBeAudit.GIR1205"/>
                    <audit:allowed value="GIR1207" viewValue="qdmttBeAudit.GIR1207"/>
                    <audit:allowed value="GIR1208" viewValue="qdmttBeAudit.GIR1208"/>
                    <audit:allowed value="GIR1209" viewValue="qdmttBeAudit.GIR1209"/>
                </audit:enum>
            </xsl:when>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="cell">
        <xsl:param name="parent"/>
        <xsl:param name="path"/>
        <xsl:param name="name"/>
        <xsl:param name="kind"/>
        <xsl:param name="isOptional" select="false()"/>
        <xsl:param name="unit" select="''"/>
        <xsl:param name="index" select="1"/>
        <xsl:variable name="node" select="$parent/*[local-name()=$name][position()=$index]"/>
        <audit:cell xpath="{$path}/{$name}[{$index}]">
            <audit:type><xsl:call-template name="type"><xsl:with-param name="kind" select="$kind"/><xsl:with-param name="unit" select="$unit"/></xsl:call-template></audit:type>
            <audit:groupType occurrence="1" optional="{$isOptional}"/>
            <xsl:if test="$node"><audit:value><xsl:value-of select="$node"/></audit:value></xsl:if>
        </audit:cell>
    </xsl:template>

    <xsl:template name="box">
        <xsl:param name="label"/>
        <xsl:param name="parent"/>
        <xsl:param name="path"/>
        <xsl:param name="name"/>
        <xsl:param name="kind"/>
        <xsl:param name="isOptional" select="false()"/>
        <xsl:param name="unit" select="''"/>
        <xsl:param name="index" select="1"/>
        <audit:row label="{$label}">
            <xsl:call-template name="cell">
                <xsl:with-param name="parent" select="$parent"/>
                <xsl:with-param name="path" select="$path"/>
                <xsl:with-param name="name" select="$name"/>
                <xsl:with-param name="kind" select="$kind"/>
                <xsl:with-param name="isOptional" select="$isOptional"/>
                <xsl:with-param name="unit" select="$unit"/>
                <xsl:with-param name="index" select="$index"/>
            </xsl:call-template>
        </audit:row>
    </xsl:template>

    <!-- A box whose element repeats (GlobeStatus, TypeSubgroup, CeOwnerTin) is one row per occurrence. -->
    <xsl:template name="boxes">
        <xsl:param name="label"/>
        <xsl:param name="parent"/>
        <xsl:param name="path"/>
        <xsl:param name="name"/>
        <xsl:param name="kind"/>
        <xsl:param name="isOptional" select="false()"/>
        <xsl:variable name="nodes" select="$parent/*[local-name()=$name]"/>
        <xsl:choose>
            <xsl:when test="$nodes">
                <xsl:for-each select="$nodes">
                    <xsl:call-template name="box">
                        <xsl:with-param name="label" select="$label"/>
                        <xsl:with-param name="parent" select="$parent"/>
                        <xsl:with-param name="path" select="$path"/>
                        <xsl:with-param name="name" select="$name"/>
                        <xsl:with-param name="kind" select="$kind"/>
                        <xsl:with-param name="isOptional" select="$isOptional"/>
                        <xsl:with-param name="index" select="position()"/>
                    </xsl:call-template>
                </xsl:for-each>
            </xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="box">
                    <xsl:with-param name="label" select="$label"/>
                    <xsl:with-param name="parent" select="$parent"/>
                    <xsl:with-param name="path" select="$path"/>
                    <xsl:with-param name="name" select="$name"/>
                    <xsl:with-param name="kind" select="$kind"/>
                    <xsl:with-param name="isOptional" select="$isOptional"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!--
        An option's Status has no box of its own: the form prints the option as a heading without a
        value field (form pages 3 and 4) and numbers only its years, while the schema requires Status
        once the option is declared. Status is shown on the heading line, the years below it.
    -->
    <xsl:template name="election">
        <xsl:param name="container"/>
        <xsl:param name="containerPath"/>
        <xsl:param name="name"/>
        <xsl:param name="index" select="1"/>
        <xsl:param name="statusLabel"/>
        <xsl:param name="yearLabel"/>
        <xsl:param name="revocationLabel"/>
        <xsl:param name="isYearRequired" select="false()"/>
        <xsl:variable name="election" select="$container/*[local-name()=$name][position()=$index]"/>
        <xsl:variable name="electionPath" select="concat($containerPath, '/', $name, '[', $index, ']')"/>
        <xsl:call-template name="box"><xsl:with-param name="label" select="$statusLabel"/><xsl:with-param name="parent" select="$election"/><xsl:with-param name="path" select="$electionPath"/><xsl:with-param name="name" select="'Status'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="not($election)"/></xsl:call-template>
        <xsl:call-template name="box"><xsl:with-param name="label" select="$yearLabel"/><xsl:with-param name="parent" select="$election"/><xsl:with-param name="path" select="$electionPath"/><xsl:with-param name="name" select="'ElectionYear'"/><xsl:with-param name="kind" select="'date'"/><xsl:with-param name="isOptional" select="not($election and $isYearRequired)"/></xsl:call-template>
        <xsl:call-template name="box"><xsl:with-param name="label" select="$revocationLabel"/><xsl:with-param name="parent" select="$election"/><xsl:with-param name="path" select="$electionPath"/><xsl:with-param name="name" select="'RevocationYear'"/><xsl:with-param name="kind" select="'date'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                          ROOT                                 -->
    <!-- ============================================================ -->
    <xsl:template match="/">
        <audit:document>
            <audit:meta>
                <audit:title>qdmttBeAudit.DocumentTitle</audit:title>
                <audit:source-doc>be-qdmtt-declaration-ex-2025</audit:source-doc>
                <audit:source-schema>qdmtt_declaration v1.0.3</audit:source-schema>
            </audit:meta>
            <xsl:call-template name="section-1"/>
            <xsl:call-template name="section-2"/>
            <audit:section id="3" title="qdmttBeAudit.Section3">
                <xsl:call-template name="subgroup-instances"><xsl:with-param name="section" select="'3'"/></xsl:call-template>
            </audit:section>
            <!-- Rendered for every subgroup: under GIR1203, GIR1204 or GIR1205 the note (page 23) leaves
                 section 4 blank, and its boxes then show empty. -->
            <audit:section id="4" title="qdmttBeAudit.Section4">
                <xsl:call-template name="subgroup-instances"><xsl:with-param name="section" select="'4'"/></xsl:call-template>
            </audit:section>
            <audit:section id="5" title="qdmttBeAudit.Section5">
                <xsl:call-template name="subgroup-instances"><xsl:with-param name="section" select="'5'"/></xsl:call-template>
            </audit:section>
            <xsl:call-template name="section-6"/>
            <xsl:call-template name="section-7"/>
            <xsl:call-template name="section-8"/>
        </audit:document>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                    §1  Identification                         -->
    <!-- ============================================================ -->
    <xsl:template name="section-1">
        <xsl:variable name="entityBe" select="$identification/*[local-name()='EntityBe']"/>
        <xsl:variable name="entityBePath" select="concat($identificationPath, '/EntityBe[1]')"/>
        <xsl:variable name="address" select="$entityBe/*[local-name()='EntityBeAddress']"/>
        <xsl:variable name="addressPath" select="concat($entityBePath, '/EntityBeAddress[1]')"/>
        <xsl:variable name="bank" select="$entityBe/*[local-name()='EntityBeBankInformation']"/>
        <xsl:variable name="bankPath" select="concat($entityBePath, '/EntityBeBankInformation[1]')"/>
        <xsl:variable name="mneGroup" select="$identification/*[local-name()='MneGroup']"/>
        <xsl:variable name="mneGroupPath" select="concat($identificationPath, '/MneGroup[1]')"/>
        <xsl:variable name="notEuro" select="$cfs/*[local-name()='CfsCurrencyNotEuro']"/>
        <xsl:variable name="notEuroPath" select="concat($identificationPath, '/CFS[1]/CfsCurrencyNotEuro[1]')"/>
        <!-- 1.3.2.1 is CfsCurrency of whichever branch of the CFS choice the document holds, the euro
             branch when it holds none (concordance table: CfsCurrencyEuro or CfsCurrencyNotEuro). -->
        <xsl:variable name="currencyBranch" select="$cfs/*[local-name()='CfsCurrencyNotEuro' or local-name()='CfsCurrencyEuro'][1]"/>
        <xsl:variable name="currencyBranchPath">
            <xsl:choose>
                <xsl:when test="$currencyBranch"><xsl:call-template name="abs-path"><xsl:with-param name="node" select="$currencyBranch"/></xsl:call-template></xsl:when>
                <xsl:otherwise><xsl:value-of select="concat($identificationPath, '/CFS[1]/CfsCurrencyEuro[1]')"/></xsl:otherwise>
            </xsl:choose>
        </xsl:variable>

        <audit:section id="1" title="qdmttBeAudit.Section1">
            <!-- The form prints the 1.1 block once per taxpayer (form page 1, note pages 10 to 12): one row per TaxLiableBeEntities. -->
            <audit:section id="1.1" title="qdmttBeAudit.Section1_1">
                <audit:table shape="list">
                    <audit:cols>
                        <audit:col label="qdmttBeAudit.Box1_1_1" rowKey="true"/>
                        <audit:col label="qdmttBeAudit.Box1_1_2"/>
                        <audit:col label="qdmttBeAudit.Box1_1_3"/>
                        <audit:col label="qdmttBeAudit.Box1_1_4" optional="true"/>
                    </audit:cols>
                    <xsl:for-each select="$identification/*[local-name()='TaxLiableBeEntities']">
                        <xsl:variable name="path"><xsl:call-template name="abs-path"/></xsl:variable>
                        <audit:row source-xpath="{$path}">
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'TaxLiableBeEntitiesTin'"/><xsl:with-param name="kind" select="'beTin'"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'TaxLiableBeEntitiesName'"/><xsl:with-param name="kind" select="'name'"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'TaxLiableBeEntitiesPermanentEstablishment'"/><xsl:with-param name="kind" select="'boolean'"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'TaxLiableBeEntitiesDisWithoutLiqTin'"/><xsl:with-param name="kind" select="'beTin'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                        </audit:row>
                    </xsl:for-each>
                </audit:table>
            </audit:section>

            <audit:section id="1.2" title="qdmttBeAudit.Section1_2">
                <audit:table shape="kv">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_1'"/><xsl:with-param name="parent" select="$entityBe"/><xsl:with-param name="path" select="$entityBePath"/><xsl:with-param name="name" select="'EntityBeName'"/><xsl:with-param name="kind" select="'name'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_2'"/><xsl:with-param name="parent" select="$entityBe"/><xsl:with-param name="path" select="$entityBePath"/><xsl:with-param name="name" select="'EntityBeTin'"/><xsl:with-param name="kind" select="'beTin'"/></xsl:call-template>
                </audit:table>
                <audit:table shape="kv" title="qdmttBeAudit.TableAddress">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_3'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'Street'"/><xsl:with-param name="kind" select="'text'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_4'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'BuildingIdentifier'"/><xsl:with-param name="kind" select="'text'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_5'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'SuiteIdentifier'"/><xsl:with-param name="kind" select="'text'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_6'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'FloorIdentifier'"/><xsl:with-param name="kind" select="'text'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_7'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'DistrictName'"/><xsl:with-param name="kind" select="'text'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_8'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'POB'"/><xsl:with-param name="kind" select="'text'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_9'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'PostCode'"/><xsl:with-param name="kind" select="'text'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_10'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'City'"/><xsl:with-param name="kind" select="'text'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_11'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'CountrySubentity'"/><xsl:with-param name="kind" select="'text'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_12'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'CountryCode'"/><xsl:with-param name="kind" select="'country'"/></xsl:call-template>
                </audit:table>
                <audit:table shape="kv" title="qdmttBeAudit.TableBankInformation">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_13'"/><xsl:with-param name="parent" select="$bank"/><xsl:with-param name="path" select="$bankPath"/><xsl:with-param name="name" select="'BankInformationIban'"/><xsl:with-param name="kind" select="'iban'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_2_14'"/><xsl:with-param name="parent" select="$bank"/><xsl:with-param name="path" select="$bankPath"/><xsl:with-param name="name" select="'BankInformationBic'"/><xsl:with-param name="kind" select="'bic'"/></xsl:call-template>
                </audit:table>
            </audit:section>

            <audit:section id="1.3" title="qdmttBeAudit.Section1_3">
                <audit:table shape="kv" title="qdmttBeAudit.Table1_3_1">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_3_1_1'"/><xsl:with-param name="parent" select="$mneGroup"/><xsl:with-param name="path" select="$mneGroupPath"/><xsl:with-param name="name" select="'MneGroupName'"/><xsl:with-param name="kind" select="'name'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_3_1_2'"/><xsl:with-param name="parent" select="$mneGroup"/><xsl:with-param name="path" select="$mneGroupPath"/><xsl:with-param name="name" select="'MnePillar2IdentificationNumber'"/><xsl:with-param name="kind" select="'beTin'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_3_1_3'"/><xsl:with-param name="parent" select="$mneGroup"/><xsl:with-param name="path" select="$mneGroupPath"/><xsl:with-param name="name" select="'MneStartFiscalYear'"/><xsl:with-param name="kind" select="'date'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_3_1_4'"/><xsl:with-param name="parent" select="$mneGroup"/><xsl:with-param name="path" select="$mneGroupPath"/><xsl:with-param name="name" select="'MneEndFiscalYear'"/><xsl:with-param name="kind" select="'date'"/></xsl:call-template>
                </audit:table>
                <audit:table shape="kv" title="qdmttBeAudit.Table1_3_2">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_3_2_1'"/><xsl:with-param name="parent" select="$currencyBranch"/><xsl:with-param name="path" select="$currencyBranchPath"/><xsl:with-param name="name" select="'CfsCurrency'"/><xsl:with-param name="kind" select="'currency'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box1_3_2_2'"/><xsl:with-param name="parent" select="$notEuro"/><xsl:with-param name="path" select="$notEuroPath"/><xsl:with-param name="name" select="'CfsExchangeRate'"/><xsl:with-param name="kind" select="'exchangeRate'"/><xsl:with-param name="isOptional" select="not($notEuro)"/></xsl:call-template>
                </audit:table>
            </audit:section>
        </audit:section>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                    §2  Structure sociale                      -->
    <!-- ============================================================ -->
    <xsl:template name="section-2">
        <audit:section id="2" title="qdmttBeAudit.Section2">
            <audit:section id="2.1" title="qdmttBeAudit.Section2_1">
                <!-- One table per Upe, titled with its name: the schema allows several, the form prints one block (form page 2). -->
                <audit:section id="2.1.1" title="qdmttBeAudit.Section2_1_1">
                    <xsl:for-each select="$groupStructure/*[local-name()='Upe']">
                        <xsl:variable name="path"><xsl:call-template name="abs-path"/></xsl:variable>
                        <audit:table shape="kv" title="{normalize-space(*[local-name()='Name'])}">
                            <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_1_1'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'Jurisdiction'"/><xsl:with-param name="kind" select="'country'"/></xsl:call-template>
                            <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_1_2'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'Name'"/><xsl:with-param name="kind" select="'name'"/></xsl:call-template>
                            <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_1_3'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'Tin'"/><xsl:with-param name="kind" select="'tin'"/></xsl:call-template>
                            <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_1_4'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'TinBe'"/><xsl:with-param name="kind" select="'beTin'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                            <xsl:call-template name="boxes"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_1_5'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'GlobeStatus'"/><xsl:with-param name="kind" select="'globeStatusUpe'"/></xsl:call-template>
                            <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_1_6'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'ExcludedEntity'"/><xsl:with-param name="kind" select="'excludedUpeType'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                            <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_1_7'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'Art4Paragraph6Jurisdiction'"/><xsl:with-param name="kind" select="'country'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                        </audit:table>
                    </xsl:for-each>
                </audit:section>

                <!-- One instance per EntitiesBe: its identification boxes, then its ownership lines, the
                     form's two blocks under 2.1.2 (form page 2). -->
                <audit:section id="2.1.2" title="qdmttBeAudit.Section2_1_2">
                    <xsl:for-each select="$groupStructure/*[local-name()='EntitiesBe']">
                        <xsl:variable name="path"><xsl:call-template name="abs-path"/></xsl:variable>
                        <xsl:variable name="tin" select="normalize-space(*[local-name()='Tin'])"/>
                        <xsl:variable name="name" select="normalize-space(*[local-name()='Name'])"/>
                        <audit:instance kind="qdmttBeAudit.KindEntity" source-xpath="{$path}">
                            <xsl:attribute name="key">
                                <xsl:choose>
                                    <xsl:when test="$tin != ''"><xsl:value-of select="$tin"/></xsl:when>
                                    <xsl:otherwise><xsl:value-of select="position()"/></xsl:otherwise>
                                </xsl:choose>
                            </xsl:attribute>
                            <xsl:attribute name="label">
                                <xsl:choose>
                                    <xsl:when test="$name != ''"><xsl:value-of select="$name"/></xsl:when>
                                    <xsl:when test="$tin != ''"><xsl:value-of select="$tin"/></xsl:when>
                                    <xsl:otherwise><xsl:value-of select="position()"/></xsl:otherwise>
                                </xsl:choose>
                            </xsl:attribute>
                            <audit:table shape="kv" title="qdmttBeAudit.TableEntityIdentification">
                                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_2_1'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'Jurisdiction'"/><xsl:with-param name="kind" select="'country'"/></xsl:call-template>
                                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_2_2'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'Name'"/><xsl:with-param name="kind" select="'name'"/></xsl:call-template>
                                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_2_3'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'Tin'"/><xsl:with-param name="kind" select="'beTin'"/></xsl:call-template>
                                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_2_4'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'TinMainEntityJurisdiction'"/><xsl:with-param name="kind" select="'tin'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                                <xsl:call-template name="boxes"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_2_5'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'GlobeStatus'"/><xsl:with-param name="kind" select="'globeStatus'"/></xsl:call-template>
                                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box2_1_2_6'"/><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'SubGroup'"/><xsl:with-param name="kind" select="'tin'"/></xsl:call-template>
                            </audit:table>
                            <audit:table shape="list" title="qdmttBeAudit.TableOwnership">
                                <audit:cols>
                                    <audit:col label="qdmttBeAudit.Box2_1_2_7"/>
                                    <audit:col label="qdmttBeAudit.Box2_1_2_8"/>
                                    <audit:col label="qdmttBeAudit.Box2_1_2_9"/>
                                </audit:cols>
                                <xsl:for-each select="*[local-name()='Ownership']">
                                    <xsl:variable name="ownershipPath"><xsl:call-template name="abs-path"/></xsl:variable>
                                    <audit:row source-xpath="{$ownershipPath}">
                                        <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$ownershipPath"/><xsl:with-param name="name" select="'Type'"/><xsl:with-param name="kind" select="'ownershipType'"/></xsl:call-template>
                                        <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$ownershipPath"/><xsl:with-param name="name" select="'Tin'"/><xsl:with-param name="kind" select="'tin'"/></xsl:call-template>
                                        <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$ownershipPath"/><xsl:with-param name="name" select="'OwnershipInterest'"/><xsl:with-param name="kind" select="'percentage'"/></xsl:call-template>
                                    </audit:row>
                                </xsl:for-each>
                            </audit:table>
                        </audit:instance>
                    </xsl:for-each>
                </audit:section>

                <audit:section id="2.1.3" title="qdmttBeAudit.Section2_1_3">
                    <audit:table shape="list" title="qdmttBeAudit.TableExcludedEntityIdentification">
                        <audit:cols>
                            <audit:col label="qdmttBeAudit.Box2_1_3_1"/>
                            <audit:col label="qdmttBeAudit.Box2_1_3_2" rowKey="true"/>
                            <audit:col label="qdmttBeAudit.Box2_1_3_3"/>
                            <audit:col label="qdmttBeAudit.Box2_1_3_4" optional="true"/>
                            <audit:col label="qdmttBeAudit.Box2_1_3_5"/>
                        </audit:cols>
                        <xsl:for-each select="$groupStructure/*[local-name()='ExcludedEntitiesBe']">
                            <xsl:variable name="path"><xsl:call-template name="abs-path"/></xsl:variable>
                            <audit:row source-xpath="{$path}">
                                <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'Jurisdiction'"/><xsl:with-param name="kind" select="'country'"/></xsl:call-template>
                                <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'Name'"/><xsl:with-param name="kind" select="'name'"/></xsl:call-template>
                                <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'Tin'"/><xsl:with-param name="kind" select="'beTin'"/></xsl:call-template>
                                <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'TinMainEntityJurisdiction'"/><xsl:with-param name="kind" select="'tin'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                                <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'ExcludedEntityType'"/><xsl:with-param name="kind" select="'excludedEntityType'"/></xsl:call-template>
                            </audit:row>
                        </xsl:for-each>
                    </audit:table>
                </audit:section>
            </audit:section>
        </audit:section>
    </xsl:template>

    <!-- ============================================================ -->
    <!--         §3 to §5  One instance per SubGroup                   -->
    <!-- ============================================================ -->
    <!-- Sections 3, 4 and 5 are each completed once per subgroup (note pages 21 to 25), from the one
         SubGroup element that holds all three: each section repeats one instance per SubGroup. -->
    <xsl:template name="subgroup-instances">
        <xsl:param name="section"/>
        <xsl:for-each select="$subgroups">
            <xsl:variable name="path"><xsl:call-template name="abs-path"/></xsl:variable>
            <xsl:variable name="id" select="normalize-space(*[local-name()='SubGroupIdentification']/*[local-name()='IdSubgroup'])"/>
            <xsl:variable name="label">
                <xsl:choose>
                    <xsl:when test="$id != ''"><xsl:value-of select="$id"/></xsl:when>
                    <xsl:otherwise><xsl:value-of select="position()"/></xsl:otherwise>
                </xsl:choose>
            </xsl:variable>
            <audit:instance kind="qdmttBeAudit.KindSubgroup" key="{$label}" label="{$label}" source-xpath="{$path}">
                <xsl:choose>
                    <xsl:when test="$section = '3'"><xsl:call-template name="section-3-subgroup"><xsl:with-param name="subgroup" select="."/><xsl:with-param name="path" select="$path"/></xsl:call-template></xsl:when>
                    <xsl:when test="$section = '4'"><xsl:call-template name="section-4-subgroup"><xsl:with-param name="subgroup" select="."/><xsl:with-param name="path" select="$path"/></xsl:call-template></xsl:when>
                    <xsl:otherwise><xsl:call-template name="section-5-subgroup"><xsl:with-param name="subgroup" select="."/><xsl:with-param name="path" select="$path"/></xsl:call-template></xsl:otherwise>
                </xsl:choose>
            </audit:instance>
        </xsl:for-each>
    </xsl:template>

    <!-- 3.1, 4.1 and 5.1 print the same three boxes; the concordance table sends 4.1.x and 5.1.x to 3.1.x. -->
    <xsl:template name="characteristics">
        <xsl:param name="subgroup"/>
        <xsl:param name="path"/>
        <xsl:param name="jurisdictionLabel"/>
        <xsl:param name="typeLabel"/>
        <xsl:param name="idLabel"/>
        <xsl:variable name="identification" select="$subgroup/*[local-name()='SubGroupIdentification']"/>
        <xsl:variable name="identificationPath" select="concat($path, '/SubGroupIdentification[1]')"/>
        <audit:table shape="kv">
            <xsl:call-template name="box"><xsl:with-param name="label" select="$jurisdictionLabel"/><xsl:with-param name="parent" select="$identification"/><xsl:with-param name="path" select="$identificationPath"/><xsl:with-param name="name" select="'JurisdictionSubGroup'"/><xsl:with-param name="kind" select="'country'"/></xsl:call-template>
            <xsl:call-template name="boxes"><xsl:with-param name="label" select="$typeLabel"/><xsl:with-param name="parent" select="$identification"/><xsl:with-param name="path" select="$identificationPath"/><xsl:with-param name="name" select="'TypeSubgroup'"/><xsl:with-param name="kind" select="'subgroupType'"/></xsl:call-template>
            <xsl:call-template name="box"><xsl:with-param name="label" select="$idLabel"/><xsl:with-param name="parent" select="$identification"/><xsl:with-param name="path" select="$identificationPath"/><xsl:with-param name="name" select="'IdSubgroup'"/><xsl:with-param name="kind" select="'tin'"/></xsl:call-template>
        </audit:table>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                    §3  Régimes de protection                  -->
    <!-- ============================================================ -->
    <xsl:template name="section-3-subgroup">
        <xsl:param name="subgroup"/>
        <xsl:param name="path"/>
        <xsl:variable name="exceptions" select="$subgroup/*[local-name()='SafeHarbours']/*[local-name()='JurisdictionExceptions']"/>
        <xsl:variable name="exceptionsPath" select="concat($path, '/SafeHarbours[1]/JurisdictionExceptions[1]')"/>
        <audit:section id="3.1" title="qdmttBeAudit.Section3_1">
            <xsl:call-template name="characteristics">
                <xsl:with-param name="subgroup" select="$subgroup"/>
                <xsl:with-param name="path" select="$path"/>
                <xsl:with-param name="jurisdictionLabel" select="'qdmttBeAudit.Box3_1_1'"/>
                <xsl:with-param name="typeLabel" select="'qdmttBeAudit.Box3_1_2'"/>
                <xsl:with-param name="idLabel" select="'qdmttBeAudit.Box3_1_3'"/>
            </xsl:call-template>
        </audit:section>
        <audit:section id="3.2" title="qdmttBeAudit.Section3_2">
            <audit:table shape="kv" title="qdmttBeAudit.Table3_2_1">
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box3_2_1_1'"/><xsl:with-param name="parent" select="$exceptions"/><xsl:with-param name="path" select="$exceptionsPath"/><xsl:with-param name="name" select="'JurisdictionSafeHarbourElection'"/><xsl:with-param name="kind" select="'safeHarbour'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
            </audit:table>
            <audit:table shape="kv" title="qdmttBeAudit.Table3_2_2">
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box3_2_2_1'"/><xsl:with-param name="parent" select="$exceptions"/><xsl:with-param name="path" select="$exceptionsPath"/><xsl:with-param name="name" select="'DeMinimisElection'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
            </audit:table>
        </audit:section>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                         §4  Options                           -->
    <!-- ============================================================ -->
    <xsl:template name="section-4-subgroup">
        <xsl:param name="subgroup"/>
        <xsl:param name="path"/>
        <xsl:variable name="elections" select="$subgroup/*[local-name()='Elections']"/>
        <xsl:variable name="jurisdictional" select="$elections/*[local-name()='JurisdictionalElections']"/>
        <xsl:variable name="jurisdictionalPath" select="concat($path, '/Elections[1]/JurisdictionalElections[1]')"/>
        <xsl:variable name="annual" select="$jurisdictional/*[local-name()='JurisdictionAnnualElections']"/>
        <xsl:variable name="annualPath" select="concat($jurisdictionalPath, '/JurisdictionAnnualElections[1]')"/>
        <xsl:variable name="fiveYear" select="$jurisdictional/*[local-name()='JurisdictionFiveYearElections']"/>
        <xsl:variable name="fiveYearPath" select="concat($jurisdictionalPath, '/JurisdictionFiveYearElections[1]')"/>
        <xsl:variable name="other" select="$jurisdictional/*[local-name()='JurisdictionOtherElections']"/>
        <xsl:variable name="otherPath" select="concat($jurisdictionalPath, '/JurisdictionOtherElections[1]')"/>
        <xsl:variable name="equityGains" select="$fiveYear/*[local-name()='Art13Paragraph7']"/>
        <xsl:variable name="equityGainsPath" select="concat($fiveYearPath, '/Art13Paragraph7[1]')"/>

        <audit:section id="4.1" title="qdmttBeAudit.Section4_1">
            <xsl:call-template name="characteristics">
                <xsl:with-param name="subgroup" select="$subgroup"/>
                <xsl:with-param name="path" select="$path"/>
                <xsl:with-param name="jurisdictionLabel" select="'qdmttBeAudit.Box4_1_1'"/>
                <xsl:with-param name="typeLabel" select="'qdmttBeAudit.Box4_1_2'"/>
                <xsl:with-param name="idLabel" select="'qdmttBeAudit.Box4_1_3'"/>
            </xsl:call-template>
        </audit:section>

        <audit:section id="4.2" title="qdmttBeAudit.Section4_2">
            <audit:section id="4.2.a" title="qdmttBeAudit.Section4_2_a">
                <audit:table shape="kv" title="qdmttBeAudit.Table4_2_a_1">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_2_a_1_a'"/><xsl:with-param name="parent" select="$annual"/><xsl:with-param name="path" select="$annualPath"/><xsl:with-param name="name" select="'Art13Paragraph3'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_2_a_1_b'"/><xsl:with-param name="parent" select="$annual"/><xsl:with-param name="path" select="$annualPath"/><xsl:with-param name="name" select="'Art20Paragraph1'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_2_a_1_c'"/><xsl:with-param name="parent" select="$annual"/><xsl:with-param name="path" select="$annualPath"/><xsl:with-param name="name" select="'Art23Paragraph1'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_2_a_1_d'"/><xsl:with-param name="parent" select="$annual"/><xsl:with-param name="path" select="$annualPath"/><xsl:with-param name="name" select="'Art16Paragraph2'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                </audit:table>
                <audit:table shape="kv" title="qdmttBeAudit.Table4_2_a_2">
                    <xsl:call-template name="election"><xsl:with-param name="container" select="$fiveYear"/><xsl:with-param name="containerPath" select="$fiveYearPath"/><xsl:with-param name="name" select="'Art13Paragraph7'"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_2_a_2_e'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_2_a_2_e_3'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_2_a_2_e_4'"/><xsl:with-param name="isYearRequired" select="true()"/></xsl:call-template>
                    <xsl:call-template name="election"><xsl:with-param name="container" select="$fiveYear"/><xsl:with-param name="containerPath" select="$fiveYearPath"/><xsl:with-param name="name" select="'Art13Paragraph1'"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_2_a_2_f'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_2_a_2_f_3'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_2_a_2_f_4'"/></xsl:call-template>
                    <xsl:call-template name="election"><xsl:with-param name="container" select="$fiveYear"/><xsl:with-param name="containerPath" select="$fiveYearPath"/><xsl:with-param name="name" select="'Art13Paragraph2'"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_2_a_2_g'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_2_a_2_g_3'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_2_a_2_g_4'"/></xsl:call-template>
                    <xsl:call-template name="election"><xsl:with-param name="container" select="$fiveYear"/><xsl:with-param name="containerPath" select="$fiveYearPath"/><xsl:with-param name="name" select="'Art13Paragraph4'"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_2_a_2_h'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_2_a_2_h_3'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_2_a_2_h_4'"/></xsl:call-template>
                </audit:table>
                <audit:table shape="kv" title="qdmttBeAudit.Table4_2_a_5">
                    <xsl:call-template name="election"><xsl:with-param name="container" select="$other"/><xsl:with-param name="containerPath" select="$otherPath"/><xsl:with-param name="name" select="'Art18Paragraph1'"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_2_a_5_j'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_2_a_5_j_6'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_2_a_5_j_7'"/></xsl:call-template>
                </audit:table>
            </audit:section>
            <!-- 4.2.b reads the amounts of the art. 13, § 7 option (4.2.a.2.e), the schema's Art13Paragraph7. -->
            <audit:section id="4.2.b" title="qdmttBeAudit.Section4_2_b">
                <audit:table shape="kv">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_2_b_1'"/><xsl:with-param name="parent" select="$equityGains"/><xsl:with-param name="path" select="$equityGainsPath"/><xsl:with-param name="name" select="'IncludedEquityInvestmentGainLoss'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="not($equityGains)"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_2_b_2'"/><xsl:with-param name="parent" select="$equityGains"/><xsl:with-param name="path" select="$equityGainsPath"/><xsl:with-param name="name" select="'QualOwnerIntentBalance'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="not($equityGains)"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_2_b_3'"/><xsl:with-param name="parent" select="$equityGains"/><xsl:with-param name="path" select="$equityGainsPath"/><xsl:with-param name="name" select="'Additions'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="not($equityGains)"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_2_b_4'"/><xsl:with-param name="parent" select="$equityGains"/><xsl:with-param name="path" select="$equityGainsPath"/><xsl:with-param name="name" select="'Reductions'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="not($equityGains)"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_2_b_5'"/><xsl:with-param name="parent" select="$equityGains"/><xsl:with-param name="path" select="$equityGainsPath"/><xsl:with-param name="name" select="'OutstandingBalance'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="not($equityGains)"/></xsl:call-template>
                </audit:table>
            </audit:section>
        </audit:section>

        <!-- One instance per EntityElections, labelled with the TIN of 4.3.1 (form page 4). -->
        <audit:section id="4.3" title="qdmttBeAudit.Section4_3">
            <xsl:for-each select="$elections/*[local-name()='EntityElections']">
                <xsl:variable name="entityPath"><xsl:call-template name="abs-path"/></xsl:variable>
                <xsl:variable name="tin" select="normalize-space(*[local-name()='Entity'])"/>
                <xsl:variable name="label">
                    <xsl:choose>
                        <xsl:when test="$tin != ''"><xsl:value-of select="$tin"/></xsl:when>
                        <xsl:otherwise><xsl:value-of select="position()"/></xsl:otherwise>
                    </xsl:choose>
                </xsl:variable>
                <audit:instance kind="qdmttBeAudit.KindEntity" key="{$label}" label="{$label}" source-xpath="{$entityPath}">
                    <xsl:call-template name="entity-elections">
                        <xsl:with-param name="entity" select="."/>
                        <xsl:with-param name="entityPath" select="$entityPath"/>
                    </xsl:call-template>
                </audit:instance>
            </xsl:for-each>
        </audit:section>
    </xsl:template>

    <xsl:template name="entity-elections">
        <xsl:param name="entity"/>
        <xsl:param name="entityPath"/>
        <xsl:variable name="annual" select="$entity/*[local-name()='EntityAnnualElections']"/>
        <xsl:variable name="annualPath" select="concat($entityPath, '/EntityAnnualElections[1]')"/>
        <xsl:variable name="fiveYear" select="$entity/*[local-name()='EntityFiveYearElections']"/>
        <xsl:variable name="fiveYearPath" select="concat($entityPath, '/EntityFiveYearElections[1]')"/>
        <xsl:variable name="other" select="$entity/*[local-name()='EntityOtherElections']"/>
        <xsl:variable name="otherPath" select="concat($entityPath, '/EntityOtherElections[1]')"/>
        <xsl:variable name="transparencies" select="$fiveYear/*[local-name()='Art45Paragraph2']"/>
        <xsl:variable name="distributions" select="$fiveYear/*[local-name()='Art46']"/>
        <xsl:variable name="fairValues" select="$other/*[local-name()='Art38Paragraph4']"/>

        <audit:table shape="kv">
            <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_1'"/><xsl:with-param name="parent" select="$entity"/><xsl:with-param name="path" select="$entityPath"/><xsl:with-param name="name" select="'Entity'"/><xsl:with-param name="kind" select="'tin'"/></xsl:call-template>
        </audit:table>

        <audit:table shape="kv" title="qdmttBeAudit.Table4_3_2">
            <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_2_a'"/><xsl:with-param name="parent" select="$annual"/><xsl:with-param name="path" select="$annualPath"/><xsl:with-param name="name" select="'Art62Slash2'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
            <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_2_b'"/><xsl:with-param name="parent" select="$annual"/><xsl:with-param name="path" select="$annualPath"/><xsl:with-param name="name" select="'Art13Paragraph6'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
            <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_2_c'"/><xsl:with-param name="parent" select="$annual"/><xsl:with-param name="path" select="$annualPath"/><xsl:with-param name="name" select="'Art17Paragraph1.b.Annual'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
        </audit:table>

        <audit:table shape="kv" title="qdmttBeAudit.Table4_3_3">
            <xsl:call-template name="election"><xsl:with-param name="container" select="$fiveYear"/><xsl:with-param name="containerPath" select="$fiveYearPath"/><xsl:with-param name="name" select="'Art6Indent2'"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_3_3_d'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_3_3_d_4'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_3_3_d_5'"/></xsl:call-template>
            <xsl:call-template name="election"><xsl:with-param name="container" select="$fiveYear"/><xsl:with-param name="containerPath" select="$fiveYearPath"/><xsl:with-param name="name" select="'Art3No49Indent2'"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_3_3_e'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_3_3_e_4'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_3_3_e_5'"/></xsl:call-template>
            <xsl:call-template name="election"><xsl:with-param name="container" select="$fiveYear"/><xsl:with-param name="containerPath" select="$fiveYearPath"/><xsl:with-param name="name" select="'Art13Paragraph5'"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_3_3_f'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_3_3_f_4'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_3_3_f_5'"/></xsl:call-template>
            <xsl:choose>
                <xsl:when test="$transparencies">
                    <xsl:for-each select="$transparencies">
                        <xsl:call-template name="transparency-rows"><xsl:with-param name="fiveYear" select="$fiveYear"/><xsl:with-param name="fiveYearPath" select="$fiveYearPath"/><xsl:with-param name="index" select="position()"/></xsl:call-template>
                    </xsl:for-each>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:call-template name="transparency-rows"><xsl:with-param name="fiveYear" select="$fiveYear"/><xsl:with-param name="fiveYearPath" select="$fiveYearPath"/></xsl:call-template>
                </xsl:otherwise>
            </xsl:choose>
            <xsl:choose>
                <xsl:when test="$distributions">
                    <xsl:for-each select="$distributions">
                        <xsl:call-template name="election"><xsl:with-param name="container" select="$fiveYear"/><xsl:with-param name="containerPath" select="$fiveYearPath"/><xsl:with-param name="name" select="'Art46'"/><xsl:with-param name="index" select="position()"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_3_3_h'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_3_3_h_4'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_3_3_h_5'"/><xsl:with-param name="isYearRequired" select="true()"/></xsl:call-template>
                    </xsl:for-each>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:call-template name="election"><xsl:with-param name="container" select="$fiveYear"/><xsl:with-param name="containerPath" select="$fiveYearPath"/><xsl:with-param name="name" select="'Art46'"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_3_3_h'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_3_3_h_4'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_3_3_h_5'"/><xsl:with-param name="isYearRequired" select="true()"/></xsl:call-template>
                </xsl:otherwise>
            </xsl:choose>
        </audit:table>

        <audit:table shape="kv" title="qdmttBeAudit.Table4_3_6">
            <xsl:call-template name="election"><xsl:with-param name="container" select="$other"/><xsl:with-param name="containerPath" select="$otherPath"/><xsl:with-param name="name" select="'Art18Paragraph6'"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_3_6_j'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_3_6_j_4'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_3_6_j_5'"/></xsl:call-template>
            <xsl:choose>
                <xsl:when test="$fairValues">
                    <xsl:for-each select="$fairValues">
                        <xsl:call-template name="fair-value-rows"><xsl:with-param name="entity" select="$entity"/><xsl:with-param name="entityPath" select="$entityPath"/><xsl:with-param name="other" select="$other"/><xsl:with-param name="otherPath" select="$otherPath"/><xsl:with-param name="index" select="position()"/></xsl:call-template>
                    </xsl:for-each>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:call-template name="fair-value-rows"><xsl:with-param name="entity" select="$entity"/><xsl:with-param name="entityPath" select="$entityPath"/><xsl:with-param name="other" select="$other"/><xsl:with-param name="otherPath" select="$otherPath"/></xsl:call-template>
                </xsl:otherwise>
            </xsl:choose>
        </audit:table>

        <audit:table shape="kv" title="qdmttBeAudit.Table4_3_7">
            <xsl:choose>
                <xsl:when test="$distributions">
                    <xsl:for-each select="$distributions">
                        <xsl:call-template name="distribution-rows"><xsl:with-param name="entity" select="$entity"/><xsl:with-param name="entityPath" select="$entityPath"/><xsl:with-param name="fiveYear" select="$fiveYear"/><xsl:with-param name="fiveYearPath" select="$fiveYearPath"/><xsl:with-param name="index" select="position()"/></xsl:call-template>
                    </xsl:for-each>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:call-template name="distribution-rows"><xsl:with-param name="entity" select="$entity"/><xsl:with-param name="entityPath" select="$entityPath"/><xsl:with-param name="fiveYear" select="$fiveYear"/><xsl:with-param name="fiveYearPath" select="$fiveYearPath"/></xsl:call-template>
                </xsl:otherwise>
            </xsl:choose>
        </audit:table>
    </xsl:template>

    <xsl:template name="transparency-rows">
        <xsl:param name="fiveYear"/>
        <xsl:param name="fiveYearPath"/>
        <xsl:param name="index" select="1"/>
        <xsl:variable name="election" select="$fiveYear/*[local-name()='Art45Paragraph2'][position()=$index]"/>
        <xsl:call-template name="election"><xsl:with-param name="container" select="$fiveYear"/><xsl:with-param name="containerPath" select="$fiveYearPath"/><xsl:with-param name="name" select="'Art45Paragraph2'"/><xsl:with-param name="index" select="$index"/><xsl:with-param name="statusLabel" select="'qdmttBeAudit.Box4_3_3_g'"/><xsl:with-param name="yearLabel" select="'qdmttBeAudit.Box4_3_3_g_4'"/><xsl:with-param name="revocationLabel" select="'qdmttBeAudit.Box4_3_3_g_5'"/></xsl:call-template>
        <xsl:call-template name="boxes"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_3_g_6'"/><xsl:with-param name="parent" select="$election"/><xsl:with-param name="path" select="concat($fiveYearPath, '/Art45Paragraph2[', $index, ']')"/><xsl:with-param name="name" select="'CeOwnerTin'"/><xsl:with-param name="kind" select="'tin'"/><xsl:with-param name="isOptional" select="not($election/*[local-name()='ElectionYear'])"/></xsl:call-template>
    </xsl:template>

    <!-- 4.3.6.k.1 is the entity of 4.3.1 (concordance table "Cf. 4.3.1"). 4.3.6.k.3 is a choice
         between two elements, art. 38, § 4, c), i) or c), ii): the form's one caption is split at its
         "ou" over two rows, one per element. -->
    <xsl:template name="fair-value-rows">
        <xsl:param name="entity"/>
        <xsl:param name="entityPath"/>
        <xsl:param name="other"/>
        <xsl:param name="otherPath"/>
        <xsl:param name="index" select="1"/>
        <xsl:variable name="fairValue" select="$other/*[local-name()='Art38Paragraph4'][position()=$index]"/>
        <xsl:variable name="fairValuePath" select="concat($otherPath, '/Art38Paragraph4[', $index, ']')"/>
        <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_6_k_1'"/><xsl:with-param name="parent" select="$entity"/><xsl:with-param name="path" select="$entityPath"/><xsl:with-param name="name" select="'Entity'"/><xsl:with-param name="kind" select="'tin'"/></xsl:call-template>
        <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_6_k_2'"/><xsl:with-param name="parent" select="$fairValue"/><xsl:with-param name="path" select="$fairValuePath"/><xsl:with-param name="name" select="'FYTriggerEvent'"/><xsl:with-param name="kind" select="'date'"/><xsl:with-param name="isOptional" select="not($fairValue)"/></xsl:call-template>
        <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_6_k_3_i'"/><xsl:with-param name="parent" select="$fairValue/*[local-name()='Inclusion']"/><xsl:with-param name="path" select="concat($fairValuePath, '/Inclusion[1]')"/><xsl:with-param name="name" select="'Art38Paragraph4.c.i'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
        <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_6_k_3_ii'"/><xsl:with-param name="parent" select="$fairValue/*[local-name()='Inclusion']"/><xsl:with-param name="path" select="concat($fairValuePath, '/Inclusion[1]')"/><xsl:with-param name="name" select="'Art38Paragraph4.c.ii'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
    </xsl:template>

    <!-- 4.3.7 details each art. 46 option of 4.3.3.h, the schema's Art46; 4.3.7.1 is the entity of 4.3.1 (concordance table "Cf. 4.3.1"). -->
    <xsl:template name="distribution-rows">
        <xsl:param name="entity"/>
        <xsl:param name="entityPath"/>
        <xsl:param name="fiveYear"/>
        <xsl:param name="fiveYearPath"/>
        <xsl:param name="index" select="1"/>
        <xsl:variable name="distribution" select="$fiveYear/*[local-name()='Art46'][position()=$index]"/>
        <xsl:variable name="distributionPath" select="concat($fiveYearPath, '/Art46[', $index, ']')"/>
        <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_7_1'"/><xsl:with-param name="parent" select="$entity"/><xsl:with-param name="path" select="$entityPath"/><xsl:with-param name="name" select="'Entity'"/><xsl:with-param name="kind" select="'tin'"/></xsl:call-template>
        <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_7_2'"/><xsl:with-param name="parent" select="$distribution"/><xsl:with-param name="path" select="$distributionPath"/><xsl:with-param name="name" select="'InvestmentEntityTin'"/><xsl:with-param name="kind" select="'tin'"/><xsl:with-param name="isOptional" select="not($distribution)"/></xsl:call-template>
        <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_7_3'"/><xsl:with-param name="parent" select="$distribution"/><xsl:with-param name="path" select="$distributionPath"/><xsl:with-param name="name" select="'ActualDeemedDist'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="not($distribution)"/></xsl:call-template>
        <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_7_4'"/><xsl:with-param name="parent" select="$distribution"/><xsl:with-param name="path" select="$distributionPath"/><xsl:with-param name="name" select="'LocalCreditableTaxGross'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="not($distribution)"/></xsl:call-template>
        <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box4_3_7_5'"/><xsl:with-param name="parent" select="$distribution"/><xsl:with-param name="path" select="$distributionPath"/><xsl:with-param name="name" select="'ShareOfUndistNetGlobeInc'"/><xsl:with-param name="kind" select="'percentage'"/><xsl:with-param name="isOptional" select="not($distribution)"/></xsl:call-template>
    </xsl:template>

    <!-- ============================================================ -->
    <!--        §5  Calcul de l'impôt national complémentaire          -->
    <!-- ============================================================ -->
    <xsl:template name="section-5-subgroup">
        <xsl:param name="subgroup"/>
        <xsl:param name="path"/>
        <xsl:variable name="calculation" select="$subgroup/*[local-name()='Calculation']"/>
        <xsl:variable name="calculationPath" select="concat($path, '/Calculation[1]')"/>
        <xsl:variable name="rate" select="$calculation/*[local-name()='CalculationQdmttRate']"/>
        <xsl:variable name="ratePath" select="concat($calculationPath, '/CalculationQdmttRate[1]')"/>
        <xsl:variable name="amount" select="$calculation/*[local-name()='CalculationQdmttAmount']"/>
        <xsl:variable name="amountPath" select="concat($calculationPath, '/CalculationQdmttAmount[1]')"/>
        <xsl:variable name="detail" select="$calculation/*[local-name()='AdjustedCoveredTaxQdmttDetail']"/>
        <xsl:variable name="detailPath" select="concat($calculationPath, '/AdjustedCoveredTaxQdmttDetail[1]')"/>

        <audit:section id="5.1" title="qdmttBeAudit.Section5_1">
            <xsl:call-template name="characteristics">
                <xsl:with-param name="subgroup" select="$subgroup"/>
                <xsl:with-param name="path" select="$path"/>
                <xsl:with-param name="jurisdictionLabel" select="'qdmttBeAudit.Box5_1_1'"/>
                <xsl:with-param name="typeLabel" select="'qdmttBeAudit.Box5_1_2'"/>
                <xsl:with-param name="idLabel" select="'qdmttBeAudit.Box5_1_3'"/>
            </xsl:call-template>
        </audit:section>
        <audit:section id="5.2" title="qdmttBeAudit.Section5_2">
            <audit:table shape="kv" title="qdmttBeAudit.Table5_2_1">
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_2_1_a'"/><xsl:with-param name="parent" select="$rate"/><xsl:with-param name="path" select="$ratePath"/><xsl:with-param name="name" select="'FANIL'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_2_1_b'"/><xsl:with-param name="parent" select="$rate"/><xsl:with-param name="path" select="$ratePath"/><xsl:with-param name="name" select="'NetGlobeIncome'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_2_1_c'"/><xsl:with-param name="parent" select="$rate"/><xsl:with-param name="path" select="$ratePath"/><xsl:with-param name="name" select="'IncomeTaxExpense'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_2_1_d'"/><xsl:with-param name="parent" select="$rate"/><xsl:with-param name="path" select="$ratePath"/><xsl:with-param name="name" select="'AdjustedCoveredTax'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_2_1_e'"/><xsl:with-param name="parent" select="$rate"/><xsl:with-param name="path" select="$ratePath"/><xsl:with-param name="name" select="'Art19Paragraph1.3.4.5MinusBEWHT'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_2_1_f'"/><xsl:with-param name="parent" select="$rate"/><xsl:with-param name="path" select="$ratePath"/><xsl:with-param name="name" select="'AdjustedCoveredTaxQdmtt'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_2_1_g'"/><xsl:with-param name="parent" select="$rate"/><xsl:with-param name="path" select="$ratePath"/><xsl:with-param name="name" select="'EtrQdmtt'"/><xsl:with-param name="kind" select="'percentage2'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
            </audit:table>
        </audit:section>
        <audit:section id="5.3" title="qdmttBeAudit.Section5_3">
            <audit:table shape="kv" title="qdmttBeAudit.Table5_3_1">
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_3_1_a'"/><xsl:with-param name="parent" select="$amount"/><xsl:with-param name="path" select="$amountPath"/><xsl:with-param name="name" select="'TopUpTaxPercentageQdmtt'"/><xsl:with-param name="kind" select="'percentage2'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_3_1_b'"/><xsl:with-param name="parent" select="$amount"/><xsl:with-param name="path" select="$amountPath"/><xsl:with-param name="name" select="'SubstanceExclusion'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_3_1_c'"/><xsl:with-param name="parent" select="$amount"/><xsl:with-param name="path" select="$amountPath"/><xsl:with-param name="name" select="'ExcessProfits'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_3_1_d'"/><xsl:with-param name="parent" select="$amount"/><xsl:with-param name="path" select="$amountPath"/><xsl:with-param name="name" select="'AdditionalTopUpTax'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_3_1_e'"/><xsl:with-param name="parent" select="$amount"/><xsl:with-param name="path" select="$amountPath"/><xsl:with-param name="name" select="'QdmttSubGroup'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_3_1_f'"/><xsl:with-param name="parent" select="$amount"/><xsl:with-param name="path" select="$amountPath"/><xsl:with-param name="name" select="'QdmttSubGroup_Euro'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/></xsl:call-template>
            </audit:table>
        </audit:section>
        <!-- 5.4.f is 5.2.1.e (concordance table "Cf. 5.2.1.e"). -->
        <audit:section id="5.4" title="qdmttBeAudit.Section5_4">
            <audit:table shape="kv">
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_4_a'"/><xsl:with-param name="parent" select="$detail"/><xsl:with-param name="path" select="$detailPath"/><xsl:with-param name="name" select="'Art19Paragraph1'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_4_b'"/><xsl:with-param name="parent" select="$detail"/><xsl:with-param name="path" select="$detailPath"/><xsl:with-param name="name" select="'Art19Paragraph3'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_4_c'"/><xsl:with-param name="parent" select="$detail"/><xsl:with-param name="path" select="$detailPath"/><xsl:with-param name="name" select="'Art19Paragraph4'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_4_d'"/><xsl:with-param name="parent" select="$detail"/><xsl:with-param name="path" select="$detailPath"/><xsl:with-param name="name" select="'Art19Paragraph5'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_4_e'"/><xsl:with-param name="parent" select="$detail"/><xsl:with-param name="path" select="$detailPath"/><xsl:with-param name="name" select="'BeWithholdingTax'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box5_4_f'"/><xsl:with-param name="parent" select="$rate"/><xsl:with-param name="path" select="$ratePath"/><xsl:with-param name="name" select="'Art19Paragraph1.3.4.5MinusBEWHT'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="$presentationCurrency"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
            </audit:table>
        </audit:section>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                   §6  Versements anticipés                    -->
    <!-- ============================================================ -->
    <!-- The form prints the 6.1.1 and 6.2.2 blocks once per paying entity (form page 5): one row per
         Pillar2Prepayments and per CorpTaxPrepayments. -->
    <xsl:template name="section-6">
        <audit:section id="6" title="qdmttBeAudit.Section6">
            <audit:section id="6.1" title="qdmttBeAudit.Section6_1">
                <audit:table shape="list">
                    <audit:cols>
                        <audit:col label="qdmttBeAudit.Box6_1_1" rowKey="true"/>
                        <audit:col label="qdmttBeAudit.Box6_1_1_a"/>
                        <audit:col label="qdmttBeAudit.Box6_1_1_b"/>
                        <audit:col label="qdmttBeAudit.Box6_1_1_c" optional="true"/>
                        <audit:col label="qdmttBeAudit.Box6_1_1_d" optional="true"/>
                        <audit:col label="qdmttBeAudit.Box6_1_1_e" optional="true"/>
                        <audit:col label="qdmttBeAudit.Box6_1_1_f" optional="true"/>
                    </audit:cols>
                    <xsl:for-each select="$prepayments/*[local-name()='Pillar2Prepayments']">
                        <xsl:variable name="path"><xsl:call-template name="abs-path"/></xsl:variable>
                        <xsl:variable name="bank" select="*[local-name()='PrepaymentBankInformation']"/>
                        <xsl:variable name="bankPath" select="concat($path, '/PrepaymentBankInformation[1]')"/>
                        <audit:row source-xpath="{$path}">
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'TinNumberPayingEntity'"/><xsl:with-param name="kind" select="'beTin'"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="$bank"/><xsl:with-param name="path" select="$bankPath"/><xsl:with-param name="name" select="'BankInformationIban'"/><xsl:with-param name="kind" select="'iban'"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="$bank"/><xsl:with-param name="path" select="$bankPath"/><xsl:with-param name="name" select="'BankInformationBic'"/><xsl:with-param name="kind" select="'bic'"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'PrepaymentQ1'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'PrepaymentQ2'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'PrepaymentQ3'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'PrepaymentQ4'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                        </audit:row>
                    </xsl:for-each>
                </audit:table>
            </audit:section>
            <audit:section id="6.2" title="qdmttBeAudit.Section6_2">
                <audit:table shape="kv">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box6_2_1'"/><xsl:with-param name="parent" select="$prepayments"/><xsl:with-param name="path" select="$prepaymentsPath"/><xsl:with-param name="name" select="'DecreaseApplicable'"/><xsl:with-param name="kind" select="'boolean'"/><xsl:with-param name="isOptional" select="not($prepayments)"/></xsl:call-template>
                </audit:table>
                <audit:table shape="list">
                    <audit:cols>
                        <audit:col label="qdmttBeAudit.Box6_2_2" rowKey="true"/>
                        <audit:col label="qdmttBeAudit.Box6_2_2_a" optional="true"/>
                        <audit:col label="qdmttBeAudit.Box6_2_2_b" optional="true"/>
                        <audit:col label="qdmttBeAudit.Box6_2_2_c" optional="true"/>
                        <audit:col label="qdmttBeAudit.Box6_2_2_d" optional="true"/>
                    </audit:cols>
                    <xsl:for-each select="$prepayments/*[local-name()='CorpTaxPrepayments']">
                        <xsl:variable name="path"><xsl:call-template name="abs-path"/></xsl:variable>
                        <audit:row source-xpath="{$path}">
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'SurplusTinNumberPayingEntity'"/><xsl:with-param name="kind" select="'beTin'"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'ApplicableCorpTaxPrepaymentQ1'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'ApplicableCorpTaxPrepaymentQ2'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'ApplicableCorpTaxPrepaymentQ3'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'ApplicableCorpTaxPrepaymentQ4'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                        </audit:row>
                    </xsl:for-each>
                </audit:table>
            </audit:section>
        </audit:section>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                     §7  Module de calcul                      -->
    <!-- ============================================================ -->
    <xsl:template name="section-7">
        <xsl:variable name="totals" select="$computation/*[local-name()='QdmttSubGroups']"/>
        <xsl:variable name="totalsPath" select="concat($computationPath, '/QdmttSubGroups[1]')"/>
        <xsl:variable name="increase" select="$computation/*[local-name()='InsufficientPrepaymentIncrease']"/>
        <xsl:variable name="increasePath" select="concat($computationPath, '/InsufficientPrepaymentIncrease[1]')"/>
        <xsl:variable name="final" select="$computation/*[local-name()='FinalQdmttComp']"/>
        <xsl:variable name="finalPath" select="concat($computationPath, '/FinalQdmttComp[1]')"/>
        <audit:section id="7" title="qdmttBeAudit.Section7">
            <!-- The form's "Sous-groupe" block (7.1.1.a.1, 7.1.1.a.2) repeats per subgroup, then 7.1.1 totals them (form page 6). -->
            <audit:section id="7.1" title="qdmttBeAudit.Section7_1">
                <audit:table shape="list" title="qdmttBeAudit.TableSubgroup">
                    <audit:cols>
                        <audit:col label="qdmttBeAudit.Box7_1_1_a_1" rowKey="true"/>
                        <audit:col label="qdmttBeAudit.Box7_1_1_a_2"/>
                    </audit:cols>
                    <xsl:for-each select="$totals/*[local-name()='QdmttSubgroup']">
                        <xsl:variable name="path"><xsl:call-template name="abs-path"/></xsl:variable>
                        <audit:row source-xpath="{$path}">
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'IdSubGroup'"/><xsl:with-param name="kind" select="'tin'"/></xsl:call-template>
                            <xsl:call-template name="cell"><xsl:with-param name="parent" select="."/><xsl:with-param name="path" select="$path"/><xsl:with-param name="name" select="'QdmttSubGroup_Euro'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/></xsl:call-template>
                        </audit:row>
                    </xsl:for-each>
                </audit:table>
                <audit:table shape="kv">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_1_1'"/><xsl:with-param name="parent" select="$totals"/><xsl:with-param name="path" select="$totalsPath"/><xsl:with-param name="name" select="'TotalQdmttSubGroups'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/></xsl:call-template>
                </audit:table>
            </audit:section>
            <!-- The form lays 7.2 out with two value columns and no headers (form page 6): the [TOTAL] of
                 7.2.3 to 7.2.10 (BaseAmount) and, rightmost, the amount entering the increase
                 (CalculatedAmount, and the single value of 7.2.1, 7.2.2 and 7.2.11, whose total column
                 stays blank). 7.2.1 is 7.1.1 (concordance table "Cf. 7.1.1"). Boxes 7.2.3 to 7.2.10 are optional in
                 the XSD, so none of their amounts is marked mandatory; they are always filed, so the [TOTAL] column is
                 always shown. -->
            <audit:section id="7.2" title="qdmttBeAudit.Section7_2">
                <audit:table shape="grid">
                    <audit:cols>
                        <audit:col label="qdmttBeAudit.Column7_2Total"/>
                        <audit:col label="qdmttBeAudit.Column7_2Amount"/>
                    </audit:cols>
                    <audit:row label="qdmttBeAudit.Box7_2_1">
                        <audit:fixed/>
                        <xsl:call-template name="cell"><xsl:with-param name="parent" select="$totals"/><xsl:with-param name="path" select="$totalsPath"/><xsl:with-param name="name" select="'TotalQdmttSubGroups'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/></xsl:call-template>
                    </audit:row>
                    <audit:row label="qdmttBeAudit.Box7_2_2">
                        <audit:fixed/>
                        <xsl:call-template name="cell"><xsl:with-param name="parent" select="$increase"/><xsl:with-param name="path" select="$increasePath"/><xsl:with-param name="name" select="'GrossInsufPrepayIncr'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/></xsl:call-template>
                    </audit:row>
                    <xsl:call-template name="increase-row"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_2_3'"/><xsl:with-param name="increase" select="$increase"/><xsl:with-param name="increasePath" select="$increasePath"/><xsl:with-param name="name" select="'Pillar2PrepaymentQ1'"/></xsl:call-template>
                    <xsl:call-template name="increase-row"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_2_4'"/><xsl:with-param name="increase" select="$increase"/><xsl:with-param name="increasePath" select="$increasePath"/><xsl:with-param name="name" select="'Pillar2PrepaymentQ2'"/></xsl:call-template>
                    <xsl:call-template name="increase-row"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_2_5'"/><xsl:with-param name="increase" select="$increase"/><xsl:with-param name="increasePath" select="$increasePath"/><xsl:with-param name="name" select="'Pillar2PrepaymentQ3'"/></xsl:call-template>
                    <xsl:call-template name="increase-row"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_2_6'"/><xsl:with-param name="increase" select="$increase"/><xsl:with-param name="increasePath" select="$increasePath"/><xsl:with-param name="name" select="'Pillar2PrepaymentQ4'"/></xsl:call-template>
                    <xsl:call-template name="increase-row"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_2_7'"/><xsl:with-param name="increase" select="$increase"/><xsl:with-param name="increasePath" select="$increasePath"/><xsl:with-param name="name" select="'CorpTaxPrepaymentQ1'"/></xsl:call-template>
                    <xsl:call-template name="increase-row"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_2_8'"/><xsl:with-param name="increase" select="$increase"/><xsl:with-param name="increasePath" select="$increasePath"/><xsl:with-param name="name" select="'CorpTaxPrepaymentQ2'"/></xsl:call-template>
                    <xsl:call-template name="increase-row"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_2_9'"/><xsl:with-param name="increase" select="$increase"/><xsl:with-param name="increasePath" select="$increasePath"/><xsl:with-param name="name" select="'CorpTaxPrepaymentQ3'"/></xsl:call-template>
                    <xsl:call-template name="increase-row"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_2_10'"/><xsl:with-param name="increase" select="$increase"/><xsl:with-param name="increasePath" select="$increasePath"/><xsl:with-param name="name" select="'CorpTaxPrepaymentQ4'"/></xsl:call-template>
                    <audit:row label="qdmttBeAudit.Box7_2_11">
                        <audit:fixed/>
                        <xsl:call-template name="cell"><xsl:with-param name="parent" select="$increase"/><xsl:with-param name="path" select="$increasePath"/><xsl:with-param name="name" select="'NetInsufPrepayIncr'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/></xsl:call-template>
                    </audit:row>
                </audit:table>
            </audit:section>
            <audit:section id="7.3" title="qdmttBeAudit.Section7_3">
                <audit:table shape="kv">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_3_1'"/><xsl:with-param name="parent" select="$final"/><xsl:with-param name="path" select="$finalPath"/><xsl:with-param name="name" select="'TotalQdmttSubGroupsInclNetInsufPrepayIncr'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_3_2'"/><xsl:with-param name="parent" select="$final"/><xsl:with-param name="path" select="$finalPath"/><xsl:with-param name="name" select="'TotalPillar2Prepayments'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box7_3_3'"/><xsl:with-param name="parent" select="$final"/><xsl:with-param name="path" select="$finalPath"/><xsl:with-param name="name" select="'FinalQdmttPayableReceivable'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/></xsl:call-template>
                </audit:table>
            </audit:section>
        </audit:section>
    </xsl:template>

    <xsl:template name="increase-row">
        <xsl:param name="label"/>
        <xsl:param name="increase"/>
        <xsl:param name="increasePath"/>
        <xsl:param name="name"/>
        <xsl:variable name="quarter" select="$increase/*[local-name()=$name]"/>
        <xsl:variable name="quarterPath" select="concat($increasePath, '/', $name, '[1]')"/>
        <audit:row label="{$label}">
            <xsl:call-template name="cell"><xsl:with-param name="parent" select="$quarter"/><xsl:with-param name="path" select="$quarterPath"/><xsl:with-param name="name" select="'BaseAmount'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
            <xsl:call-template name="cell"><xsl:with-param name="parent" select="$quarter"/><xsl:with-param name="path" select="$quarterPath"/><xsl:with-param name="name" select="'CalculatedAmount'"/><xsl:with-param name="kind" select="'amount'"/><xsl:with-param name="unit" select="'EUR'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
        </audit:row>
    </xsl:template>

    <!-- ============================================================ -->
    <!--                   §8  Personne de contact                     -->
    <!-- ============================================================ -->
    <xsl:template name="section-8">
        <xsl:variable name="address" select="$contact/*[local-name()='ContactAddress']"/>
        <xsl:variable name="addressPath" select="concat($contactPath, '/ContactAddress[1]')"/>
        <xsl:variable name="phone" select="$contact/*[local-name()='ContactPhoneNumber']"/>
        <xsl:variable name="phonePath" select="concat($contactPath, '/ContactPhoneNumber[1]')"/>
        <audit:section id="8" title="qdmttBeAudit.Section8">
            <audit:section id="8.1" title="qdmttBeAudit.Section8_1">
                <audit:table shape="kv">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_1'"/><xsl:with-param name="parent" select="$contact"/><xsl:with-param name="path" select="$contactPath"/><xsl:with-param name="name" select="'ContactLastName'"/><xsl:with-param name="kind" select="'name'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_2'"/><xsl:with-param name="parent" select="$contact"/><xsl:with-param name="path" select="$contactPath"/><xsl:with-param name="name" select="'ContactFirstName'"/><xsl:with-param name="kind" select="'name'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_3'"/><xsl:with-param name="parent" select="$contact"/><xsl:with-param name="path" select="$contactPath"/><xsl:with-param name="name" select="'ContactFunction'"/><xsl:with-param name="kind" select="'name'"/></xsl:call-template>
                </audit:table>
                <audit:table shape="kv" title="qdmttBeAudit.TableAddress">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_4'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'Street'"/><xsl:with-param name="kind" select="'text'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_5'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'BuildingIdentifier'"/><xsl:with-param name="kind" select="'text'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_6'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'SuiteIdentifier'"/><xsl:with-param name="kind" select="'text'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_7'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'FloorIdentifier'"/><xsl:with-param name="kind" select="'text'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_8'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'DistrictName'"/><xsl:with-param name="kind" select="'text'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_9'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'POB'"/><xsl:with-param name="kind" select="'text'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_10'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'PostCode'"/><xsl:with-param name="kind" select="'text'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_11'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'City'"/><xsl:with-param name="kind" select="'text'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_12'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'CountrySubentity'"/><xsl:with-param name="kind" select="'text'"/><xsl:with-param name="isOptional" select="true()"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_13'"/><xsl:with-param name="parent" select="$address"/><xsl:with-param name="path" select="$addressPath"/><xsl:with-param name="name" select="'CountryCode'"/><xsl:with-param name="kind" select="'country'"/></xsl:call-template>
                </audit:table>
                <!-- 8.1.14 is two elements, the dial code and the number (concordance table: ContactPhoneNumber/CountryCode and /PhoneNumber): one row each. -->
                <audit:table shape="kv">
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_14_CountryCode'"/><xsl:with-param name="parent" select="$phone"/><xsl:with-param name="path" select="$phonePath"/><xsl:with-param name="name" select="'CountryCode'"/><xsl:with-param name="kind" select="'dialCode'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_14_PhoneNumber'"/><xsl:with-param name="parent" select="$phone"/><xsl:with-param name="path" select="$phonePath"/><xsl:with-param name="name" select="'PhoneNumber'"/><xsl:with-param name="kind" select="'phone'"/></xsl:call-template>
                    <xsl:call-template name="box"><xsl:with-param name="label" select="'qdmttBeAudit.Box8_1_15'"/><xsl:with-param name="parent" select="$contact"/><xsl:with-param name="path" select="$contactPath"/><xsl:with-param name="name" select="'ContactEmailAddress'"/><xsl:with-param name="kind" select="'email'"/></xsl:call-template>
                </audit:table>
            </audit:section>
        </audit:section>
    </xsl:template>

</xsl:stylesheet>
