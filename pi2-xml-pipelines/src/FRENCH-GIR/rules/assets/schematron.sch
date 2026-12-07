<?xml version="1.0" encoding="UTF-8"?>
<schema xmlns="http://purl.oclc.org/dsdl/schematron"
        xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
        queryBinding="xslt3">
    <title>French-specific GIR Pillar 2 Schematron Validation Rules (GU 2259-SD Annexe 3, 2025 v1)</title>
    <ns prefix="g" uri="urn:oecd:ties:globe:v2"/>
    <ns prefix="stf" uri="urn:oecd:ties:globestf:v5"/>
    <ns prefix="iso" uri="urn:oecd:ties:isoglobetypes:v1"/>
    <ns prefix="xs"  uri="http://www.w3.org/2001/XMLSchema"/>
    <ns prefix="f"   uri="urn:local:functions"/>

    <!-- Indexes for the uniqueness checks: a per-node "//" scan over the whole file makes them quadratic. -->
    <xsl:key name="f:docRefIdByValue"     match="g:GLOBEBody//stf:DocRefId"               use="string(.)"/>
    <xsl:key name="f:corrDocRefIdByValue" match="g:GLOBEBody/*/g:DocSpec/stf:CorrDocRefId" use="string(.)"/>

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

    <xsl:function name="f:siren-luhn-valid" as="xs:boolean">
        <xsl:param name="siren" as="xs:string"/>
        <xsl:choose>
            <xsl:when test="not(matches($siren, '^\d{9}$'))">
                <xsl:sequence select="true()"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:variable name="weighted" as="xs:integer*"
                              select="for $i in 1 to 9
                                       return (let $d := xs:integer(substring($siren, $i, 1)),
                                                   $w := if ($i mod 2 = 0) then $d * 2 else $d
                                              return if ($w &gt; 9) then $w - 9 else $w)"/>
                <xsl:sequence select="sum($weighted) mod 10 = 0"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:function>

    <!-- Rules below follow the order of apparition in GU 2259-SD Annexe 3 (2025 v1). -->

    <pattern id="rule-CF50003" errorType="Bloquante" ruleId="CF50003" nonImplementable="true">
        <!-- Compression layer, before XML parse -->
        <p class="rule">Compression du fichier non conforme. Le fichier doit être compressé au format GZIP. Son extension doit être .gz.</p>
        <p class="description">Contrôle portant sur le fichier déposé qui doit impérativement être compressé au format GZIP. À la suite de la compression du fichier, son nom doit être complété de l'extension .gz. L'absence de la mention automatique de l'extension indique un échec dans la procédure de compression.</p>
    </pattern>

    <pattern id="rule-CF00014" errorType="Bloquante" ruleId="CF00014" nonImplementable="true">
        <!-- File size, infrastructure-level -->
        <p class="rule">La taille du fichier est supérieure à la limite autorisée.</p>
        <p class="description">Contrôle sur la taille du fichier qui ne doit pas excéder 20 méga-octets avant compression</p>
    </pattern>

    <pattern id="rule-CN00001" errorType="Bloquante" ruleId="CN00001" nonImplementable="true">
        <!-- Filename, not visible to XML parser -->
        <p class="rule">Nommage du fichier non conforme.</p>
        <p class="description">Contrôle de conformité du nommage du fichier par rapport à ce qui est attendu</p>
    </pattern>

    <pattern id="rule-CN00002" errorType="Bloquante" ruleId="CN00002" nonImplementable="true">
        <!-- Requires the original filename (out of band) -->
        <p class="rule">Nommage fichier : SIREN déclarant non cohérent.</p>
        <p class="description">Contrôle correspondance SIREN déclarant nommage fichier</p>
    </pattern>

    <pattern id="rule-CN00003" errorType="Bloquante" ruleId="CN00003" nonImplementable="true">
        <!-- Filename-level -->
        <p class="rule">Nommage fichier : présence de caractères interdits.</p>
        <p class="description">Contrôle si présence de caractères non autorisés dans le nom du fichier</p>
    </pattern>

    <pattern id="rule-CF00011" errorType="Bloquante" ruleId="CF00011" nonImplementable="true">
        <!-- File-level (empty file never reaches Schematron) -->
        <p class="rule">Fichier vide.</p>
        <p class="description">Contrôle portant sur le fichier déposé qui ne doit pas être vide.</p>
    </pattern>

    <pattern id="rule-CV00000" errorType="Bloquante" ruleId="CV00000" nonImplementable="true">
        <!-- Encoding/BOM are byte-level, so the XML parser checks them, not the parsed tree -->
        <p class="rule">Structure du fichier non valide : encodage non conforme.</p>
        <p class="description">Contrôle que le fichier commence par une en-tête XML et que le fichier est correctement encodé (UTF-8 sans BOM (Byte-Order Mark)</p>
    </pattern>

    <pattern id="rule-CV50007" errorType="Bloquante" ruleId="CV50007" nonImplementable="true">
        <!-- Handled separately by XSD validation (xmllint) -->
        <p class="rule">Structure du fichier non valide au regard du schéma XSD.</p>
        <p class="description">Contrôle la validité de la structure du fichier XML au regard du XSD précisé dans le cahier des charges Pilier 2. Ce contrôle est réalisé grâce à des analyseurs (parseurs) XML et XSD schémas.</p>
    </pattern>

    <pattern id="rule-CV00007" errorType="Bloquante" ruleId="CV00007" nonImplementable="true">
        <!-- XML 1.0 well-formedness forbids these control characters, so the XML parser enforces it upstream -->
        <p class="rule">Fichier non valide, présence de caractères spéciaux non autorisés.</p>
        <p class="description">Contrôle absence de caractères non autorisés pour les valeurs de propriété XML (ie à l'intérieur des balises)</p>
    </pattern>

    <pattern id="rule-CV00002" errorType="Bloquante" ruleId="CV00002" nonImplementable="true">
        <!-- Requires the authenticated session identity -->
        <p class="rule">Erreur de déclarant.</p>
        <p class="description">Ce contrôle vérifie que le déclarant mentionné dans la GIR correspond au déclarant pour lequel le dépôt est effectué.</p>
    </pattern>

    <pattern id="rule-CV00003" errorType="Bloquante" ruleId="CV00003" nonImplementable="true">
        <!-- Authorization service -->
        <p class="rule">Erreur d'habilitation.</p>
        <p class="description">Ce contrôle vérifie que le déposant (= l'usager autorisé à déposer pour un SIREN/IDSP déclarant), qui peut être différent du déclarant mentionné dans la GIR contenue dans le fichier XML déposé, possède les habilitations pour effectuer le dépôt GIR sur l'espace professionnel.</p>
    </pattern>

    <pattern id="rule-CV00004" errorType="Bloquante" ruleId="CV00004" nonImplementable="true">
        <!-- Requires server-side submission timestamp, not in the XML -->
        <p class="rule">Dépôt avant la date de clôture</p>
        <p class="description">Ce contrôle vérifie que la déclaration GIR n'est pas déposée avant la date de clôture de l'exercice pour lequel le dépôt est effectué.</p>
    </pattern>

    <pattern id="rule-CM60003" errorType="Bloquante" ruleId="CM60003">
        <p class="rule">L'année de la période déclarative doit être antérieure ou égale à l'année en cours.</p>
        <p class="description">La valeur de l'élément « ReportingPeriod » (année sous format YYYY) doit être inférieure ou égale à l'année courante MessageSpec/ReportingPeriod</p>
        <rule context="g:MessageSpec/g:ReportingPeriod[. castable as xs:date]">
            <assert test="year-from-date(xs:date(.)) &lt;= year-from-date(current-date())">
                <value-of select="f:prefix('French specific errors', 'MessageSpec', 'CM60003', (
                    concat('ReportingPeriod=', .)
                ))"/> The ReportingPeriod year must be earlier than or equal to the current year.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CV00005" errorType="Bloquante" ruleId="CV00005">
        <p class="rule">Délai de dépôt expiré. La déclaration d'informations ne peut pas être déposée au-delà de la fin de la cinquième année qui suit celle au titre de laquelle l'imposition est due.</p>
        <p class="description">Ce contrôle vérifie que la déclaration GIR n'est pas déposée après un délai autorisé par l'administration.</p>
        <rule context="g:MessageSpec/g:ReportingPeriod[. castable as xs:date]">
            <assert test="(year-from-date(current-date()) - year-from-date(xs:date(.))) &lt;= 5">
                <value-of select="f:prefix('French specific errors', 'MessageSpec', 'CV00005', (
                    concat('ReportingPeriod=', .)
                ))"/> The GIR cannot be filed more than 5 years after the reporting period.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CV00006" errorType="Bloquante" ruleId="CV00006" nonImplementable="true">
        <!-- XML well-formedness and XSD already guarantee a single GLOBE_OECD root -->
        <p class="rule">Déclarations multiples</p>
        <p class="description">Ce contrôle vérifie que le fichier XML reçu ne contient qu'une et une seule GIR (exemple : si le dépôt est effectué par un déposant habilité à déposer des GIR pour des déclarants différents, les GIR devront être déposées dans des fichiers distincts).</p>
    </pattern>

    <pattern id="rule-CV50009" errorType="Bloquante" ruleId="CV50009" nonImplementable="true">
        <!-- Environment-level (production vs test) -->
        <p class="rule">Transmission à tort de données de test. Une ou plusieurs balises DocTypeIndic contiennent des valeurs acceptées uniquement en environnement de test (OECD10, OECD11, OECD12, OECD13). En environnement de production, sont acceptées uniquement les valeurs suivantes : OECD0, OECD1, OECD2, OECD3.</p>
        <p class="description">Ce contrôle vérifie que les balises DocTypeIndic du fichier XML reçu sont correctement renseignées pour un fichier en environnement de production.</p>
    </pattern>

    <pattern id="rule-CV50008" errorType="Informative" ruleId="CV50008" nonImplementable="true">
        <!-- Environment-level (production vs test) -->
        <p class="rule">Transmission à tort de données de production. Le dépôt est considéré comme un dépôt de test car les données ont été déposées en environnement de test.</p>
        <p class="description">Ce contrôle vérifie que les balises DocTypeIndic du fichier XML reçu sont correctement renseignées pour un fichier en environnement de tests partenaires.</p>
    </pattern>

    <pattern id="rule-CV60004-gir101" errorType="Bloquante" ruleId="CV60004">
        <p class="rule">Incohérence entre MessageTypeIndic et DocTypeIndic. Un fichier initial (MessageTypeIndic = GIR101), ne doit contenir que des enregistrements nouveaux ou complémentaires (DocTypeIndic = OECD1 ou OECD11). Au contraire un fichier correctif (MessageTypdeIndic = GIR 102) ne doit contenir que des enregistrements correctifs (DocTypeIndic = OECD2 ou OECD12) ou des suppressions (DocTypeIndic = OECD3 ou OECD13), hormis le FilingInfo/DocSpec qui peut avoir un DocTypeIndic = OECD0 ou OECD10.</p>
        <p class="description">Ce contrôle vérifie que les balises DocTypeIndic et CorrDocRefId du fichier XML reçu sont correctement renseignées. GLOBE_OECD/GLOBEBody/FilingInfo/DocSpec, GLOBE_OECD/GLOBEBody/GeneralSection/DocSpec, GLOBE_OECD/GLOBEBody/Summary/DocSpec, GLOBE_OECD/GLOBEBody/JurisdictionSection/DocSpec et GLOBE_OECD/GLOBEBody/UTPRAttribution/DocSpec</p>
        <rule context="g:GLOBEBody[../g:MessageSpec/g:MessageTypeIndic = 'GIR101']
                                  /*[g:DocSpec/stf:DocTypeIndic]/g:DocSpec/stf:DocTypeIndic">
            <assert test=". = 'OECD1' or . = 'OECD11'">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CV60004', (
                    concat('MessageTypeIndic=', ancestor::g:GLOBE_OECD/g:MessageSpec/g:MessageTypeIndic),
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('DocTypeIndic=', .),
                    concat('DocRefId=', ../stf:DocRefId)
                ))"/> When MessageTypeIndic is GIR101 (initial filing), every DocTypeIndic must be OECD1 or OECD11.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CV60004-gir102-nonfilinginfo" errorType="Bloquante" ruleId="CV60004">
        <p class="rule">Incohérence entre MessageTypeIndic et DocTypeIndic. Un fichier initial (MessageTypeIndic = GIR101), ne doit contenir que des enregistrements nouveaux ou complémentaires (DocTypeIndic = OECD1 ou OECD11). Au contraire un fichier correctif (MessageTypdeIndic = GIR 102) ne doit contenir que des enregistrements correctifs (DocTypeIndic = OECD2 ou OECD12) ou des suppressions (DocTypeIndic = OECD3 ou OECD13), hormis le FilingInfo/DocSpec qui peut avoir un DocTypeIndic = OECD0 ou OECD10.</p>
        <p class="description">Ce contrôle vérifie que les balises DocTypeIndic et CorrDocRefId du fichier XML reçu sont correctement renseignées. GLOBE_OECD/GLOBEBody/FilingInfo/DocSpec, GLOBE_OECD/GLOBEBody/GeneralSection/DocSpec, GLOBE_OECD/GLOBEBody/Summary/DocSpec, GLOBE_OECD/GLOBEBody/JurisdictionSection/DocSpec et GLOBE_OECD/GLOBEBody/UTPRAttribution/DocSpec</p>
        <rule context="g:GLOBEBody[../g:MessageSpec/g:MessageTypeIndic = 'GIR102']
                                  /(g:GeneralSection|g:Summary|g:JurisdictionSection|g:UTPRAttribution)
                                  /g:DocSpec/stf:DocTypeIndic">
            <assert test=". = 'OECD2' or . = 'OECD3' or . = 'OECD12' or . = 'OECD13'">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CV60004', (
                    concat('MessageTypeIndic=', ancestor::g:GLOBE_OECD/g:MessageSpec/g:MessageTypeIndic),
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('DocTypeIndic=', .),
                    concat('DocRefId=', ../stf:DocRefId)
                ))"/> When MessageTypeIndic is GIR102, the DocTypeIndic for sections other than FilingInfo must be a correction (OECD2/OECD12) or deletion (OECD3/OECD13).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CV60004-gir102-filinginfo" errorType="Bloquante" ruleId="CV60004">
        <p class="rule">Incohérence entre MessageTypeIndic et DocTypeIndic. Un fichier initial (MessageTypeIndic = GIR101), ne doit contenir que des enregistrements nouveaux ou complémentaires (DocTypeIndic = OECD1 ou OECD11). Au contraire un fichier correctif (MessageTypdeIndic = GIR 102) ne doit contenir que des enregistrements correctifs (DocTypeIndic = OECD2 ou OECD12) ou des suppressions (DocTypeIndic = OECD3 ou OECD13), hormis le FilingInfo/DocSpec qui peut avoir un DocTypeIndic = OECD0 ou OECD10.</p>
        <p class="description">Ce contrôle vérifie que les balises DocTypeIndic et CorrDocRefId du fichier XML reçu sont correctement renseignées. GLOBE_OECD/GLOBEBody/FilingInfo/DocSpec, GLOBE_OECD/GLOBEBody/GeneralSection/DocSpec, GLOBE_OECD/GLOBEBody/Summary/DocSpec, GLOBE_OECD/GLOBEBody/JurisdictionSection/DocSpec et GLOBE_OECD/GLOBEBody/UTPRAttribution/DocSpec</p>
        <rule context="g:GLOBEBody[../g:MessageSpec/g:MessageTypeIndic = 'GIR102']
                                  /g:FilingInfo/g:DocSpec/stf:DocTypeIndic">
            <assert test=". = 'OECD0' or . = 'OECD2' or . = 'OECD3'
                       or . = 'OECD10' or . = 'OECD12' or . = 'OECD13'">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CV60004', (
                    concat('MessageTypeIndic=', ancestor::g:GLOBE_OECD/g:MessageSpec/g:MessageTypeIndic),
                    'Section=FilingInfo',
                    concat('DocTypeIndic=', .),
                    concat('DocRefId=', ../stf:DocRefId)
                ))"/> When MessageTypeIndic is GIR102, FilingInfo DocTypeIndic must be a resend (OECD0/OECD10), correction (OECD2/OECD12) or deletion (OECD3/OECD13).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CV00013" errorType="Bloquante" ruleId="CV00013">
        <p class="rule">Erreur de valorisation des balises "DocTypeIndic" pour chacun des blocs "FilingInfo", "GeneralSection", "Summary", "JurisdictionSection", "UTPRAttribution". Si La valeur est "OECD3" ou "OECD13" dans la "FilingInfo" de la balise "DocTypeIndic" du bloc "DocSpec", alors la valorisation des balises "DocTypeIndic", pour chacun des autres blocs "GeneralSection", "Summary", "JurisdictionSection", "UTPRAttribution" doit être également "OECD3" ou "OECD13"</p>
        <p class="description">Ce contrôle vérifie que les balises DocTypeIndic "DocRefld" et CorrDocRefId du fichier XML reçu sont correctement renseignées dans tous les blocs de la déclaration GIR.</p>
        <rule context="g:GLOBEBody[g:FilingInfo/g:DocSpec/stf:DocTypeIndic = 'OECD3'
                                or g:FilingInfo/g:DocSpec/stf:DocTypeIndic = 'OECD13']
                                  /(g:GeneralSection|g:Summary|g:JurisdictionSection|g:UTPRAttribution)
                                  /g:DocSpec/stf:DocTypeIndic">
            <assert test=". = 'OECD3' or . = 'OECD13'">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CV00013', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('DocTypeIndic=', .),
                    concat('DocRefId=', ../stf:DocRefId)
                ))"/> When FilingInfo is being deleted (OECD3/OECD13), every other section must also carry OECD3 or OECD13.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CV60001" errorType="Bloquante" ruleId="CV60001">
        <p class="rule">Format erroné du MessageRefId. Le MessageRefID doit être au format FRYYYYFRSIRENX Avec : FR = constante, YYYY = année contenue dans la balise ReportingPeriod, SIREN = SIREN ou IDSP de l'entité déclarante, X = Identifiant unique.</p>
        <p class="description">Ce contrôle vérifie que l'identifiant MessageRefID commence par le code du pays de la juridiction d'envoi (valeur de la balise "TransmittingCountry"), puis l'année de la période de la déclaration (année de la valeur de la balise ReportingPeriod du GLOBE_OECD/MessageSpec/ReportingPeriod), puis le code du pays de réception (valeur de la balise "ReceivingCountry") avant un identifiant unique.</p>
        <rule context="g:MessageSpec/g:MessageRefId">
            <assert test="matches(., '^FR\d{4}FR\d{9}.+$')">
                <value-of select="f:prefix('French specific errors', 'MessageSpec', 'CV60001', (
                    concat('MessageRefId=', .)
                ))"/> MessageRefId must follow the format FRYYYYFR&lt;SIREN&gt;X (TransmittingCountry=FR, 4-digit reporting year, ReceivingCountry=FR, declarant SIREN/IDSP on 9 digits, then a unique identifier).
            </assert>
            <assert test="not(matches(., '^FR\d{4}FR\d{9}.+$'))
                       or substring(., 9, 9) = normalize-space(ancestor::g:GLOBE_OECD/g:GLOBEBody/g:FilingInfo/g:FilingCE/g:TIN)">
                <value-of select="f:prefix('French specific errors', 'MessageSpec', 'CV60001', (
                    concat('MessageRefId=', .),
                    concat('MessageRefId SIREN=', substring(., 9, 9)),
                    concat('FilingCE TIN=', ancestor::g:GLOBE_OECD/g:GLOBEBody/g:FilingInfo/g:FilingCE/g:TIN)
                ))"/> The SIREN/IDSP embedded in MessageRefId (positions 9–17) must match the declarant SIREN/IDSP declared at FilingInfo/FilingCE/TIN.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CV60011" errorType="Bloquante" ruleId="CV60011">
        <p class="rule">Format erroné du DocRefID. Les DocRefId doivent être au format FRYYYYSIRENX Avec : FR = constante, YYYY = année contenue dans la balise ReportingPeriod, SIREN = SIREN ou IDSP de l'entité déclarante, X = Identifiant unique.</p>
        <p class="description">Ce contrôle vérifie que l'identifiant dans DocRefID est composé du code du pays de la juridiction d'envoi (valeur de la balise "TransmittingCountry"), puis de l'année de la période de la déclaration (année de la valeur de la balise ReportingPeriod du GLOBE_OECD/MessageSpec/ReportingPeriod), suivi d'un identifiant unique.</p>
        <rule context="g:GLOBEBody//stf:DocRefId">
            <assert test="matches(., '^FR\d{4}\d{9}.+$')">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CV60011', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('DocRefId=', .)
                ))"/> DocRefId must follow the format FRYYYY&lt;SIREN&gt;X (FR, 4-digit reporting year, declarant SIREN/IDSP on 9 digits, then a unique identifier).
            </assert>
            <assert test="not(matches(., '^FR\d{4}\d{9}.+$'))
                       or substring(., 7, 9) = normalize-space(ancestor::g:GLOBE_OECD/g:GLOBEBody/g:FilingInfo/g:FilingCE/g:TIN)">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CV60011', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('DocRefId=', .),
                    concat('DocRefId SIREN=', substring(., 7, 9)),
                    concat('FilingCE TIN=', ancestor::g:GLOBE_OECD/g:GLOBEBody/g:FilingInfo/g:FilingCE/g:TIN)
                ))"/> The SIREN/IDSP embedded in DocRefId (positions 7–15) must match the declarant SIREN/IDSP declared at FilingInfo/FilingCE/TIN.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CV00016" errorType="Bloquante" ruleId="CV00016">
        <p class="rule">Format erroné du CorrDocRefld. Les CorrDocRefId doivent être au format FRYYYYSIRENX Avec : FR = constante, YYYY = année contenue dans la balise ReportingPeriod, SIREN = SIREN ou IDSP de l'entité déclarante, X = Identifiant unique.</p>
        <p class="description">Ce contrôle vérifie que la balise CorrDocRefld est composée des mêmes éléments que le DocRefID, soit du code du pays de la juridiction d'envoi (valeur de la balise "TransmittingCountry"), puis de l'année de la période de la déclaration (année de la valeur de la balise ReportingPeriod du GLOBE_OECD/MessageSpec/ReportingPeriod), suivi d'un identifiant unique.</p>
        <rule context="g:GLOBEBody//stf:CorrDocRefId">
            <assert test="matches(., '^FR\d{4}\d{9}.+$')">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CV00016', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('CorrDocRefId=', .)
                ))"/> CorrDocRefId must follow the same FRYYYY&lt;SIREN&gt;X format as DocRefId.
            </assert>
            <assert test="not(matches(., '^FR\d{4}\d{9}.+$'))
                       or substring(., 7, 9) = normalize-space(ancestor::g:GLOBE_OECD/g:GLOBEBody/g:FilingInfo/g:FilingCE/g:TIN)">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CV00016', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('CorrDocRefId=', .),
                    concat('CorrDocRefId SIREN=', substring(., 7, 9)),
                    concat('FilingCE TIN=', ancestor::g:GLOBE_OECD/g:GLOBEBody/g:FilingInfo/g:FilingCE/g:TIN)
                ))"/> The SIREN/IDSP embedded in CorrDocRefId (positions 7–15) must match the declarant SIREN/IDSP declared at FilingInfo/FilingCE/TIN (the declarant cannot change between submissions per CI00010).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CV00018" errorType="Bloquante" ruleId="CV00018">
        <p class="rule">État ou territoire émetteur/destinataire erroné. L'État ou territoire émetteur et destinataire de la déclaration doit être la France (TransmittingCountry = FR et ReceivingCountry = FR).</p>
        <p class="description">Ce contrôle vérifie que le bloc de données "MessageSpec" (header) contient les balises "TransmittingCountry" et "ReceivingCountry" valorisées avec le code du pays France pour les GIR acquises en France.</p>
        <rule context="g:MessageSpec">
            <assert test="g:TransmittingCountry = 'FR'">
                <value-of select="f:prefix('French specific errors', 'MessageSpec', 'CV00018', (
                    concat('MessageRefId=', g:MessageRefId),
                    concat('TransmittingCountry=', g:TransmittingCountry)
                ))"/> TransmittingCountry must be FR.
            </assert>
            <assert test="g:ReceivingCountry = 'FR'">
                <value-of select="f:prefix('French specific errors', 'MessageSpec', 'CV00018', (
                    concat('MessageRefId=', g:MessageRefId),
                    concat('ReceivingCountry=', g:ReceivingCountry)
                ))"/> ReceivingCountry must be FR.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CV00019" errorType="Informative" ruleId="CV00019">
        <p class="rule">Dépôt local. Votre dépôt est considéré comme un dépôt local car la balise FilingInfo/Role a pour valeur GIR403 ou GIR404 ou GIR405 La déclaration ne sera pas échangée avec les Etats ou territoires partenaires.</p>
        <p class="description">Ce contrôle ne relèvera pas une anomalie mais une alerte, afin d'informer le déposant que dans les cas prévus au II de l'article 223 WW et au 1° de l'article 223 WW bis du CGI (traduits dans le schéma par les codes de GIR403 ou GIR404 ou GIR405), il n'y a pas de dissémination de la déclaration GIR.</p>
        <rule context="g:GLOBEBody/g:FilingInfo[g:Role = 'GIR403' or g:Role = 'GIR404' or g:Role = 'GIR405']">
            <report test="true()">
                <value-of select="f:prefix('French specific informations', 'FilingInfo', 'CV00019', (
                    concat('Role=', g:Role),
                    concat('FilingInfo DocRefId=', g:DocSpec/stf:DocRefId)
                ))"/> Local filing detected (Role <value-of select="g:Role"/>): the GIR is not exchanged with foreign jurisdictions.
            </report>
        </rule>
    </pattern>

    <pattern id="rule-CV60019" errorType="Bloquante" ruleId="CV60019">
        <p class="rule">Incohérence entre la balise FilingInfo/Role et la balise RecJurCode. Dans le cas d'un dépôt local de la déclaration d'informations (FilingInfo/Role = GIR403 ou GIR404" ou "GIR405"), l'État ou territoire destinataire de chaque section doit être uniquement la France (RecJurCode = FR).</p>
        <p class="description">Ce contrôle vérifie que chaque liste "RecJurCode" d'un fichier XML est valorisée avec le code du pays France pour les GIR acquises en France dans les cas prévus au II de l'article 223 WW et au 1° de l'article 223 WW bis du CGI (traduits dans le schéma par les codes GIR403 ou GIR404 ou GIR405).</p>
        <rule context="g:GLOBEBody[g:FilingInfo/g:Role = 'GIR403'
                                or g:FilingInfo/g:Role = 'GIR404'
                                or g:FilingInfo/g:Role = 'GIR405']
                                  //g:RecJurCode">
            <assert test=". = 'FR'">
                <value-of select="f:prefix('French specific errors', 'RecJurCode', 'CV60019', (
                    concat('Role=', ancestor::g:GLOBEBody/g:FilingInfo/g:Role),
                    concat('Section=', local-name(parent::*)),
                    concat('RecJurCode=', .)
                ))"/> When the filing Role is GIR403, GIR404 or GIR405 (local filing), every RecJurCode must be FR.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60020" errorType="Bloquante" ruleId="CM60020">
        <p class="rule">Dates de l'exercice erronées</p>
        <p class="description">Contrôle sur la date de début qui doit être &lt; ou = à la date de fin (balise Period/Start du GLOBEBody/FilingInfo/Period &lt; ou = à balise Period/End du GLOBEBody/FilingInfo/Period du fichier XML)</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:Period/g:Start[. castable as xs:date][../g:End castable as xs:date]">
            <assert test="xs:date(.) &lt;= xs:date(../g:End)">
                <value-of select="f:prefix('French specific errors', 'FilingInfo', 'CM60020', (
                    concat('FilingInfo DocRefId=', ancestor::g:FilingInfo/g:DocSpec/stf:DocRefId)
                ))"/> The Period start date (<value-of select="."/>) must be earlier than or equal to the Period end date (<value-of select="../g:End"/>).
            </assert>
        </rule>
    </pattern>

    <!-- Other TINs with @issuedBy='FR' are not Luhn-checked: IDSPs may not satisfy it.
         The more specific declarant rule comes first because Schematron applies the
         first matching rule only. -->
    <pattern id="rule-CM00004" errorType="Bloquante" ruleId="CM00004">
        <p class="rule">Erreur de format du SIREN du déclarant. Le SIREN et les attributs correspondants doivent être correctement remplis.</p>
        <p class="description">L'algorithme, la structure et/ou le format du SIREN/IDSP déclaré est invalide</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:FilingCE/g:TIN[@issuedBy = 'FR']">
            <assert test="matches(normalize-space(.), '^\d{9}$')">
                <value-of select="f:prefix('French specific errors', 'FilingInfo', 'CM00004', (
                    concat('FilingInfo DocRefId=', ancestor::g:FilingInfo/g:DocSpec/stf:DocRefId),
                    concat('FilingCE TIN=', .)
                ))"/> The declarant SIREN/IDSP must be 9 digits.
            </assert>
            <assert test="f:siren-luhn-valid(normalize-space(.))">
                <value-of select="f:prefix('French specific errors', 'FilingInfo', 'CM00004', (
                    concat('FilingInfo DocRefId=', ancestor::g:FilingInfo/g:DocSpec/stf:DocRefId),
                    concat('FilingCE TIN=', .)
                ))"/> The declarant SIREN must satisfy the Luhn checksum.
            </assert>
        </rule>
        <rule context="g:TIN[@issuedBy = 'FR']">
            <assert test="matches(normalize-space(.), '^\d{9}$')">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM00004', (
                    concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                    concat('TIN=', .)
                ))"/> A TIN issued by FR must be 9 digits exactly (SIREN/IDSP).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM00005" errorType="Bloquante" ruleId="CM00005" nonImplementable="true">
        <!-- Requires DGFiP identity database -->
        <p class="rule">Déclarant inconnu. Veuillez contacter votre service gestionnaire.</p>
        <p class="description">Aucun identifiant technique interne de la DGFIP n'est retourné (identifiant technique interne de la DGFIP non trouvé) pour le SIREN. Le déposant doit s'assurer que le formulaire 2065-INT-SD avait correctement été complété en amont, avant de contacter le service gestionnaire.</p>
    </pattern>

    <pattern id="rule-CM00006" errorType="Bloquante" ruleId="CM00006" nonImplementable="true">
        <!-- Requires DGFiP obligation database -->
        <p class="rule">Obligation fiscale inconnue. Veuillez contacter votre service gestionnaire.</p>
        <p class="description">Aucune obligation fiscale n'est retournée sur l'identifiant technique interne de la DGFIP, l'obligation fiscale est inconnue sur la période. Le déposant doit s'assurer que le formulaire 2065-INT-SD avait correctement été complété en amont, avant de contacter le service gestionnaire.</p>
    </pattern>

    <pattern id="rule-CM00007" errorType="Bloquante" ruleId="CM00007" nonImplementable="true">
        <!-- Requires DGFiP filing-modality lookup -->
        <p class="rule">Modalités déclaratives invalides. Veuillez contacter votre service gestionnaire.</p>
        <p class="description">Aucune modalité valide sur l'obligation fiscale. Le déposant doit s'assurer que le formulaire 2065-INT-SD avait correctement été complété en amont, avant de contacter le service gestionnaire.</p>
    </pattern>

    <pattern id="rule-CM00008" errorType="Bloquante" ruleId="CM00008" nonImplementable="true">
        <!-- Requires DGFiP fiscal-year database -->
        <p class="rule">Date de clôture de l'exercice inconnue. Veuillez contacter votre service gestionnaire.</p>
        <p class="description">Aucune caractéristique comptable sur l'obligation fiscale. Le déposant doit s'assurer que le formulaire 2065-INT-SD avait correctement été complété en amont, avant de contacter le service gestionnaire.</p>
    </pattern>

    <pattern id="rule-CM00009" errorType="Bloquante" ruleId="CM00009" nonImplementable="true">
        <!-- Requires DGFiP fiscal-year database -->
        <p class="rule">Période invalide. Veuillez contacter votre service gestionnaire.</p>
        <p class="description">Le déposant doit s'assurer que le formulaire 2065-INT-SD avait correctement été complété en amont, avant de contacter le service gestionnaire.</p>
    </pattern>

    <pattern id="rule-CM70004" errorType="Bloquante" ruleId="CM70004" nonImplementable="true">
        <!-- Requires DGFiP SIREN registry (analogous to OECD 70004) -->
        <p class="rule">SIREN inconnu. Les TIN dont le TypeOfTIN = GIR3001 et le issuedBy = FR doivent correspondent à un SIREN connu de la DGFiP.</p>
        <p class="description">Aucun identifiant français n'est retourné (IDSP ou SIREN non trouvé) après contrôle des entités françaises déclarées dans la GIR</p>
    </pattern>

    <pattern id="rule-CM00011" errorType="Informative" ruleId="CM00011" nonImplementable="true">
        <!-- Signatory list is not shipped with the spec and changes over time -->
        <p class="rule">Destinataires extérieurs au dispositif d'imposition minimale mondiale des groupes</p>
        <p class="description">Ce contrôle permet de vérifier si les juridictions déclarées sont effectivement signataires de la convention PILIER 2 et doivent recevoir les morceaux de GIR qui les concernent Balises "RecJurCode" des blocs "GeneralSection", "Summary", "JurisdictionSection", "UTPRAttribution"</p>
    </pattern>

    <pattern id="rule-CM60006" errorType="Bloquante" ruleId="CM60006">
        <p class="rule">CorrDocRefId (corrigé ou supprimé) présent plusieurs fois dans le même fichier</p>
        <p class="description">Le même « CorrDocRefID » ne peut pas être corrigé ou supprimé plusieurs fois dans le même message.</p>
        <rule context="g:GLOBEBody/*/g:DocSpec/stf:CorrDocRefId">
            <assert test="empty(key('f:corrDocRefIdByValue', string(.)) except .)">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CM60006', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('CorrDocRefId=', .)
                ))"/> CorrDocRefId '<value-of select="."/>' appears more than once in the message. A given DocRefId may only be corrected or deleted once per message.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60007" errorType="Bloquante" ruleId="CM60007">
        <p class="rule">DocRefId présent plusieurs fois dans le même fichier</p>
        <p class="description">Le même « DocRefID » ne peut pas être présent plusieurs fois dans le même message.</p>
        <rule context="g:GLOBEBody//stf:DocRefId">
            <assert test="empty(key('f:docRefIdByValue', string(.)) except .)">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CM60007', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('DocRefId=', .)
                ))"/> DocRefId '<value-of select="."/>' appears more than once in the message.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60012" errorType="Bloquante" ruleId="CM60012">
        <p class="rule">DocTypeIndic incohérent avec la présence d'un CorrDocRefID dans le même bloc. Un DocSpec dont le DocTypeIndic est OECD1 ou OECD0 en environnement de production, OECD11 ou OECD10 en environnement de test ne doit pas contenir de CorrDocRefld.</p>
        <p class="description">Lorsque le « DocTypeIndic » a pour valeur « OECD0 » ou « OECD1 » ou « OECD10 » ou « OECD11 » , l'enregistrement ne doit pas contenir de « CorrDocRefId » GLOBEBody/FilingInfo/DocSpec/CorrDocRefId GLOBEBody/GeneralSection/DocSpec/CorrDocRefId GLOBEBody/Summary/DocSpec/CorrDocRefId GLOBEBody/JurisdictionSection/DocSpec/CorrDocRefId GLOBEBody/UTPRAttribution/DocSpec/CorrDocRefId</p>
        <rule context="g:GLOBEBody/*/g:DocSpec[stf:DocTypeIndic = 'OECD0' or stf:DocTypeIndic = 'OECD1'
                                            or stf:DocTypeIndic = 'OECD10' or stf:DocTypeIndic = 'OECD11']">
            <assert test="not(stf:CorrDocRefId)">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CM60012', (
                    concat('Section=', local-name(parent::*)),
                    concat('DocTypeIndic=', stf:DocTypeIndic),
                    concat('DocRefId=', stf:DocRefId)
                ))"/> When DocTypeIndic is OECD0, OECD1, OECD10 or OECD11, CorrDocRefId must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60013" errorType="Bloquante" ruleId="CM60013">
        <p class="rule">DocTypeIndic = OECD0 incohérent au sein des bloc GeneralSection, Summary, JurisdictionSection et UTPRAttribution. La valeur OECD0 (renvoi de données) est autorisée exclusivement pour le DocTypeIndic du bloc FilingInfo et ne doit pas être utilisée pour un autre bloc.</p>
        <p class="description">La valeur OECD0 de l'élément « DocTypeIndic » n'est autorisée que pour un enregistrement de nature « FilingInfo ». Cette valeur n'est pas autorisée dans le DocTypeIndic pour les enregistrements « GeneralSection », « Summary », « JurisdictionSection » et « UTPRAttribution » GLOBEBody/GeneralSection/DocSpec/DocTypeIndic GLOBEBody/Summary/DocSpec/DocTypeIndic GLOBEBody/JurisdictionSection/DocSpec/DocTypeIndic GLOBEBody/UTPRAttribution/DocSpec/DocTypeIndic</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:DocSpec/stf:DocTypeIndic |
                       g:GLOBEBody/g:Summary/g:DocSpec/stf:DocTypeIndic |
                       g:GLOBEBody/g:JurisdictionSection/g:DocSpec/stf:DocTypeIndic |
                       g:GLOBEBody/g:UTPRAttribution/g:DocSpec/stf:DocTypeIndic">
            <assert test=". != 'OECD0'">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CM60013', (
                    concat('Section=', local-name(parent::*/parent::*)),
                    concat('DocTypeIndic=', .),
                    concat('DocRefId=', ../stf:DocRefId)
                ))"/> OECD0 (resend) is only allowed for FilingInfo DocTypeIndic. It cannot be used for GeneralSection, Summary, JurisdictionSection or UTPRAttribution.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60015" errorType="Bloquante" ruleId="CM60015">
        <p class="rule">CorrDocRefld manquant</p>
        <p class="description">Lorsque le « DocTypeIndic » a pour valeur « OECD2 » ou « OECD3 », l'enregistrement doit obligatoirement contenir un « CorrDocRefId » GLOBEBody/FilingInfo/DocSpec/CorrDocRefId GLOBEBody/GeneralSection/DocSpec/CorrDocRefId GLOBEBody/Summary/DocSpec/CorrDocRefId GLOBEBody/JurisdictionSection/DocSpec/CorrDocRefId GLOBEBody/UTPRAttribution/DocSpec/CorrDocRefId</p>
        <rule context="g:GLOBEBody/*/g:DocSpec[stf:DocTypeIndic = 'OECD2' or stf:DocTypeIndic = 'OECD3'
                                            or stf:DocTypeIndic = 'OECD12' or stf:DocTypeIndic = 'OECD13']">
            <assert test="stf:CorrDocRefId">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CM60015', (
                    concat('Section=', local-name(parent::*)),
                    concat('DocTypeIndic=', stf:DocTypeIndic),
                    concat('DocRefId=', stf:DocRefId)
                ))"/> When DocTypeIndic is a correction (OECD2/OECD12) or deletion (OECD3/OECD13), CorrDocRefId must be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60016" errorType="Bloquante" ruleId="CM60016">
        <p class="rule">GeneralSection preexistante. Lorsque le DocTypeIndic du bloc FilingInfo a pour valeur OECD0, alors le DocTypeIndic du bloc GeneralSection, s'il est fourni, ne peut être ni OECD1 ni OECD3.</p>
        <p class="description">Lorsque le « DocTypeIndic » de l'élément « FilingInfo » a pour valeur « OECD0 », alors la valeur de « DocTypeIndic » de l'élément « GeneralSection » ne peut pas être ni « OECD1 » ni « OECD3 » GloBEBody/FilingInfo/DocSpec/DocTypeIndic GloBEBody/GeneralSection/DocSpec/DocTypeIndic</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:DocSpec/stf:DocTypeIndic
                         [ancestor::g:GLOBEBody/g:FilingInfo/g:DocSpec/stf:DocTypeIndic = 'OECD0']">
            <assert test=". != 'OECD1' and . != 'OECD3'">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CM60016', (
                    concat('FilingInfo DocTypeIndic=', ancestor::g:GLOBEBody/g:FilingInfo/g:DocSpec/stf:DocTypeIndic),
                    concat('GeneralSection DocTypeIndic=', .),
                    concat('GeneralSection DocRefId=', ../stf:DocRefId)
                ))"/> When FilingInfo DocTypeIndic is OECD0 (resend), the GeneralSection DocTypeIndic, if present, must not be OECD1 or OECD3.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60017" errorType="Bloquante" ruleId="CM60017">
        <p class="rule">GeneralSection manquante. Lorsque le DocTypeIndic du bloc FilingInfo a pour valeur OECD1, cela indique qu'il s'agit d'un dépôt initial. Le bloc GeneralSection doit donc être complété.</p>
        <p class="description">Lorsque le « DocTypeIndic » de l'élément « FilingInfo » a pour valeur « OECD1 », l'élément « GeneralSection » doit être obligatoirement complété GloBEBody/FilingInfo/DocSpec/DocTypeIndic GloBEBody/GeneralSection/DocSpec/DocTypeIndic</p>
        <rule context="g:GLOBEBody[g:FilingInfo/g:DocSpec/stf:DocTypeIndic = 'OECD1']">
            <assert test="g:GeneralSection">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CM60017', (
                    concat('FilingInfo DocRefId=', g:FilingInfo/g:DocSpec/stf:DocRefId)
                ))"/> When FilingInfo DocTypeIndic is OECD1 (initial filing), the GeneralSection block must be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM00012-doctype" errorType="Bloquante" ruleId="CM00012">
        <p class="rule">GeneralSection multiples. Lorsque le DocTypeIndic du bloc FilingInfo a pour valeur OECD2, le DocTypeIndic du bloc GeneralSection, s'il est présent, ne peut être que OECD2.</p>
        <p class="description">Lorsque le DocTypeIndic du bloc FilingInfo a pour valeur OECD2, alors le DocTypeIndic du bloc GeneralSection ne peut être que OECD2. Un et un seul bloc GeneralSection est autorisé dans la déclaration. En cas d'envoi correctif, la balise DocTypeIndic doit avoir une valeur OECD2 GloBEBody/FilingInfo/DocSpec/DocTypeIndic GloBEBody/GeneralSection/DocSpec/DocTypeIndic</p>
        <rule context="g:GLOBEBody/g:GeneralSection/g:DocSpec/stf:DocTypeIndic
                         [ancestor::g:GLOBEBody/g:FilingInfo/g:DocSpec/stf:DocTypeIndic = 'OECD2']">
            <assert test=". = 'OECD2'">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CM00012', (
                    concat('FilingInfo DocTypeIndic=', ancestor::g:GLOBEBody/g:FilingInfo/g:DocSpec/stf:DocTypeIndic),
                    concat('GeneralSection DocTypeIndic=', .),
                    concat('GeneralSection DocRefId=', ../stf:DocRefId)
                ))"/> When FilingInfo DocTypeIndic is OECD2 (correction), the GeneralSection DocTypeIndic, if present, must be OECD2.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM00012-cardinality" errorType="Bloquante" ruleId="CM00012">
        <p class="rule">GeneralSection multiples. Lorsque le DocTypeIndic du bloc FilingInfo a pour valeur OECD2, le DocTypeIndic du bloc GeneralSection, s'il est présent, ne peut être que OECD2.</p>
        <p class="description">Lorsque le DocTypeIndic du bloc FilingInfo a pour valeur OECD2, alors le DocTypeIndic du bloc GeneralSection ne peut être que OECD2. Un et un seul bloc GeneralSection est autorisé dans la déclaration. En cas d'envoi correctif, la balise DocTypeIndic doit avoir une valeur OECD2 GloBEBody/FilingInfo/DocSpec/DocTypeIndic GloBEBody/GeneralSection/DocSpec/DocTypeIndic</p>
        <rule context="g:GLOBEBody">
            <assert test="count(g:GeneralSection) &lt;= 1">
                <value-of select="f:prefix('French specific errors', 'DocSpec', 'CM00012', (
                    concat('GeneralSection count=', count(g:GeneralSection))
                ))"/> Only one GeneralSection block is allowed per declaration.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM70001" errorType="Bloquante" ruleId="CM70001">
        <p class="rule">Balise TIN erronée. Si l'attribut TypeOfTIN = GIR3004, alors : - la balise TIN = NOTIN - l'attribut Unkow = TRUE - l'attribut IssuedBy ne doit pas être fourni.</p>
        <p class="description">Si la valeur « TypeOfTIN » est « GIR3004 », la valeur du « TIN » doit contenir le texte « NOTIN », la valeur « Unkow » doit être « TRUE » et « IssuedBy » ne doit pas être fourni.</p>
        <rule context="g:TIN[@TypeOfTIN = 'GIR3004']">
            <let name="ids" value="(
                concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                concat('TIN=', .)
            )"/>
            <assert test="normalize-space(.) = 'NOTIN'">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70001', $ids)"/> TypeOfTIN is GIR3004: the TIN value must be 'NOTIN'.
            </assert>
            <assert test="@unknown = true()">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70001', $ids)"/> TypeOfTIN is GIR3004: the attribute unknown must be true.
            </assert>
            <assert test="not(@issuedBy)">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70001', $ids)"/> TypeOfTIN is GIR3004: the attribute issuedBy must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM70002" errorType="Bloquante" ruleId="CM70002">
        <p class="rule">Balise TIN erronée. Si l'attribut TIN = NOTIN, alors : - la balise TypeOfTIN = GIR3004 - l'attribut Unkow = TRUE - l'attribut IssuedBy ne doit pas être fourni.</p>
        <p class="description">Si la valeur du « TIN » contient le texte NOTIN », la valeur de « TypeOfTIN » doit être « GIR3004 », la valeur de « Unkow » doit être « TRUE » et « IssuedBy » ne doit pas être fourni.</p>
        <rule context="g:TIN[normalize-space(.) = 'NOTIN']">
            <let name="ids" value="(
                concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                concat('TIN=', .)
            )"/>
            <assert test="@TypeOfTIN = 'GIR3004'">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70002', $ids)"/> TIN value is 'NOTIN': TypeOfTIN must be GIR3004.
            </assert>
            <assert test="@unknown = true()">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70002', $ids)"/> TIN value is 'NOTIN': the attribute unknown must be true.
            </assert>
            <assert test="not(@issuedBy)">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70002', $ids)"/> TIN value is 'NOTIN': the attribute issuedBy must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM70003" errorType="Bloquante" ruleId="CM70003">
        <p class="rule">Balise TIN erronée. Si l'attribut Unkow = TRUE, alors : - la balise TIN = NOTIN - l'attribut TypeOfTIN = GIR3004 - l'attribut IssuedBy ne doit pas être fourni.</p>
        <p class="description">Si la valeur Unkow » est « TRUE », la valeur du « TIN » doit contenir le texte « NOTIN », la valeur « TypeOfTIN » doit être « GIR3004 » et IssuedBy ne doit pas être fourni.</p>
        <rule context="g:TIN[@unknown = true()]">
            <let name="ids" value="(
                concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                concat('TIN=', .)
            )"/>
            <assert test="normalize-space(.) = 'NOTIN'">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70003', $ids)"/> unknown is true: the TIN value must be 'NOTIN'.
            </assert>
            <assert test="@TypeOfTIN = 'GIR3004'">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70003', $ids)"/> unknown is true: TypeOfTIN must be GIR3004.
            </assert>
            <assert test="not(@issuedBy)">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70003', $ids)"/> unknown is true: the attribute issuedBy must not be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM70005" errorType="Bloquante" ruleId="CM70005">
        <p class="rule">Balise TIN erronée. L'attribut issuedBy doit toujours être renseigné sauf si la valeur de TypeOfTIN est GIR3003 ou GIR3004.</p>
        <p class="description">L'attribut « issuedBy » doit toujours être renseigné sauf si la valeur de « TypeOfTIN » est « GIR3003 » ou « GIR3004 ».</p>
        <rule context="g:TIN">
            <let name="ids" value="(
                concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                concat('TIN=', .)
            )"/>
            <assert test="@TypeOfTIN">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70005', $ids)"/> Every TIN must carry the TypeOfTIN attribute.
            </assert>
            <assert test="@issuedBy or @TypeOfTIN = 'GIR3003' or @TypeOfTIN = 'GIR3004'">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70005', $ids)"/> Every TIN must carry the issuedBy attribute, unless TypeOfTIN is GIR3003 or GIR3004.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM70006" errorType="Bloquante" ruleId="CM70006">
        <p class="rule">Balise TIN erronée. Le DocRefld contient un attribut TypeOfTIN ou Unknown non-autorisé.</p>
        <p class="description">La valeur TypeofTIN « GIR3004 » et la valeur « unknown » « TRUE » ne sont pas autorisés pour les éléments « TIN » placés au sein de : - GeneralSection/CorporateStructure/UPE/ExcludedUPE/ID/TIN - GeneralSection/CorporateStructure/UPE/OtherUPE/ID/TIN - GeneralSection/CorporateStructure/CE/ID/TIN (sauf lorsque la valeur du GlobeStatus est GIR316 ou GIR318) - GeneralSection/CorporateStructure/CE/QIIR/Exception/TIN - JurisdictionSection/GLoBETax/ETR/ETRStatus/ETRComputation/CEComputation/Elections/AggregatedReporting/TaxConsolGroupTIN</p>
        <rule context="g:CorporateStructure/g:CE/g:ID/g:TIN">
            <assert test="(not(@TypeOfTIN = 'GIR3004') and not(@unknown = true()))
                        or ../g:GlobeStatus = 'GIR316'
                        or ../g:GlobeStatus = 'GIR318'">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70006', (
                    'Path=CorporateStructure/CE/ID/TIN',
                    concat('TIN=', .)
                ))"/> TIN under CorporateStructure/CE/ID must not have TypeOfTIN GIR3004 or be flagged unknown, unless GlobeStatus is GIR316 or GIR318.
            </assert>
        </rule>
        <rule context="g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:TIN">
            <let name="ids" value="(
                'Path=CorporateStructure/UPE/OtherUPE/ID/TIN',
                concat('TIN=', .)
            )"/>
            <assert test="not(@TypeOfTIN = 'GIR3004')">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70006', $ids)"/> TIN under CorporateStructure/UPE/OtherUPE/ID must not have TypeOfTIN GIR3004.
            </assert>
            <assert test="not(@unknown = true())">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70006', $ids)"/> TIN under CorporateStructure/UPE/OtherUPE/ID must not be flagged unknown.
            </assert>
        </rule>
        <rule context="g:CorporateStructure/g:UPE/g:ExcludedUPE/g:ID/g:TIN">
            <let name="ids" value="(
                'Path=CorporateStructure/UPE/ExcludedUPE/ID/TIN',
                concat('TIN=', .)
            )"/>
            <assert test="not(@TypeOfTIN = 'GIR3004')">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70006', $ids)"/> TIN under CorporateStructure/UPE/ExcludedUPE/ID must not have TypeOfTIN GIR3004.
            </assert>
            <assert test="not(@unknown = true())">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70006', $ids)"/> TIN under CorporateStructure/UPE/ExcludedUPE/ID must not be flagged unknown.
            </assert>
        </rule>
        <rule context="g:CorporateStructure/g:CE/g:QIIR/g:Exception/g:TIN">
            <let name="ids" value="(
                'Path=CorporateStructure/CE/QIIR/Exception/TIN',
                concat('TIN=', .)
            )"/>
            <assert test="not(@TypeOfTIN = 'GIR3004')">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70006', $ids)"/> TIN under CorporateStructure/CE/QIIR/Exception must not have TypeOfTIN GIR3004.
            </assert>
            <assert test="not(@unknown = true())">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70006', $ids)"/> TIN under CorporateStructure/CE/QIIR/Exception must not be flagged unknown.
            </assert>
        </rule>
        <rule context="g:CEComputation/g:Elections/g:AggregatedReporting/g:TaxConsolGroupTIN">
            <let name="ids" value="(
                'Path=CEComputation/Elections/AggregatedReporting/TaxConsolGroupTIN',
                concat('CE TIN=', ancestor::g:CEComputation/g:TIN),
                concat('TaxConsolGroupTIN=', .)
            )"/>
            <assert test="not(@TypeOfTIN = 'GIR3004')">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70006', $ids)"/> TaxConsolGroupTIN must not have TypeOfTIN GIR3004.
            </assert>
            <assert test="not(@unknown = true())">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70006', $ids)"/> TaxConsolGroupTIN must not be flagged unknown.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM70007" errorType="Bloquante" ruleId="CM70007">
        <p class="rule">Balise TIN erronée</p>
        <p class="description">Lorsque la valeur « TypeofTIN » est « GIR3003 », la valeur de l'élément « TIN » doit être conforme au format [P2JJYYYYMMDDCCCXXX] dans lequel : - P2 est une valeur constante, JJ est le code ISO de l'État ou territoire dans lequel est situé l'entité constitutive, YYYYMMDD fait référence à la date de création de la référence, CCC est une référence de trois lettres à la société ou au groupe, et XXX est un numéro unique pour l'entité au sein de sa déclaration GIR. Cette référence n'est remplacée que dans le cas où un gouvernement ou une administration émet un NIF ou un équivalent fonctionnel pour l'entité.</p>
        <rule context="g:TIN[@TypeOfTIN = 'GIR3003']">
            <assert test="matches(normalize-space(.), '^P2[A-Z]{2}\d{4}(0[1-9]|1[0-2])(0[1-9]|[12]\d|3[01])[A-Z]{3}\d{3}$')">
                <value-of select="f:prefix('French specific errors', 'TIN', 'CM70007', (
                    concat('Path=', string-join(ancestor::*[ancestor::g:GLOBEBody]/local-name(), '/')),
                    concat('TIN=', .)
                ))"/> TypeOfTIN is GIR3003: the TIN must follow the format P2JJYYYYMMDDCCCXXX (P2 constant, JJ ISO jurisdiction code, YYYYMMDD creation date, CCC three-letter reference, XXX three-digit unique number).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60021" errorType="Bloquante" ruleId="CM60021">
        <p class="rule">Incohérence entre balise ReportingPeriod et balise FilingInfo/Period/End</p>
        <p class="description">La date de fin de la période déclarative ne doit pas être postérieure à celle indiquée dans l'élément « ReportingPeriod » du « MessageSpec » GLOBEBody/FilingInfo/Period/End</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:Period/g:End[. castable as xs:date][//g:MessageSpec/g:ReportingPeriod castable as xs:date]">
            <assert test="xs:date(.) &lt;= xs:date(//g:MessageSpec/g:ReportingPeriod)">
                <value-of select="f:prefix('French specific errors', 'FilingInfo', 'CM60021', (
                    concat('FilingInfo DocRefId=', ancestor::g:FilingInfo/g:DocSpec/stf:DocRefId)
                ))"/> The Period end date (<value-of select="."/>) must not be later than the MessageSpec ReportingPeriod (<value-of select="//g:MessageSpec/g:ReportingPeriod"/>).
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60022" errorType="Bloquante" ruleId="CM60022">
        <p class="rule">Entité déclarante avec un rôle EMU mais un identifiant distinct</p>
        <p class="description">Dans l'élément « FilingCE », lorsque le « Role » est « GIR401 », la valeur du « TIN » doit correspondre à la valeur fournie dans « ID » de l'élément « UPE » (« OtherUPE » ou « ExcludedUPE »). GLOBEBody/FilingInfo/FilingCE/Role GLOBEBody/GeneralSection/CorporateStructure/UPE</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:FilingCE[g:Role = 'GIR401']/g:TIN">
            <assert test="//g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:TIN[text() = current()/text()]
                        or //g:CorporateStructure/g:UPE/g:ExcludedUPE/g:ID/g:TIN[text() = current()/text()]">
                <value-of select="f:prefix('French specific errors', 'FilingInfo', 'CM60022', (
                    concat('FilingInfo DocRefId=', ancestor::g:FilingInfo/g:DocSpec/stf:DocRefId),
                    concat('FilingCE TIN=', .)
                ))"/> When FilingCE Role is GIR401 (UPE), the FilingCE TIN must match a TIN declared in OtherUPE/ID or ExcludedUPE/ID.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60023" errorType="Bloquante" ruleId="CM60023">
        <p class="rule">Etat ou territoire du déclarant erroné. La balise FillingInfo/ResCountryCode doit avoir pour valeur FR.</p>
        <p class="description">La valeur du « ResCountryCode » dans « FlIingCE » doit être « FR » GLOBEBody/FilingInfo/FilingCE/ResCountryCode</p>
        <rule context="g:GLOBEBody/g:FilingInfo/g:FilingCE/g:ResCountryCode">
            <assert test=". = 'FR'">
                <value-of select="f:prefix('French specific errors', 'FilingInfo', 'CM60023', (
                    concat('FilingInfo DocRefId=', ancestor::g:FilingInfo/g:DocSpec/stf:DocRefId),
                    concat('FilingCE ResCountryCode=', .)
                ))"/> The FilingCE ResCountryCode must be FR.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM70009" errorType="Informative" ruleId="CM70009">
        <p class="rule">Qualification invalide de l'EMU au regard de l'impôt complémentaire. Dans l'élément UPE, la valeur GloBEStatus ne peut pas être GIR305, GIR307, GIR308, GIR309, GIR312, GIR313, GIR314, GIR315, GIR317, ou GIR318.</p>
        <p class="description">Pour l'élément « UPE », les valeurs « GloBEStatus » suivantes ne sont pas admises : « GIR305 », « GIR307 », « GIR308 », « GIR309 », « GIR312 », « GIR313 », « GIR314 », « GIR315 », « GIR317 » ou « GIR318 » GLOBEBody/GeneralSection/CorporateStructure/UPE/ExcludedUPE/ID/GloBEStatus GLOBEBody/GeneralSection/CorporateStructure/UPE/OtherUPE/ID/GloBEStatus</p>
        <rule context="g:CorporateStructure/g:UPE/g:OtherUPE/g:ID/g:GloBEStatus
                     | g:CorporateStructure/g:UPE/g:ExcludedUPE/g:ID/g:GloBEStatus">
            <report test=". = 'GIR305' or . = 'GIR307' or . = 'GIR308'
                       or . = 'GIR309' or . = 'GIR312' or . = 'GIR313'
                       or . = 'GIR314' or . = 'GIR315'
                       or . = 'GIR317' or . = 'GIR318'">
                <value-of select="f:prefix('French specific informations', 'CorporateStructure', 'CM70009', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('UPE=', local-name(parent::*/parent::*)),
                    concat('TIN=', ../g:TIN),
                    concat('GloBEStatus=', .)
                ))"/> UPE GloBEStatus should not be GIR305, GIR307, GIR308, GIR309, GIR312, GIR313, GIR314, GIR315, GIR317 or GIR318.
            </report>
        </rule>
    </pattern>

    <pattern id="rule-CM70010" errorType="Informative" ruleId="CM70010">
        <p class="rule">Code pays de l'EMU incorrect. Une seule balise ResCountryCode, contenant un code pays au format ISO 3166-1 Alpha 2 standard, autorisée au sein de l'élément OtherUPE/ID.</p>
        <p class="description">Une seule balise ResCountryCode est autorisée au sein de l'élément « OtherUPE/ID » GLOBEBody/GeneralSection/CorporateStructure/UPE/OtherUPE/ID/ResCountryCode</p>
        <rule context="g:CorporateStructure/g:UPE/g:OtherUPE/g:ID">
            <report test="count(g:ResCountryCode) &gt; 1">
                <value-of select="f:prefix('French specific informations', 'CorporateStructure', 'CM70010', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('OtherUPE TIN=', g:TIN),
                    concat('ResCountryCode count=', count(g:ResCountryCode))
                ))"/> Only one ResCountryCode is allowed within OtherUPE/ID.
            </report>
        </rule>
    </pattern>

    <pattern id="rule-CM70011" errorType="Informative" ruleId="CM70011">
        <p class="rule">Code pays d'une entité constitutive incorrect. Une seule balise ResCountryCode, contenant un code pays au format ISO 3166-1 Alpha 2 standard, est autorisée au sein de l'élément CE/ID.</p>
        <p class="description">Une seule balise ResCountryCode est autorisée au sein de l'élément « CE/ID » GLOBEBody/GeneralSection/CorporateStructure/CE/ID/ResCountryCode</p>
        <rule context="g:CorporateStructure/g:CE/g:ID">
            <report test="count(g:ResCountryCode) &gt; 1">
                <value-of select="f:prefix('French specific informations', 'CorporateStructure', 'CM70011', (
                    concat('GeneralSection DocRefId=', ancestor::g:GeneralSection/g:DocSpec/stf:DocRefId),
                    concat('CE TIN=', g:TIN),
                    concat('ResCountryCode count=', count(g:ResCountryCode))
                ))"/> Only one ResCountryCode is allowed within CE/ID.
            </report>
        </rule>
    </pattern>

    <pattern id="rule-CM70036" errorType="Bloquante" ruleId="CM70036">
        <p class="rule">Plusieurs balises Subgroup détectées pour un même bloc. La balise Subgroup ne peut pas être répétée dans un même bloc Summary. S'il y a d'un sous-groupe par Etat ou territoire, il faut répéter l'ensemble du bloc Summary et pas uniquement la balise Subgroup, car les autres éléments qui composent le bloc Summary doivent être différenciés par sous groupe.</p>
        <p class="description">L'élément « Subgroup » ne peut pas être répété dans un même élément « Summary » GLOBEBody/Summary/Jurisdiction/Subgroup</p>
        <rule context="g:Summary/g:Jurisdiction[count(g:Subgroup) &gt; 1]">
            <assert test="false()">
                <value-of select="f:prefix('French specific errors', 'Summary', 'CM70036', (
                    concat('Summary DocRefId=', ancestor::g:Summary/g:DocSpec/stf:DocRefId),
                    string(g:JurisdictionName),
                    concat('Subgroup count=', count(g:Subgroup))
                ))"/> Multiple Subgroup elements found for a Jurisdiction. The whole Summary block must be repeated for each Subgroup, not the Subgroup tag alone.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60024" errorType="Bloquante" ruleId="CM60024">
        <p class="rule">Si le bloc Summary contient l'une des balises SafeHarbour, ETRRange, SBIE, QDMTTut, GloBETut, alors l'élément JurWithTaxingRights est obligatoire.</p>
        <p class="description">Si le « Summary » contient l'un des éléments suivants : « SafeHarbour », « ETRRange », « SBIE », « QDMTTut », « GLoBETut », l'élément « JurWithTaxingRights » est obligatoire. GLOBEBody/Summary/JurWithTaxingRights</p>
        <rule context="g:Summary[g:SafeHarbour or g:ETRRange or g:SBIE or g:QDMTTut or g:GLoBETut]">
            <assert test="g:JurWithTaxingRights">
                <value-of select="f:prefix('French specific errors', 'Summary', 'CM60024', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When the Summary contains SafeHarbour, ETRRange, SBIE, QDMTTut or GLoBETut, JurWithTaxingRights must be provided.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM70042" errorType="Bloquante" ruleId="CM70042">
        <p class="rule">Données attendues en présence de droit à taxer. Dans la synthèse des informations, en l'absence de régime de protection, les balises ETRRange , SBIE, QDMTTut et GlobeTUT doivent être remplies.</p>
        <p class="description">Si l'élément « JurWithTaxingRights » est rempli et si l'élément « Safe Harbour » n'est pas rempli ou a pour valeur « GIR1206 », alors les éléments « GLoBETut », « ETRRange », « SBIE/NotApplicable », « SBIE/NoTut » et « QDMTTut » doivent être complétés. Summary/JurWithTaxingRights Summary/GloBETut Summary/SBIE/NotApplicable Summary/SBIE/NoTut Summary/SafeHarbour Summary/ETRRange Summary/QDMTTut</p>
        <rule context="g:Summary[g:JurWithTaxingRights and (not(g:SafeHarbour) or g:SafeHarbour = 'GIR1206')]">
            <assert test="g:GLoBETut">
                <value-of select="f:prefix('French specific errors', 'Summary', 'CM70042', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When JurWithTaxingRights is filled and either no SafeHarbour is applied or only GIR1206 (UTPR Safe Harbour) is applied, the Summary must contain GLoBETut.
            </assert>
            <assert test="g:ETRRange">
                <value-of select="f:prefix('French specific errors', 'Summary', 'CM70042', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When JurWithTaxingRights is filled and either no SafeHarbour is applied or only GIR1206 (UTPR Safe Harbour) is applied, the Summary must contain ETRRange.
            </assert>
            <assert test="g:SBIE/g:NotApplicable">
                <value-of select="f:prefix('French specific errors', 'Summary', 'CM70042', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When JurWithTaxingRights is filled and either no SafeHarbour is applied or only GIR1206 (UTPR Safe Harbour) is applied, the Summary must contain SBIE/NotApplicable.
            </assert>
            <assert test="g:SBIE/g:NoTut">
                <value-of select="f:prefix('French specific errors', 'Summary', 'CM70042', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When JurWithTaxingRights is filled and either no SafeHarbour is applied or only GIR1206 (UTPR Safe Harbour) is applied, the Summary must contain SBIE/NoTut.
            </assert>
            <assert test="g:QDMTTut">
                <value-of select="f:prefix('French specific errors', 'Summary', 'CM70042', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When JurWithTaxingRights is filled and either no SafeHarbour is applied or only GIR1206 (UTPR Safe Harbour) is applied, the Summary must contain QDMTTut.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM70043" errorType="Bloquante" ruleId="CM70043">
        <p class="rule">Données attendues en présence d'un régime de protection INCQ/QDMTT. Dans la synthèse des informations, en présence régime protection INCQ/QDMTT., les balises ETRRange , SBIE/NotApplicable , SBIE/NoTut et QDMTTTut doivent être complétées.</p>
        <p class="description">Si l'élément « JurWithTaxingRights » est rempli et si l'élément « Safe Harbour » a pour valeur « GIR1202 », alors les éléments « ETRRange », « SBIE/NotApplicable », « SBIE/NoTut » et « QDMTTut » doivent être complétés Summary/JurWithTaxingRights Summary/SafeHarbour Summary/GloBETut</p>
        <rule context="g:Summary[g:JurWithTaxingRights and g:SafeHarbour = 'GIR1202']">
            <assert test="g:ETRRange and g:QDMTTut
                       and g:SBIE/g:NotApplicable and g:SBIE/g:NoTut">
                <value-of select="f:prefix('French specific errors', 'Summary', 'CM70043', (
                    concat('Summary DocRefId=', g:DocSpec/stf:DocRefId),
                    string(g:Jurisdiction/g:JurisdictionName)
                ))"/> When JurWithTaxingRights is filled and SafeHarbour is GIR1202 (QDMTT Safe Harbour), the Summary must contain ETRRange, SBIE/NotApplicable, SBIE/NoTut and QDMTTut.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM70044" errorType="Bloquante" ruleId="CM70044">
        <p class="rule">Bloc ETRstatus sans ETRException OU ETRComputation. Chaque bloc ETRstatus doit obligatoirement contenir le calcul du taux effectif d'imposition (ETRcomputation) ou le régime de protection ou exclusion applicable (ETRException).</p>
        <p class="description">Chaque élément répétable « ETRstatus » doit contenir au moins l'un des éléments suivants : « ETRException » ou « ETRComputation ». JurisdictionSection/GLOBETax/ETR/ETRStatus</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus">
            <assert test="g:ETRException or g:ETRComputation">
                <value-of select="f:prefix('French specific errors', 'JurisdictionSection', 'CM70044', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction)
                ))"/> Each ETRStatus must contain at least one ETRException or ETRComputation.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60025" errorType="Bloquante" ruleId="CM60025">
        <p class="rule">Montant du TEI incorrect. La valeur du taux effectif d'imposition (balise ETRRate) doit être égale à la somme des montants corrigés des impôts couverts (contenu dans la balise AdjustedCoveredTax/Total) divisé par le montant du résultat qualifié net (contenu dans la balise NetGlobeIncome/Total). Ce contrôle ne s'applique pas si la valeur de NetGlobeIncome est de 0 ou négative.</p>
        <p class="description">La valeur de « ETRRate » doit être égale au calcul suivant : « AdjustedCoveredTax/Total » divisé par « NetGlobeIncome/Total ». Ce contrôle ne s'applique pas si la valeur de « NetGlobeIncome » est de 0 ou négative. Marge de X=1 % prévue sur le résultat final uniquement. Si la balise "AdjustedCoveredTax/Total" n'est pas renseignée, sa valeur pour le calcul est réputée avec une valeur égale à 0. JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/OverallComputation/ETRRate JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/OverallComputation/NetGlobeIncome/Total JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/OverallComputation/AdjustedCoveredTax/Total</p>
        <rule context="g:OverallComputation[g:ETRRate]">
            <assert test="
                number(g:NetGlobeIncome/g:Total) &lt;= 0
                or f:percentagesWithin1pct(number(g:ETRRate),
                                           f:n(g:AdjustedCoveredTax/g:Total) div number(g:NetGlobeIncome/g:Total))
            ">
                <value-of select="f:prefix('French specific errors', 'JurisdictionSection - OverallComputation', 'CM60025', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction)
                ))"/> ETRRate must equal AdjustedCoveredTax/Total divided by NetGlobeIncome/Total, within 1 % margin.
                (ETRRate = <value-of select="g:ETRRate"/>,
                 AdjustedCoveredTax/Total = <value-of select="g:AdjustedCoveredTax/g:Total"/>,
                 NetGlobeIncome/Total = <value-of select="g:NetGlobeIncome/g:Total"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM70062" errorType="Bloquante" ruleId="CM70062">
        <p class="rule">Montant corrigé des impôts couverts négatif. La réduction des impôts couverts par le solde restant de montant négatif d'impôts couverts reporté en avant (GIR2720) ne peut pas réduire en-dessous de zéro le montant corrigé des impôts couverts (AdjustedCoveredTax/Total).</p>
        <p class="description">Lorsqu'un élément« AdjustedCoveredTax/AdjustmentItem » a pour valeur « GIR2720 », alors la valeur de « AdjustedCoveredTax/Total » ne peut pas être négative. JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/OverallComputation/AdjustedCoveredTax/Adjustments/AdjustmentItem JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/OverallComputation/AdjustedCoveredTax/Total</p>
        <rule context="g:OverallComputation/g:AdjustedCoveredTax[g:Adjustments/g:AdjustmentItem = 'GIR2720']">
            <assert test="number(g:Total) &gt;= 0">
                <value-of select="f:prefix('French specific errors', 'JurisdictionSection - AdjustedCoveredTax', 'CM70062', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction)
                ))"/> When AdjustmentItem GIR2720 is present, AdjustedCoveredTax/Total must not be negative. (Total = <value-of select="g:Total"/>)
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60026" errorType="Bloquante" ruleId="CM60026">
        <p class="rule">Montant d'impôt complémentaire erroné. Le montant de l'impôt complémentaire (balise TopUpTax) doit être égal à : (TopUpTaxPercentage * ExcessProfits) + (somme des balises NONArt4.1.5/AdditionalTopUpTax + Art4.1.5/AdditionalTopUpTax) – QDMTT/Amount</p>
        <p class="description">La valeur de « TopUpTax » doit être égale au calcul suivant : ( « TopUpTaxPercentage » * « ExcessProfits ») + (Somme « NONArt4.1.5/AdditionalTopUpTax » ) + « Art4.1.5/AdditionalTopUpTax » - « QDMTT/Amount ». Marge de X=1 % prévue sur le résultat final uniquement. Attention, la balise AdditionalTopUpTax est optionnelle, donc s'il n'y a pas d'AdditionalTopUpTax, le calcul sera : (TopUpTaxPercentage * ExcessProfits) + 0 – QDMTT/Amount. Attention : tous les éléments qui ne sont pas fournis sont traités comme si leur valeur était 0. JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/OverallComputation/TopUpTax JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/OverallComputation/TopUpTaxPercentage JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/OverallComputation/ExcessProfits JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/OverallComputation/AdditionalTopUpTax JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/OverallComputation/QDMTT/Amount</p>
        <rule context="g:JurisdictionSection/g:GLoBETax/g:ETR/g:ETRStatus/g:ETRComputation/g:OverallComputation/g:TopUpTax">
            <let name="expected" value="
                f:n(../g:TopUpTaxPercentage) * f:n(../g:ExcessProfits)
                + f:dsum(../g:AdditionalTopUpTax/g:NONArt4.1.5/g:AdditionalTopUpTax)
                + f:n(../g:AdditionalTopUpTax/g:Art4.1.5/g:AdditionalTopUpTax)
                - f:n(../g:QDMTT/g:Amount)
            "/>
            <assert test="f:integersWithin1pct(number(.), $expected)">
                <value-of select="f:prefix('French specific errors', 'JurisdictionSection - OverallComputation', 'CM60026', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction)
                ))"/> TopUpTax must equal (TopUpTaxPercentage × ExcessProfits) + Σ NONArt4.1.5/AdditionalTopUpTax + Art4.1.5/AdditionalTopUpTax − QDMTT/Amount, within 1 % margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60027" errorType="Bloquante" ruleId="CM60027">
        <p class="rule">Montant incorrect de l'impôt complémentaire dû au titre de la règle d'inclusion des revenus et attribué à une entité mère. Le montant de l'impôt complémentaire calculé au titre de la règle d'inclusion des revenus et attribué à une entité mère (balise IIR/ParentEntity/TopUpTax) doit être égal au montant de l'impôt calculé (balise IIR/ParentEntity/TopUpTaxShare) moins le montant de l'impôt attribuable à d'autres entités mères du groupe (balise IIROffSet).</p>
        <p class="description">La valeur de « IIR/ParentEntity/TopUpTax » doit être égale au calcul suivant : « TopUpTaxShare » - « IIROffSet ». Marge de X=1 % prévue sur le résultat final uniquement. JurisdictionSection/LowTaxJurisdiction/LTCE/IIR/ParentEntity/TopUpTax JurisdictionSection/LowTaxJurisdiction/LTCE/IIR/ParentEntity/TopUpTaxShare JurisdictionSection/LowTaxJurisdiction/LTCE/IIR/ParentEntity/IIROffset</p>
        <rule context="g:LowTaxJurisdiction/g:LTCE/g:IIR/g:ParentEntity[g:TopUpTaxShare and g:IIROffSet]">
            <assert test="f:integersWithin1pct(number(g:TopUpTax), number(g:TopUpTaxShare) - number(g:IIROffSet))">
                <value-of select="f:prefix('French specific errors', 'JurisdictionSection - IIR', 'CM60027', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction),
                    concat('LTCE TIN=', ancestor::g:LTCE/g:TIN)
                ))"/> ParentEntity TopUpTax must equal TopUpTaxShare − IIROffSet, within 1 % margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CM60028" errorType="Bloquante" ruleId="CM60028">
        <p class="rule">Erreur dans le résultat net comptable d'une entité. Le montant du résultat net comptable (balise .../CEComputation/AdjustedFANIL/Total) de l'entité dont l'identifiant est '.../CEComputation/TIN' doit être égal à .../CEComputation/AdjustedFANIL/FANIL + (somme des balises .../CEComputation/AdjustedFANIL/Adjustment/MainEntity PEandFTE/Additions) – (somme des balises .../CEComputation/AdjustedFANIL/Adjustment/MainEntity PEandFTE/Reductions)</p>
        <p class="description">La valeur de « AdjustedFANIL/Total » doit être égale au calcul suivant : « FANIL » + somme de toutes les valeurs « additions » contenues dans « MainEntityandPEand FTE » - somme de toutes les valeurs « reductions » contenues dans « MainEntityandPEand FTE ». Marge de X=1 % prévue sur le résultat final uniquement JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/CEComputation/AdjustedFANIL/Total JurisdictionSection/GLoBETax/ETR/ETRStatus/ETRComputation/CEComputation/AdjustedFANIL/FANIL JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/CEComputation/AdjustedFANIL/Adjustment/MainEntityPEandFTE/Additions JurisdictionSection/GLOBETax/ETR/ETRStatus/ETRComputation/CEComputation/AdjustedFANIL/Adjustment/MainEntityPEandFTE/Reductions JurisdictionSection/GLoBETax/ETR/ETRStatus/ETRComputation/CEComputation/TIN</p>
        <rule context="g:CEComputation/g:AdjustedFANIL/g:Total">
            <let name="expected" value="
                f:n(../g:FANIL)
                + f:dsum(../g:Adjustment/g:MainEntityPEandFTE/g:Additions)
                - f:dsum(../g:Adjustment/g:MainEntityPEandFTE/g:Reductions)
            "/>
            <assert test="f:integersWithin1pct(number(.), $expected)">
                <value-of select="f:prefix('French specific errors', 'JurisdictionSection - CEComputation/AdjustedFANIL', 'CM60028', (
                    concat('JurisdictionSection DocRefId=', ancestor::g:JurisdictionSection/g:DocSpec/stf:DocRefId),
                    string(ancestor::g:JurisdictionSection/g:Jurisdiction),
                    concat('CE TIN=', ancestor::g:CEComputation/g:TIN)
                ))"/> AdjustedFANIL/Total must equal FANIL + Σ MainEntityPEandFTE/Additions − Σ MainEntityPEandFTE/Reductions, within 1 % margin.
            </assert>
        </rule>
    </pattern>

    <pattern id="rule-CI60002" errorType="Bloquante" ruleId="CI60002" nonImplementable="true">
        <!-- Database of prior submissions (analogous to OECD 60002) -->
        <p class="rule">Doublon de MessageRefId : le MessageRefId ne doit pas être identique à un MessageRefId reçu dans un fichier précédent, et ne doit pas contenir de blanc</p>
        <p class="description">Ce contrôle vérifie que la valeur de la balise "MessageRefId" présente dans le bloc XML "GLOBE_OECD/MessageSpec" n'existe pas déjà en base de données DGFIP.</p>
    </pattern>

    <pattern id="rule-CI60007" errorType="Bloquante" ruleId="CI60007" nonImplementable="true">
        <!-- Database of prior DocRefIds (analogous to OECD 60007) -->
        <p class="rule">Doublon de DocRefId : la valeur de chaque DocRefID doit être unique, sauf pour une section FilingInfo dont le DocTypeIndic = OECD0</p>
        <p class="description">Ce contrôle vérifie que la valeur de la balise "DocRefId" n'existe pas déjà en base de données DGFIP sauf pour le bloc FilingInfo avec DocTypeIndic=OECD0</p>
    </pattern>

    <pattern id="rule-CI60008" errorType="Bloquante" ruleId="CI60008" nonImplementable="true">
        <!-- Lookup of existing DocRefIds -->
        <p class="rule">CorrDocRefID se référant à un DocRefID inconnu</p>
        <p class="description">Ce contrôle vérifie que la valeur de la balise "CorrDocRefId" existe bien déjà en base de données DGFIP dans 1 enregistrement référencé par "DocRefId"="CorrDocRefId".</p>
    </pattern>

    <pattern id="rule-CI60009" errorType="Bloquante" ruleId="CI60009" nonImplementable="true">
        <!-- Version tracking across submissions -->
        <p class="rule">CorrDocRefID se référant à un DocRefID déjà corrigé ou supprimé : Le CorrDocRefId doit se rapporter à la dernière instance active de l'enregistrement</p>
        <p class="description">Ce contrôle vérifie que la valeur de la balise "CorrDocRefId" existe bien déjà en base de données DGFIP dans 1 enregistrement actif référencé par "DocRefId"="CorrDocRefId".</p>
    </pattern>

    <pattern id="rule-CI60014" errorType="Bloquante" ruleId="CI60014" nonImplementable="true">
        <!-- Version state of prior FilingInfo -->
        <p class="rule">Renvoi de données sur un DocRefID inconnu</p>
        <p class="description">Ce contrôle vérifie que la valeur de la balise "DocRefId" présente dans le bloc XML "FilingInfo" existe bien déjà en base de données DGFIP lorsque DocTypeIndic=OECD0.</p>
    </pattern>

    <pattern id="rule-CI00006" errorType="Bloquante" ruleId="CI00006" nonImplementable="true">
        <!-- Active-flag tracking on prior records -->
        <p class="rule">Renvoi de données sur un DocRefId inactif</p>
        <p class="description">Ce contrôle vérifie que la valeur de la balise "DocRefId" présente dans le bloc XML "FilingInfo" avec DocTypeIndic=OECD0 existe bien déjà en base de données DGFIP et que l'enregistrement est bien actif.</p>
    </pattern>

    <pattern id="rule-CI60010" errorType="Bloquante" ruleId="CI60010" nonImplementable="true">
        <!-- Prior sub-section deletion history -->
        <p class="rule">Suppression du FillingInfo alors que les autres enregistrements ne sont pas supprimés</p>
        <p class="description">Ce contrôle vérifie si le bloc XML "FilingInfo" indique DocTypeIndic=OECD3 (suppression) alors tous les enregistrements liés à ce déclarant doivent être inactifs en base de données DGFIP.</p>
    </pattern>

    <pattern id="rule-CI60005" errorType="Bloquante" ruleId="CI60005" nonImplementable="true">
        <!-- Lookup of which sub-section the prior DocRefId belongs to -->
        <p class="rule">Incohérence entre le CorrDocRefld et le DocRefld modifié ou supprimé : l'enregistrement dont le DocTypeIndic est OEDC2 ou OECD3 doit corriger un enregistrement de même type.</p>
        <p class="description">Dans le cas des correctifs ou suppressions (DocTypeIndic=OECD2 ou OECD3), ce contrôle vérifie que le type de bloc associé au nouveau bloc ("DocRefId") est identique au type de bloc de l'ancien bloc corrigé/supprimé ("CorrDocRefId").</p>
    </pattern>

    <pattern id="rule-CI00009" errorType="Bloquante" ruleId="CI00009" nonImplementable="true">
        <!-- Comparison with stored prior FilingInfo -->
        <p class="rule">La section « FilingInfo » réémise (DocTypeIndic = OECD0), est incohérente avec la section FilingInfo de l'envoi initial.</p>
        <p class="description">Ce contrôle vérifie que pour toutes les balises du bloc XML FilingInfo, les valeurs sont identiques à celles stockées en base de données DGFIP pour "DocRefId" du bloc XML "FilingInfo" lorsque DocTypeIndic=OECD0.</p>
    </pattern>

    <pattern id="rule-CI00010" errorType="Bloquante" ruleId="CI00010" nonImplementable="true">
        <!-- Comparison with stored prior FilingInfo -->
        <p class="rule">Corrections non autorisées du déclarant : en cas de dépôt correctif de la section FilingInfo, les éléments caractérisant le déclarant (TIN, NameMNE, Start et End) doivent être identiques à ceux du dépôt initial. Les autres éléments de la section FilingInfo peuvent être corrigés.</p>
        <p class="description">Lors d'une correction du déclarant, les éléments caractérisant le déclarant doivent être identiques à ceux du dépôt initial. Tous les autres éléments du bloc FilingInfo peuvent être corrigés. GloBEBody/FilingInfo/DocSpec/DocTypeIndic GLOBE_OECD/GLOBEBody/FilingInfo/FilingCE/TIN GLOBE_OECD/GLOBEBody/FilingInfo/NameMNE GLOBE_OECD/GLOBEBody/FilingInfo/Period/Start GLOBE_OECD/GLOBEBody/FilingInfo/Period/End</p>
    </pattern>

    <pattern id="rule-CI00011" errorType="Bloquante" ruleId="CI00011" nonImplementable="true">
        <!-- Prior sub-section state -->
        <p class="rule">Suppression de l'élément GeneralSection sans suppression des enregistrements FilingInfo, Summary, JurisdictionSection et UTPRAttribution.</p>
        <p class="description">L'enregistrement « GeneralSection » ne peut pas être supprimé sans que tous les enregistrements « FilingInfo », « Summary », « JurisdictionSection » et « UTPRAttribution » ne soient également supprimés. GloBEBody/GeneralSection/DocSpec/DocTypeIndic</p>
    </pattern>

    <pattern id="rule-CI00012" errorType="Bloquante" ruleId="CI00012" nonImplementable="true">
        <!-- Requires the prior record's RecJurCode list -->
        <p class="rule">RecJurCode incohérent dans l'enregistrement correctif</p>
        <p class="description">Dans le cas d'un DocTypeIndic égal OECD2 ou OECD3, la liste des RecJurCode doit être identique à la liste des RecJurCode de l'enregistrement corrigé/supprimé. GloBEBody/GeneralSection/DocSpec/DocTypeIndic GloBEBody/Summary/DocSpec/DocTypeIndic GloBEBody/JurisdictionSection/DocSpec/DocTypeIndic GloBEBody/UTPRAttribution/DocSpec/DocTypeIndic GloBEBody/GeneralSection/RecJurCode GloBEBody/Summary/RecJurCode GloBEBody/JurisdictionSection/RecJurCode GloBEBody/UTPRAttribution/RecJurCode</p>
    </pattern>

</schema>
