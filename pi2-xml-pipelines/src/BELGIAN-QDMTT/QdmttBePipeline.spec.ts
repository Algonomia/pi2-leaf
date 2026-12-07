import {describe, expect, it} from 'vitest';

import {QdmttBePipeline} from './QdmttBePipeline';
import {QdmttBeRulesCatalog} from './rules/QdmttBeRulesValidator';

// A Belgian domestic top-up tax return is a Declaration_Pillar2 document
// (urn:oecd:ties:qdmtt:v1) validated against the QDMTT declaration XSD v1.0.3 plus the business
// rules of the AJ 2024 and AJ 2025 explanatory notes (QB001-QB096).
//
// The defaults below describe a fiscal year closing on 31 December 2024 (assessment year 2025) and
// one Belgian subgroup with a 10% domestic top-up tax rate:
// net qualifying income 1 000 000, adjusted covered domestic taxes 100 000, substance-based
// exclusion 200 000, so excess profits are 800 000 and the top-up tax is 5% of 800 000 = 40 000.
const qdmttXml = (opts: {
    messageRefId?: string;
    pillar2Id?: string;
    mneStartFiscalYear?: string;
    mneEndFiscalYear?: string;
    cfs?: string;
    upe?: string;
    ownership?: string;
    excludedEntitiesBe?: string;
    entitiesBeSubGroup?: string;
    typeSubgroup?: string;
    idSubgroup?: string;
    safeHarbours?: string;
    elections?: string;
    calculationRate?: string;
    calculationAmount?: string;
    calculationDetail?: string;
    computationSubgroups?: string;
    netGlobeIncome?: string;
    adjustedCoveredTax?: string;
    art19MinusBewht?: string;
    adjustedCoveredTaxQdmtt?: string;
    etrQdmtt?: string;
    topUpTaxPercentage?: string;
    substanceExclusion?: string;
    excessProfits?: string;
    additionalTopUpTax?: string;
    qdmttSubGroup?: string;
    qdmttSubGroupEuro?: string;
    prepaymentPerQuarter?: string;
    grossInsufPrepayIncr?: string;
    netInsufPrepayIncr?: string;
    totalQdmttSubGroups?: string;
} = {}) => {
    const pillar2Id = opts.pillar2Id ?? '0123456789';
    const mneStartFiscalYear = opts.mneStartFiscalYear ?? '2024-01-01';
    const mneEndFiscalYear = opts.mneEndFiscalYear ?? '2024-12-31';
    // QB095 reads the 4-digit segment of the MessageRefId as the reporting fiscal year, i.e. the year
    // of MessageSpec/ReportingPeriod, which the fixture keeps equal to the end of the fiscal year.
    const messageRefId = opts.messageRefId ?? `${pillar2Id}-${mneEndFiscalYear.slice(0, 4)}-202606151200`;
    const idSubgroup = opts.idSubgroup ?? '0100000009';
    const typeSubgroup = opts.typeSubgroup ?? 'GIR1601';

    const netGlobeIncome = opts.netGlobeIncome ?? '1000000.00';
    const adjustedCoveredTax = opts.adjustedCoveredTax ?? '120000.00';
    const art19MinusBewht = opts.art19MinusBewht ?? '20000.00';
    const adjustedCoveredTaxQdmtt = opts.adjustedCoveredTaxQdmtt ?? '100000.00';
    const etrQdmtt = opts.etrQdmtt ?? '0.100000';
    const topUpTaxPercentage = opts.topUpTaxPercentage ?? '0.050000';
    const substanceExclusion = opts.substanceExclusion ?? '200000.00';
    const excessProfits = opts.excessProfits ?? '800000.00';
    const additionalTopUpTax = opts.additionalTopUpTax ?? '0.00';
    const qdmttSubGroup = opts.qdmttSubGroup ?? '40000.00';
    const qdmttSubGroupEuro = opts.qdmttSubGroupEuro ?? '40000.00';

    const prepaymentPerQuarter = opts.prepaymentPerQuarter ?? '10000.00';
    const grossInsufPrepayIncr = opts.grossInsufPrepayIncr ?? '2000.00';
    const netInsufPrepayIncr = opts.netInsufPrepayIncr ?? '0.00';
    const totalQdmttSubGroups = opts.totalQdmttSubGroups ?? qdmttSubGroupEuro;

    const totalPrepayments = (Number(prepaymentPerQuarter) * 4).toFixed(2);
    const totalInclIncrease = (Number(totalQdmttSubGroups) + Number(netInsufPrepayIncr)).toFixed(2);
    const finalPayable = (Number(totalInclIncrease) - Number(totalPrepayments)).toFixed(2);

    const cfs = opts.cfs ?? `
            <CfsCurrencyEuro>
                <CfsCurrency>EUR</CfsCurrency>
            </CfsCurrencyEuro>`;

    const upe = opts.upe ?? `
            <Jurisdiction>BE</Jurisdiction>
            <Name>Alpha Group NV</Name>
            <Tin>0100000009</Tin>
            <GlobeStatus>GIR301</GlobeStatus>`;

    const ownership = opts.ownership ?? `
            <Ownership>
                <Type>GIR801</Type>
                <Tin>0100000009</Tin>
                <OwnershipInterest>1</OwnershipInterest>
            </Ownership>`;

    const entitiesBeSubGroup = opts.entitiesBeSubGroup ?? idSubgroup;
    const excludedEntitiesBe = opts.excludedEntitiesBe ?? '';

    const calculationRate = opts.calculationRate ?? `
                <CalculationQdmttRate>
                    <FANIL>1000000.00</FANIL>
                    <NetGlobeIncome>${netGlobeIncome}</NetGlobeIncome>
                    <IncomeTaxExpense>100000.00</IncomeTaxExpense>
                    <AdjustedCoveredTax>${adjustedCoveredTax}</AdjustedCoveredTax>
                    <Art19Paragraph1.3.4.5MinusBEWHT>${art19MinusBewht}</Art19Paragraph1.3.4.5MinusBEWHT>
                    <AdjustedCoveredTaxQdmtt>${adjustedCoveredTaxQdmtt}</AdjustedCoveredTaxQdmtt>
                    <EtrQdmtt>${etrQdmtt}</EtrQdmtt>
                </CalculationQdmttRate>`;

    const calculationAmount = opts.calculationAmount ?? `
                <CalculationQdmttAmount>
                    <TopUpTaxPercentageQdmtt>${topUpTaxPercentage}</TopUpTaxPercentageQdmtt>
                    <SubstanceExclusion>${substanceExclusion}</SubstanceExclusion>
                    <ExcessProfits>${excessProfits}</ExcessProfits>
                    <AdditionalTopUpTax>${additionalTopUpTax}</AdditionalTopUpTax>
                    <QdmttSubGroup>${qdmttSubGroup}</QdmttSubGroup>
                    <QdmttSubGroup_Euro>${qdmttSubGroupEuro}</QdmttSubGroup_Euro>
                </CalculationQdmttAmount>`;

    const calculationDetail = opts.calculationDetail ?? `
                <AdjustedCoveredTaxQdmttDetail>
                    <Art19Paragraph1>12000.00</Art19Paragraph1>
                    <Art19Paragraph3>4000.00</Art19Paragraph3>
                    <Art19Paragraph4>3000.00</Art19Paragraph4>
                    <Art19Paragraph5>2000.00</Art19Paragraph5>
                    <BeWithholdingTax>1000.00</BeWithholdingTax>
                </AdjustedCoveredTaxQdmttDetail>`;

    const computationSubgroups = opts.computationSubgroups ?? `
                <QdmttSubgroup>
                    <IdSubGroup>${idSubgroup}</IdSubGroup>
                    <QdmttSubGroup_Euro>${qdmttSubGroupEuro}</QdmttSubGroup_Euro>
                </QdmttSubgroup>`;

    return `<?xml version="1.0" encoding="UTF-8"?>
<Declaration_Pillar2 xmlns="urn:oecd:ties:qdmtt:v1">
    <MessageSpec>
        <MessageType>QDMTT</MessageType>
        <MessageRefId>${messageRefId}</MessageRefId>
        <MessageTypeIndic>QDMTT101</MessageTypeIndic>
        <ReportingPeriod>${mneEndFiscalYear}</ReportingPeriod>
        <Timestamp>2026-06-15T12:00:00</Timestamp>
    </MessageSpec>
    <QdmttBody>
        <Identification>
            <TaxLiableBeEntities>
                <TaxLiableBeEntitiesTin>0100000001</TaxLiableBeEntitiesTin>
                <TaxLiableBeEntitiesName>Alpha Belgium NV</TaxLiableBeEntitiesName>
                <TaxLiableBeEntitiesPermanentEstablishment>false</TaxLiableBeEntitiesPermanentEstablishment>
            </TaxLiableBeEntities>
            <EntityBe>
                <EntityBeName>Alpha Belgium NV</EntityBeName>
                <EntityBeTin>0100000001</EntityBeTin>
                <EntityBeAddress>
                    <Street>Wetstraat</Street>
                    <BuildingIdentifier>12</BuildingIdentifier>
                    <PostCode>1000</PostCode>
                    <City>Brussel</City>
                    <CountryCode>BE</CountryCode>
                </EntityBeAddress>
                <EntityBeBankInformation>
                    <BankInformationIban>BE68539007547034</BankInformationIban>
                    <BankInformationBic>GEBABEBB</BankInformationBic>
                </EntityBeBankInformation>
            </EntityBe>
            <MneGroup>
                <MneGroupName>Alpha Group</MneGroupName>
                <MnePillar2IdentificationNumber>${pillar2Id}</MnePillar2IdentificationNumber>
                <MneStartFiscalYear>${mneStartFiscalYear}</MneStartFiscalYear>
                <MneEndFiscalYear>${mneEndFiscalYear}</MneEndFiscalYear>
            </MneGroup>
            <CFS>${cfs}
            </CFS>
        </Identification>
        <GroupStructure>
            <Upe>${upe}
            </Upe>
            <EntitiesBe>
                <Jurisdiction>BE</Jurisdiction>
                <Name>Alpha Belgium NV</Name>
                <Tin>0100000001</Tin>
                <GlobeStatus>GIR301</GlobeStatus>
                <SubGroup>${entitiesBeSubGroup}</SubGroup>${ownership}
            </EntitiesBe>${excludedEntitiesBe}
        </GroupStructure>
        <SubGroup>
            <SubGroupIdentification>
                <JurisdictionSubGroup>BE</JurisdictionSubGroup>
                <TypeSubgroup>${typeSubgroup}</TypeSubgroup>
                <IdSubgroup>${idSubgroup}</IdSubgroup>
            </SubGroupIdentification>${opts.safeHarbours ?? ''}${opts.elections ?? ''}
            <Calculation>${calculationRate}${calculationAmount}${calculationDetail}
            </Calculation>
        </SubGroup>
        <Prepayments>
            <Pillar2Prepayments>
                <TinNumberPayingEntity>0100000001</TinNumberPayingEntity>
                <PrepaymentBankInformation>
                    <BankInformationIban>BE68539007547034</BankInformationIban>
                    <BankInformationBic>GEBABEBB</BankInformationBic>
                </PrepaymentBankInformation>
                <PrepaymentQ1>${prepaymentPerQuarter}</PrepaymentQ1>
                <PrepaymentQ2>${prepaymentPerQuarter}</PrepaymentQ2>
                <PrepaymentQ3>${prepaymentPerQuarter}</PrepaymentQ3>
                <PrepaymentQ4>${prepaymentPerQuarter}</PrepaymentQ4>
            </Pillar2Prepayments>
            <DecreaseApplicable>false</DecreaseApplicable>
        </Prepayments>
        <ComputationModule>
            <QdmttSubGroups>${computationSubgroups}
                <TotalQdmttSubGroups>${totalQdmttSubGroups}</TotalQdmttSubGroups>
            </QdmttSubGroups>
            <InsufficientPrepaymentIncrease>
                <GrossInsufPrepayIncr>${grossInsufPrepayIncr}</GrossInsufPrepayIncr>
                <Pillar2PrepaymentQ1>
                    <BaseAmount>${prepaymentPerQuarter}</BaseAmount>
                    <CalculatedAmount>900.00</CalculatedAmount>
                </Pillar2PrepaymentQ1>
                <Pillar2PrepaymentQ2>
                    <BaseAmount>${prepaymentPerQuarter}</BaseAmount>
                    <CalculatedAmount>800.00</CalculatedAmount>
                </Pillar2PrepaymentQ2>
                <Pillar2PrepaymentQ3>
                    <BaseAmount>${prepaymentPerQuarter}</BaseAmount>
                    <CalculatedAmount>200.00</CalculatedAmount>
                </Pillar2PrepaymentQ3>
                <Pillar2PrepaymentQ4>
                    <BaseAmount>${prepaymentPerQuarter}</BaseAmount>
                    <CalculatedAmount>100.00</CalculatedAmount>
                </Pillar2PrepaymentQ4>
                <NetInsufPrepayIncr>${netInsufPrepayIncr}</NetInsufPrepayIncr>
            </InsufficientPrepaymentIncrease>
            <FinalQdmttComp>
                <TotalQdmttSubGroupsInclNetInsufPrepayIncr>${totalInclIncrease}</TotalQdmttSubGroupsInclNetInsufPrepayIncr>
                <TotalPillar2Prepayments>${totalPrepayments}</TotalPillar2Prepayments>
                <FinalQdmttPayableReceivable>${finalPayable}</FinalQdmttPayableReceivable>
            </FinalQdmttComp>
        </ComputationModule>
        <PointOfContact>
            <ContactFirstName>Jan</ContactFirstName>
            <ContactLastName>Peeters</ContactLastName>
            <ContactFunction>Tax Director</ContactFunction>
            <ContactAddress>
                <Street>Wetstraat</Street>
                <BuildingIdentifier>12</BuildingIdentifier>
                <PostCode>1000</PostCode>
                <City>Brussel</City>
                <CountryCode>BE</CountryCode>
            </ContactAddress>
            <ContactPhoneNumber>
                <CountryCode>32</CountryCode>
                <PhoneNumber>22334455</PhoneNumber>
            </ContactPhoneNumber>
            <ContactEmailAddress>jan.peeters@example.be</ContactEmailAddress>
        </PointOfContact>
    </QdmttBody>
</Declaration_Pillar2>`;
};

// Several fragments of the fixture appear twice (the bank details of section 1.2 and of section 6.1,
// the country code of the address of section 1.2 and of section 8.1), so this targets the second one.
const replaceLast = (xml: string, from: string, to: string): string => {
    const at = xml.lastIndexOf(from);
    return xml.slice(0, at) + to + xml.slice(at + from.length);
};

const xsdErrors = async (xml: string): Promise<string[]> => {
    const bag = await QdmttBePipeline.run(xml);
    return (bag['qdmtt-xsd'] as Array<{message: string}>).map(e => e.message);
};

const ruleErrors = async (xml: string): Promise<string[]> => {
    const bag = await QdmttBePipeline.run(xml);
    return (bag['qdmtt-rules'] as Array<{message: string}>).map(e => e.message);
};

describe('QdmttBePipeline — input guards', () => {
    it('should_reject_XML_with_DOCTYPE_declarations', async () => {
        await expect(
            QdmttBePipeline.run('<!DOCTYPE foo><root/>')
        ).rejects.toThrow(/DOCTYPE.*ENTITY.*ATTLIST.*not allowed/);
    });

    it('should_reject_oversized_input', async () => {
        const xml = '<r>' + 'x'.repeat(1024) + '</r>';
        await expect(
            QdmttBePipeline.run(xml, {maxMBInputSize: 1 / 1024})
        ).rejects.toThrow(/exceeds maximum allowed size/);
    });

    it('should_return_XSD_errors_for_a_document_that_is_not_a_QDMTT_declaration', async () => {
        expect((await xsdErrors('<?xml version="1.0" encoding="UTF-8"?><NotAValidQDMTTRoot/>')).length).toBeGreaterThan(0);
    });

    it('should_run_a_sanity_step_then_an_XSD_step_then_a_rules_step', async () => {
        const bag = await QdmttBePipeline.run(qdmttXml());
        expect(Object.keys(bag)).toEqual(['qdmtt-be', 'qdmtt-sanity', 'qdmtt-xsd', 'qdmtt-rules']);
    });

    it('should_report_no_sanity_violation_on_a_valid_declaration', async () => {
        const bag = await QdmttBePipeline.run(qdmttXml());
        expect(bag['qdmtt-sanity']).toEqual({violations: []});
    });

    it('should_report_a_forbidden_character_inside_a_data_value_as_a_sanity_violation', async () => {
        const bag = await QdmttBePipeline.run(qdmttXml({upe: `
            <Jurisdiction>BE</Jurisdiction>
            <Name>Alpha # Group NV</Name>
            <Tin>0100000009</Tin>
            <GlobeStatus>GIR301</GlobeStatus>`}));
        const codes = (bag['qdmtt-sanity'] as {violations: Array<{code: string}>}).violations.map(v => v.code);
        expect(codes).toEqual(['HASH']);
    });
});

describe('QdmttBePipeline — QDMTT declaration XSD v1.0.3', () => {
    it('should_accept_a_valid_v1_0_3_declaration', async () => {
        expect(await xsdErrors(qdmttXml())).toEqual([]);
    });

    it('should_reject_the_v0_8_1_spelling_of_EntityBeTin', async () => {
        const xml = qdmttXml().replace('<EntityBeTin>', '<EntityBeTIN>').replace('</EntityBeTin>', '</EntityBeTIN>');
        expect((await xsdErrors(xml)).length).toBeGreaterThan(0);
    });

    it('should_reject_the_v0_8_1_spelling_of_TinNumberPayingEntity', async () => {
        const xml = qdmttXml()
            .replace('<TinNumberPayingEntity>', '<TINNumberPayingEntity>')
            .replace('</TinNumberPayingEntity>', '</TINNumberPayingEntity>');
        expect((await xsdErrors(xml)).length).toBeGreaterThan(0);
    });

    it('should_accept_the_v1_0_3_element_TaxLiableBeEntitiesDisWithoutLiqTin', async () => {
        const xml = qdmttXml().replace(
            '</TaxLiableBeEntities>',
            '    <TaxLiableBeEntitiesDisWithoutLiqTin>0100000002</TaxLiableBeEntitiesDisWithoutLiqTin>\n            </TaxLiableBeEntities>'
        );
        expect(await xsdErrors(xml)).toEqual([]);
    });
});

describe('QdmttBePipeline — AJ 2025 business rules', () => {
    it('should_accept_a_valid_declaration_without_business_rule_errors', async () => {
        expect(await ruleErrors(qdmttXml())).toEqual([]);
    });

    it('should_reject_a_MessageRefId_that_does_not_open_with_the_Pillar_2_identification_number', async () => {
        const errors = await ruleErrors(qdmttXml({messageRefId: '9999999999-2025-202606151200'}));
        expect(errors.some(e => e.includes('[QB003]'))).toBe(true);
    });

    it('should_reject_a_filing_entity_that_is_not_listed_among_the_taxpayers', async () => {
        const xml = qdmttXml().replace('<EntityBeTin>0100000001</EntityBeTin>', '<EntityBeTin>0100000007</EntityBeTin>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB006]'))).toBe(true);
    });

    it('should_reject_an_exchange_rate_reported_for_a_euro_presentation_currency', async () => {
        const errors = await ruleErrors(qdmttXml({
            cfs: `
            <CfsCurrencyNotEuro>
                <CfsCurrency>EUR</CfsCurrency>
                <CfsExchangeRate>1.000000</CfsExchangeRate>
            </CfsCurrencyNotEuro>`,
        }));
        expect(errors.some(e => e.includes('[QB011]'))).toBe(true);
    });

    it('should_reject_ownership_interests_exceeding_100_percent_for_one_entity', async () => {
        const errors = await ruleErrors(qdmttXml({
            ownership: `
            <Ownership>
                <Type>GIR801</Type>
                <Tin>0100000009</Tin>
                <OwnershipInterest>1</OwnershipInterest>
            </Ownership>
            <Ownership>
                <Type>GIR805</Type>
                <Tin>NOTIN</Tin>
                <OwnershipInterest>0.5</OwnershipInterest>
            </Ownership>`,
        }));
        expect(errors.some(e => e.includes('[QB029]'))).toBe(true);
    });

    it('should_accept_a_bare_NOTIN_for_an_aggregated_excluded_entity_ownership_interest', async () => {
        const errors = await ruleErrors(qdmttXml({
            ownership: `
            <Ownership>
                <Type>GIR801</Type>
                <Tin>0100000009</Tin>
                <OwnershipInterest>0.9</OwnershipInterest>
            </Ownership>
            <Ownership>
                <Type>GIR805</Type>
                <Tin>NOTIN</Tin>
                <OwnershipInterest>0.1</OwnershipInterest>
            </Ownership>`,
        }));
        expect(errors).toEqual([]);
    });

    it('should_reject_a_sequence_numbered_NOTIN_for_an_aggregated_ownership_interest', async () => {
        const errors = await ruleErrors(qdmttXml({
            ownership: `
            <Ownership>
                <Type>GIR805</Type>
                <Tin>NOTIN1</Tin>
                <OwnershipInterest>1</OwnershipInterest>
            </Ownership>`,
        }));
        expect(errors.some(e => e.includes('[QB025]'))).toBe(true);
    });

    it('should_reject_a_subgroup_identifier_of_NOTIN_without_a_sequence_number', async () => {
        const errors = await ruleErrors(qdmttXml({idSubgroup: 'NOTIN'}));
        expect(errors.some(e => e.includes('[QB035]'))).toBe(true);
    });

    it('should_accept_a_subgroup_identifier_of_NOTIN1', async () => {
        const errors = await ruleErrors(qdmttXml({idSubgroup: 'NOTIN1'}));
        expect(errors).toEqual([]);
    });

    it('should_reject_a_group_entity_attached_to_an_undeclared_subgroup', async () => {
        const errors = await ruleErrors(qdmttXml({entitiesBeSubGroup: '0100000099'}));
        expect(errors.some(e => e.includes('[QB022]'))).toBe(true);
    });

    it('should_reject_elections_reported_under_a_transitional_country_by_country_safe_harbour', async () => {
        const errors = await ruleErrors(qdmttXml({
            typeSubgroup: 'GIR1607',
            safeHarbours: `
            <SafeHarbours>
                <JurisdictionExceptions>
                    <JurisdictionSafeHarbourElection>GIR1204</JurisdictionSafeHarbourElection>
                </JurisdictionExceptions>
            </SafeHarbours>`,
            elections: `
            <Elections>
                <JurisdictionalElections>
                    <JurisdictionAnnualElections>
                        <Art13Paragraph3>true</Art13Paragraph3>
                    </JurisdictionAnnualElections>
                </JurisdictionalElections>
            </Elections>`,
        }));
        expect(errors.some(e => e.includes('[QB042]'))).toBe(true);
    });

    it('should_reject_the_ordinary_subgroup_type_under_a_transitional_country_by_country_safe_harbour', async () => {
        const errors = await ruleErrors(qdmttXml({
            safeHarbours: `
            <SafeHarbours>
                <JurisdictionExceptions>
                    <JurisdictionSafeHarbourElection>GIR1204</JurisdictionSafeHarbourElection>
                </JurisdictionExceptions>
            </SafeHarbours>`,
        }));
        expect(errors.some(e => e.includes('[QB040]'))).toBe(true);
    });

    it('should_reject_a_completed_section_5_under_a_transitional_country_by_country_safe_harbour', async () => {
        const errors = await ruleErrors(qdmttXml({
            typeSubgroup: 'GIR1607',
            safeHarbours: `
            <SafeHarbours>
                <JurisdictionExceptions>
                    <JurisdictionSafeHarbourElection>GIR1204</JurisdictionSafeHarbourElection>
                </JurisdictionExceptions>
            </SafeHarbours>`,
        }));
        expect(errors.some(e => e.includes('[QB052]'))).toBe(true);
    });

    it('should_reject_a_rate_computation_completed_under_the_de_minimis_exclusion', async () => {
        const errors = await ruleErrors(qdmttXml({
            safeHarbours: `
            <SafeHarbours>
                <JurisdictionExceptions>
                    <DeMinimisElection>true</DeMinimisElection>
                </JurisdictionExceptions>
            </SafeHarbours>`,
        }));
        expect(errors.some(e => e.includes('[QB055]'))).toBe(true);
    });

    it('should_reject_a_top_up_tax_rate_reported_on_a_net_qualifying_loss', async () => {
        const errors = await ruleErrors(qdmttXml({netGlobeIncome: '-1000000.00'}));
        expect(errors.some(e => e.includes('[QB056]'))).toBe(true);
    });

    it('should_reject_adjusted_covered_domestic_taxes_that_are_not_the_difference_of_boxes_d_and_e', async () => {
        const errors = await ruleErrors(qdmttXml({adjustedCoveredTaxQdmtt: '90000.00'}));
        expect(errors.some(e => e.includes('[QB058]'))).toBe(true);
    });

    it('should_reject_a_domestic_top_up_tax_rate_that_is_not_the_ratio_of_boxes_f_and_b', async () => {
        const errors = await ruleErrors(qdmttXml({etrQdmtt: '0.200000'}));
        expect(errors.some(e => e.includes('[QB059]'))).toBe(true);
    });

    it('should_reject_a_top_up_tax_percentage_that_is_not_15_percent_minus_the_rate', async () => {
        const errors = await ruleErrors(qdmttXml({topUpTaxPercentage: '0.060000'}));
        expect(errors.some(e => e.includes('[QB061]'))).toBe(true);
    });

    it('should_reject_excess_profits_that_are_not_the_net_qualifying_income_minus_the_substance_exclusion', async () => {
        const errors = await ruleErrors(qdmttXml({excessProfits: '700000.00'}));
        expect(errors.some(e => e.includes('[QB062]'))).toBe(true);
    });

    it('should_reject_a_domestic_top_up_tax_that_is_not_the_percentage_times_the_excess_profits', async () => {
        const errors = await ruleErrors(qdmttXml({qdmttSubGroup: '39000.00'}));
        expect(errors.some(e => e.includes('[QB063]'))).toBe(true);
    });

    it('should_reject_a_euro_amount_that_ignores_the_exchange_rate', async () => {
        const errors = await ruleErrors(qdmttXml({
            cfs: `
            <CfsCurrencyNotEuro>
                <CfsCurrency>USD</CfsCurrency>
                <CfsExchangeRate>2.000000</CfsExchangeRate>
            </CfsCurrencyNotEuro>`,
        }));
        expect(errors.some(e => e.includes('[QB064]'))).toBe(true);
    });

    it('should_accept_a_euro_amount_converted_at_the_exchange_rate', async () => {
        const errors = await ruleErrors(qdmttXml({
            cfs: `
            <CfsCurrencyNotEuro>
                <CfsCurrency>USD</CfsCurrency>
                <CfsExchangeRate>2.000000</CfsExchangeRate>
            </CfsCurrencyNotEuro>`,
            qdmttSubGroupEuro: '20000.00',
            prepaymentPerQuarter: '5000.00',
        }));
        expect(errors).toEqual([]);
    });

    it('should_reject_a_detail_of_adjusted_covered_domestic_taxes_that_does_not_sum_to_box_5_4_f', async () => {
        const errors = await ruleErrors(qdmttXml({art19MinusBewht: '25000.00', adjustedCoveredTax: '125000.00'}));
        expect(errors.some(e => e.includes('[QB065]'))).toBe(true);
    });

    it('should_reject_a_paying_entity_reported_twice_in_section_6_1', async () => {
        const xml = qdmttXml().replace(
            '</Pillar2Prepayments>',
            `</Pillar2Prepayments>
            <Pillar2Prepayments>
                <TinNumberPayingEntity>0100000001</TinNumberPayingEntity>
                <PrepaymentBankInformation>
                    <BankInformationIban>BE68539007547034</BankInformationIban>
                    <BankInformationBic>GEBABEBB</BankInformationBic>
                </PrepaymentBankInformation>
            </Pillar2Prepayments>`
        );
        expect((await ruleErrors(xml)).some(e => e.includes('[QB071]'))).toBe(true);
    });

    it('should_reject_a_subgroup_amount_that_differs_from_box_5_3_1_f', async () => {
        const errors = await ruleErrors(qdmttXml({
            computationSubgroups: `
                <QdmttSubgroup>
                    <IdSubGroup>0100000009</IdSubGroup>
                    <QdmttSubGroup_Euro>30000.00</QdmttSubGroup_Euro>
                </QdmttSubgroup>`,
        }));
        expect(errors.some(e => e.includes('[QB075]'))).toBe(true);
    });

    it('should_reject_a_total_that_is_not_the_sum_of_the_subgroup_amounts', async () => {
        const errors = await ruleErrors(qdmttXml({totalQdmttSubGroups: '50000.00'}));
        expect(errors.some(e => e.includes('[QB076]'))).toBe(true);
    });

    it('should_reject_a_quarterly_base_amount_that_does_not_match_the_section_6_1_prepayments', async () => {
        const xml = qdmttXml().replace(
            '<PrepaymentQ1>10000.00</PrepaymentQ1>',
            '<PrepaymentQ1>7000.00</PrepaymentQ1>'
        );
        expect((await ruleErrors(xml)).some(e => e.includes('[QB078]'))).toBe(true);
    });

    it('should_reject_a_negative_increase_for_insufficient_prepayments', async () => {
        const errors = await ruleErrors(qdmttXml({netInsufPrepayIncr: '-500.00'}));
        expect(errors.some(e => e.includes('[QB080]'))).toBe(true);
    });
});

// Rules whose subject the QDMTT XSD also constrains, or whose boxes the schema collapses into a
// single element. They are asserted so that a divergence between the explanatory note and the schema
// is reported rather than silently absorbed by schema validation.
describe('QdmttBePipeline — rules restated on top of the XSD', () => {
    it('should_reject_a_MessageRefId_that_does_not_follow_the_documented_format', async () => {
        const errors = await ruleErrors(qdmttXml({messageRefId: '0123456789-2024-2026061512'}));
        expect(errors.some(e => e.includes('[QB001]'))).toBe(true);
    });

    it('should_reject_a_MessageTypeIndic_other_than_QDMTT101', async () => {
        const xml = qdmttXml().replace('<MessageTypeIndic>QDMTT101</MessageTypeIndic>', '<MessageTypeIndic>QDMTT102</MessageTypeIndic>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB002]'))).toBe(true);
    });

    it('should_reject_a_Belgian_tax_identification_number_that_is_not_10_digits', async () => {
        const xml = qdmttXml().replace(
            '</TaxLiableBeEntities>',
            '    <TaxLiableBeEntitiesDisWithoutLiqTin>ABC</TaxLiableBeEntitiesDisWithoutLiqTin>\n            </TaxLiableBeEntities>'
        );
        expect((await ruleErrors(xml)).some(e => e.includes('[QB004]'))).toBe(true);
    });

    it('should_reject_a_malformed_IBAN_in_box_1_2_13', async () => {
        const xml = qdmttXml().replace('<BankInformationIban>BE68539007547034</BankInformationIban>', '<BankInformationIban>NOT-AN-IBAN</BankInformationIban>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB007]'))).toBe(true);
    });

    it('should_reject_a_fiscal_year_starting_before_31_December_2023', async () => {
        const xml = qdmttXml().replace('<MneStartFiscalYear>2024-01-01</MneStartFiscalYear>', '<MneStartFiscalYear>2023-01-01</MneStartFiscalYear>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB009]'))).toBe(true);
    });

    it('should_reject_a_GloBE_status_of_the_ultimate_parent_entity_outside_its_narrower_list', async () => {
        const errors = await ruleErrors(qdmttXml({
            upe: `
            <Jurisdiction>BE</Jurisdiction>
            <Name>Alpha Group NV</Name>
            <Tin>0100000009</Tin>
            <GlobeStatus>GIR305</GlobeStatus>`,
        }));
        expect(errors.some(e => e.includes('[QB013]'))).toBe(true);
    });

    it('should_reject_an_excluded_entity_type_of_the_ultimate_parent_entity_outside_its_list', async () => {
        const errors = await ruleErrors(qdmttXml({
            upe: `
            <Jurisdiction>BE</Jurisdiction>
            <Name>Alpha Group NV</Name>
            <Tin>0100000009</Tin>
            <GlobeStatus>GIR316</GlobeStatus>
            <ExcludedEntity>GIR607</ExcludedEntity>`,
        }));
        expect(errors.some(e => e.includes('[QB014]'))).toBe(true);
    });

    it('should_reject_a_Belgian_group_entity_reported_under_another_jurisdiction', async () => {
        const xml = qdmttXml().replace(
            '<Jurisdiction>BE</Jurisdiction>\n                <Name>Alpha Belgium NV</Name>',
            '<Jurisdiction>LU</Jurisdiction>\n                <Name>Alpha Belgium NV</Name>'
        );
        expect((await ruleErrors(xml)).some(e => e.includes('[QB019]'))).toBe(true);
    });

    it('should_reject_a_GloBE_status_of_a_Belgian_group_entity_outside_GIR301_to_GIR315', async () => {
        const xml = qdmttXml().replace('<GlobeStatus>GIR301</GlobeStatus>\n                <SubGroup>', '<GlobeStatus>GIR316</GlobeStatus>\n                <SubGroup>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB020]'))).toBe(true);
    });

    it('should_reject_an_ownership_interest_carrying_two_owner_types', async () => {
        const errors = await ruleErrors(qdmttXml({
            ownership: `
                <Ownership>
                    <Type>GIR801</Type>
                    <Type>GIR802</Type>
                    <Tin>0100000009</Tin>
                    <OwnershipInterest>1</OwnershipInterest>
                </Ownership>`,
        }));
        expect(errors.some(e => e.includes('[QB024]'))).toBe(true);
    });

    it('should_reject_an_ownership_interest_carrying_more_than_four_decimals', async () => {
        const errors = await ruleErrors(qdmttXml({
            ownership: `
                <Ownership>
                    <Type>GIR801</Type>
                    <Tin>0100000009</Tin>
                    <OwnershipInterest>0.12345</OwnershipInterest>
                </Ownership>`,
        }));
        expect(errors.some(e => e.includes('[QB028]'))).toBe(true);
    });

    it('should_reject_an_excluded_entity_type_outside_GIR1001_to_GIR1008', async () => {
        const errors = await ruleErrors(qdmttXml({
            excludedEntitiesBe: `
            <ExcludedEntitiesBe>
                <Jurisdiction>BE</Jurisdiction>
                <Name>Alpha Foundation VZW</Name>
                <Tin>0100000005</Tin>
                <ExcludedEntityType>GIR1009</ExcludedEntityType>
            </ExcludedEntitiesBe>`,
        }));
        expect(errors.some(e => e.includes('[QB031]'))).toBe(true);
    });

    it('should_reject_a_main_entity_identifier_of_box_2_1_3_4_that_is_issued_by_Belgium', async () => {
        const errors = await ruleErrors(qdmttXml({
            excludedEntitiesBe: `
            <ExcludedEntitiesBe>
                <Jurisdiction>BE</Jurisdiction>
                <Name>Alpha Foundation VZW</Name>
                <Tin>0100000005</Tin>
                <TinMainEntityJurisdiction issuedBy="BE">0100000005</TinMainEntityJurisdiction>
                <ExcludedEntityType>GIR1001</ExcludedEntityType>
            </ExcludedEntitiesBe>`,
        }));
        expect(errors.some(e => e.includes('[QB032]'))).toBe(true);
    });

    it('should_reject_a_subgroup_jurisdiction_other_than_Belgium', async () => {
        const xml = qdmttXml().replace('<JurisdictionSubGroup>BE</JurisdictionSubGroup>', '<JurisdictionSubGroup>LU</JurisdictionSubGroup>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB033]'))).toBe(true);
    });

    it('should_reject_the_subgroup_type_GIR1606', async () => {
        const errors = await ruleErrors(qdmttXml({typeSubgroup: 'GIR1606'}));
        expect(errors.some(e => e.includes('[QB034]'))).toBe(true);
    });

    it('should_reject_two_safe_harbour_options_reported_for_one_subgroup', async () => {
        const errors = await ruleErrors(qdmttXml({
            typeSubgroup: 'GIR1607',
            safeHarbours: `
            <SafeHarbours>
                <JurisdictionExceptions>
                    <JurisdictionSafeHarbourElection>GIR1203</JurisdictionSafeHarbourElection>
                    <JurisdictionSafeHarbourElection>GIR1204</JurisdictionSafeHarbourElection>
                </JurisdictionExceptions>
            </SafeHarbours>`,
        }));
        expect(errors.some(e => e.includes('[QB038]'))).toBe(true);
    });

    it('should_reject_a_blank_subgroup_identifier_read_by_section_4_1', async () => {
        const errors = await ruleErrors(qdmttXml({idSubgroup: '   '}));
        expect(errors.some(e => e.includes('[QB041]'))).toBe(true);
    });

    it('should_reject_a_blank_subgroup_identifier_read_by_section_5_1', async () => {
        const errors = await ruleErrors(qdmttXml({idSubgroup: '   '}));
        expect(errors.some(e => e.includes('[QB051]'))).toBe(true);
    });

    it('should_reject_art_46_information_reported_without_the_entity_of_box_4_3_1', async () => {
        const errors = await ruleErrors(qdmttXml({
            elections: `
            <Elections>
                <EntityElections>
                    <Entity>   </Entity>
                    <EntityFiveYearElections>
                        <Art46>
                            <Status>true</Status>
                            <ElectionYear>2024-12-31</ElectionYear>
                            <InvestmentEntityTin>0100000004</InvestmentEntityTin>
                            <ActualDeemedDist>100.00</ActualDeemedDist>
                            <LocalCreditableTaxGross>10.00</LocalCreditableTaxGross>
                            <ShareOfUndistNetGlobeInc>1</ShareOfUndistNetGlobeInc>
                        </Art46>
                    </EntityFiveYearElections>
                </EntityElections>
            </Elections>`,
        }));
        expect(errors.some(e => e.includes('[QB046]'))).toBe(true);
    });

    it('should_reject_a_negative_substance_based_income_exclusion_under_a_GIR1205_safe_harbour', async () => {
        const errors = await ruleErrors(qdmttXml({
            typeSubgroup: 'GIR1607',
            safeHarbours: `
            <SafeHarbours>
                <JurisdictionExceptions>
                    <JurisdictionSafeHarbourElection>GIR1205</JurisdictionSafeHarbourElection>
                </JurisdictionExceptions>
            </SafeHarbours>`,
            calculationRate: '',
            calculationDetail: '',
            calculationAmount: `
                    <CalculationQdmttAmount>
                        <SubstanceExclusion>-1000.00</SubstanceExclusion>
                        <QdmttSubGroup>0.00</QdmttSubGroup>
                        <QdmttSubGroup_Euro>0.00</QdmttSubGroup_Euro>
                    </CalculationQdmttAmount>`,
            qdmttSubGroupEuro: '0.00',
            totalQdmttSubGroups: '0.00',
        }));
        expect(errors.some(e => e.includes('[QB054]'))).toBe(true);
    });

    it('should_reject_a_domestic_top_up_tax_rate_carrying_more_than_six_decimals', async () => {
        const errors = await ruleErrors(qdmttXml({etrQdmtt: '0.1000005'}));
        expect(errors.some(e => e.includes('[QB060]'))).toBe(true);
    });

    it('should_reject_a_completed_section_5_4_without_the_amount_of_box_5_2_1_e', async () => {
        const errors = await ruleErrors(qdmttXml({
            calculationRate: `
                    <CalculationQdmttRate>
                        <FANIL>1000000.00</FANIL>
                        <NetGlobeIncome>1000000.00</NetGlobeIncome>
                        <IncomeTaxExpense>100000.00</IncomeTaxExpense>
                        <AdjustedCoveredTax>120000.00</AdjustedCoveredTax>
                        <AdjustedCoveredTaxQdmtt>100000.00</AdjustedCoveredTaxQdmtt>
                        <EtrQdmtt>0.100000</EtrQdmtt>
                    </CalculationQdmttRate>`,
        }));
        expect(errors.some(e => e.includes('[QB066]'))).toBe(true);
    });

    it('should_reject_total_prepayments_that_do_not_reconcile_with_the_euro_amounts_of_section_6_1', async () => {
        const xml = qdmttXml().replace('<TotalPillar2Prepayments>40000.00</TotalPillar2Prepayments>', '<TotalPillar2Prepayments>30000.00</TotalPillar2Prepayments>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB068]'))).toBe(true);
    });

    it('should_reject_a_paying_entity_number_that_is_not_10_digits', async () => {
        const xml = qdmttXml().replace('<TinNumberPayingEntity>0100000001</TinNumberPayingEntity>', '<TinNumberPayingEntity>ABC</TinNumberPayingEntity>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB069]'))).toBe(true);
    });

    it('should_reject_a_malformed_bank_identification_code_in_box_6_1_1_b', async () => {
        const xml = replaceLast(qdmttXml(), '<BankInformationBic>GEBABEBB</BankInformationBic>', '<BankInformationBic>GEB</BankInformationBic>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB070]'))).toBe(true);
    });

    it('should_reject_two_totals_of_the_domestic_top_up_tax_of_all_subgroups', async () => {
        const xml = qdmttXml().replace(
            '<TotalQdmttSubGroups>40000.00</TotalQdmttSubGroups>',
            '<TotalQdmttSubGroups>40000.00</TotalQdmttSubGroups>\n                <TotalQdmttSubGroups>40000.00</TotalQdmttSubGroups>'
        );
        expect((await ruleErrors(xml)).some(e => e.includes('[QB077]'))).toBe(true);
    });

    it('should_reject_a_telephone_number_of_more_than_14_digits', async () => {
        const xml = qdmttXml().replace('<PhoneNumber>22334455</PhoneNumber>', '<PhoneNumber>223344556677889</PhoneNumber>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB084]'))).toBe(true);
    });

    it('should_reject_an_e_mail_address_without_an_at_sign', async () => {
        const xml = qdmttXml().replace('<ContactEmailAddress>jan.peeters@example.be</ContactEmailAddress>', '<ContactEmailAddress>jan.peeters.example.be</ContactEmailAddress>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB085]'))).toBe(true);
    });

    it('should_reject_a_country_code_of_the_contact_address_that_is_not_alpha_2', async () => {
        const xml = replaceLast(qdmttXml(), '<CountryCode>BE</CountryCode>', '<CountryCode>BEL</CountryCode>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB086]'))).toBe(true);
    });
});

// Rules of the note, of the return form and of the documented MessageRefId semantics.
describe('QdmttBePipeline — AJ 2025 business rules of the note, the return form and the MessageRefId', () => {
    it('should_reject_a_blank_group_name_in_box_1_3_1_1', async () => {
        const xml = qdmttXml().replace('<MneGroupName>Alpha Group</MneGroupName>', '<MneGroupName>   </MneGroupName>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB087]'))).toBe(true);
    });

    it('should_reject_an_exchange_rate_carrying_more_than_six_decimals', async () => {
        const errors = await ruleErrors(qdmttXml({
            cfs: `
            <CfsCurrencyNotEuro>
                <CfsCurrency>USD</CfsCurrency>
                <CfsExchangeRate>1.0000001</CfsExchangeRate>
            </CfsCurrencyNotEuro>`,
        }));
        expect(errors.some(e => e.includes('[QB088]'))).toBe(true);
    });

    it('should_reject_a_declaration_reporting_several_ultimate_parent_entities', async () => {
        const xml = qdmttXml().replace(
            '</Upe>',
            `</Upe>
            <Upe>
                <Jurisdiction>LU</Jurisdiction>
                <Name>Alpha Group Sarl</Name>
                <Tin>LU12345678</Tin>
                <GlobeStatus>GIR301</GlobeStatus>
            </Upe>`
        );
        expect((await ruleErrors(xml)).some(e => e.includes('[QB089]'))).toBe(true);
    });

    it('should_reject_an_art_4_paragraph_6_jurisdiction_equal_to_the_jurisdiction_of_the_ultimate_parent_entity', async () => {
        const errors = await ruleErrors(qdmttXml({
            upe: `
            <Jurisdiction>BE</Jurisdiction>
            <Name>Alpha Group NV</Name>
            <Tin>0100000009</Tin>
            <GlobeStatus>GIR301</GlobeStatus>
            <Art4Paragraph6Jurisdiction>BE</Art4Paragraph6Jurisdiction>`,
        }));
        expect(errors.some(e => e.includes('[QB090]'))).toBe(true);
    });

    it('should_reject_a_Belgian_group_entity_number_that_is_not_10_digits', async () => {
        const xml = qdmttXml().replace('<Tin>0100000001</Tin>', '<Tin>010000000</Tin>');
        expect((await ruleErrors(xml)).some(e => e.includes('[QB091]'))).toBe(true);
    });

    it('should_reject_a_minority_owned_subgroup_that_is_not_specified_through_its_identifier', async () => {
        const errors = await ruleErrors(qdmttXml({typeSubgroup: 'GIR1602', idSubgroup: '   '}));
        expect(errors.some(e => e.includes('[QB092]'))).toBe(true);
    });

    it('should_reject_a_MessageRefId_whose_year_segment_is_not_the_reporting_fiscal_year', async () => {
        const errors = await ruleErrors(qdmttXml({messageRefId: '0123456789-2025-202606151200'}));
        expect(errors.some(e => e.includes('[QB095]'))).toBe(true);
    });

    it('should_reject_a_MessageRefId_whose_last_segment_is_not_a_date_and_time', async () => {
        const errors = await ruleErrors(qdmttXml({messageRefId: '0123456789-2024-209913451200'}));
        expect(errors.some(e => e.includes('[QB096]'))).toBe(true);
    });
});

// Assessment year N covers the reporting fiscal years closed on 31 December N-1 or during N before
// 31 December. The rule set covers assessment years 2024 and 2025. Each entry is a fiscal year
// closing on the last day of the assessment year's window.
const SUPPORTED_ASSESSMENT_YEARS = [
    {assessmentYear: 2024, mneStartFiscalYear: '2023-12-31', mneEndFiscalYear: '2024-12-30'},
    {assessmentYear: 2025, mneStartFiscalYear: '2024-01-01', mneEndFiscalYear: '2025-12-30'},
] as const;

describe('QdmttBePipeline — assessment year derived from box 1.3.1.4', () => {
    it.each(SUPPORTED_ASSESSMENT_YEARS)(
        'should_accept_a_fiscal_year_closing_on_the_last_day_of_assessment_year_$assessmentYear',
        async ({mneStartFiscalYear, mneEndFiscalYear}) => {
            const xml = qdmttXml({mneStartFiscalYear, mneEndFiscalYear});
            expect(await xsdErrors(xml)).toEqual([]);
            expect(await ruleErrors(xml)).toEqual([]);
        },
    );

    it('should_reject_a_fiscal_year_closing_before_assessment_year_2024_as_unsupported', async () => {
        const errors = await ruleErrors(qdmttXml({mneStartFiscalYear: '2023-12-31', mneEndFiscalYear: '2023-12-30'}));
        expect(errors.some(e => e.includes('[QB010]') && e.includes('[AssessmentYear=2023]'))).toBe(true);
    });

    it('should_reject_a_fiscal_year_closing_on_31_December_2025_as_unsupported_assessment_year_2026', async () => {
        const errors = await ruleErrors(qdmttXml({mneEndFiscalYear: '2025-12-31'}));
        expect(errors.some(e => e.includes('[QB010]') && e.includes('[AssessmentYear=2026]'))).toBe(true);
    });
});

// A missing or malformed fiscal-year date is reported by the XSD: the rules skip it instead of aborting the whole report.
describe('QdmttBePipeline — fiscal-year dates the rules cannot read', () => {
    const FISCAL_YEAR_DATES = ['MneStartFiscalYear', 'MneEndFiscalYear'] as const;
    const withDate = (element: string, replacement: string) =>
        qdmttXml().replace(new RegExp(`<${element}>[^<]*</${element}>`), replacement);

    it.each(FISCAL_YEAR_DATES)('should_report_the_rules_without_QB009_or_QB010_when_%s_is_missing', async element => {
        const errors = await ruleErrors(withDate(element, ''));
        expect(errors.some(e => e.includes('[QB009]') || e.includes('[QB010]'))).toBe(false);
    });

    it.each(FISCAL_YEAR_DATES)('should_report_the_rules_without_QB009_or_QB010_when_%s_is_empty', async element => {
        const errors = await ruleErrors(withDate(element, `<${element}></${element}>`));
        expect(errors.some(e => e.includes('[QB009]') || e.includes('[QB010]'))).toBe(false);
    });

    it.each(FISCAL_YEAR_DATES)('should_report_the_rules_without_QB009_or_QB010_when_%s_is_not_a_date', async element => {
        const errors = await ruleErrors(withDate(element, `<${element}>not-a-date</${element}>`));
        expect(errors.some(e => e.includes('[QB009]') || e.includes('[QB010]'))).toBe(false);
    });
});

// Both explanatory notes forbid the permanent safe harbours for their own assessment year, in identical
// terms, including where the simplified computation of art. 62/2 is elected.
describe.each(SUPPORTED_ASSESSMENT_YEARS)('QdmttBePipeline — permanent safe harbours in assessment year $assessmentYear', ({mneStartFiscalYear, mneEndFiscalYear}) => {
    const safeHarbour = (code: string) => `
            <SafeHarbours>
                <JurisdictionExceptions>
                    <JurisdictionSafeHarbourElection>${code}</JurisdictionSafeHarbourElection>
                </JurisdictionExceptions>
            </SafeHarbours>`;

    it.each(['GIR1207', 'GIR1208', 'GIR1209'])('should_reject_the_permanent_safe_harbour_%s', async code => {
        const errors = await ruleErrors(qdmttXml({mneStartFiscalYear, mneEndFiscalYear, safeHarbours: safeHarbour(code)}));
        expect(errors.some(e => e.includes('[QB039]'))).toBe(true);
    });

    it('should_reject_a_permanent_safe_harbour_alongside_the_art_62_2_simplified_computation', async () => {
        const errors = await ruleErrors(qdmttXml({
            mneStartFiscalYear,
            mneEndFiscalYear,
            safeHarbours: safeHarbour('GIR1209'),
            elections: `
            <Elections>
                <EntityElections>
                    <Entity>0100000001</Entity>
                    <EntityAnnualElections>
                        <Art62Slash2>true</Art62Slash2>
                    </EntityAnnualElections>
                </EntityElections>
            </Elections>`,
        }));
        expect(errors.some(e => e.includes('[QB049]'))).toBe(true);
    });
});

// Both explanatory notes record that a material error made while developing the XSD schema makes it
// impossible to report a negative domestic top-up tax rate for their assessment year: box 5.2.1.g
// must carry 0, while box 5.3.1.a is still computed from the true negative rate.
describe.each(SUPPORTED_ASSESSMENT_YEARS)('QdmttBePipeline — negative domestic top-up tax rate carve-out in assessment year $assessmentYear', ({mneStartFiscalYear, mneEndFiscalYear}) => {
    // Adjusted covered domestic taxes of -50 000 on net qualifying income of 1 000 000 give a true
    // rate of -5%, so box 5.3.1.a is 15% - (-5%) = 20% and the top-up tax is 20% of 800 000.
    const negativeRate = (overrides: {etrQdmtt?: string; topUpTaxPercentage?: string} = {}) => qdmttXml({
        mneStartFiscalYear,
        mneEndFiscalYear,
        adjustedCoveredTax: '-30000.00',
        art19MinusBewht: '20000.00',
        adjustedCoveredTaxQdmtt: '-50000.00',
        etrQdmtt: overrides.etrQdmtt ?? '0.000000',
        topUpTaxPercentage: overrides.topUpTaxPercentage ?? '0.200000',
        qdmttSubGroup: '160000.00',
        qdmttSubGroupEuro: '160000.00',
    });

    it('should_accept_a_zero_rate_in_box_5_2_1_g_when_the_true_rate_is_negative', async () => {
        expect(await ruleErrors(negativeRate())).toEqual([]);
    });

    it('should_reject_a_top_up_tax_percentage_of_15_percent_when_the_true_rate_is_negative', async () => {
        const errors = await ruleErrors(negativeRate({topUpTaxPercentage: '0.150000'}));
        expect(errors.some(e => e.includes('[QB061]'))).toBe(true);
    });

    it('should_reject_a_non_zero_rate_in_box_5_2_1_g_when_the_true_rate_is_negative', async () => {
        const errors = await ruleErrors(negativeRate({etrQdmtt: '0.050000'}));
        expect(errors.some(e => e.includes('[QB059]'))).toBe(true);
    });
});

describe('QdmttBeRulesCatalog', () => {
    const catalog = QdmttBeRulesCatalog.run()['BELGIAN-QDMTT'];

    it('should_expose_every_rule_of_the_rule_set', () => {
        const expected = Array.from({length: 96}, (_, i) => `QB${String(i + 1).padStart(3, '0')}`);
        expect(catalog.map(r => r.ruleId)).toEqual(expected);
    });

    it('should_keep_the_documentation_only_patterns_in_the_catalog', () => {
        // QB050 (art. 15, § 6 election), QB093 (documentation of the art. 13, § 2 scope limitation) and
        // QB094 (signature) are the only rules whose subject has no element at all in the QDMTT schema.
        const documentationOnly = ['QB050', 'QB093', 'QB094'];
        const ids = catalog.map(r => r.ruleId);
        documentationOnly.forEach(id => expect(ids).toContain(id));
    });

    it('should_carry_a_rule_and_a_description_for_every_pattern', () => {
        expect(catalog.filter(r => r.rule === '' || r.description === '')).toEqual([]);
    });
});
