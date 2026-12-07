import {readFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {describe, expect, it} from 'vitest';
import {AuditXsdValidator} from '@algonomia/xml-core';
import {evaluateXPath} from '@algonomia/xml-core/testing';
import {GirToAuditTransformer} from './GirToAuditTransformer';

const AUDIT = {audit: 'urn:algoreg:audit:v1'};
const DATA_POINT_XPATH = '/GLOBE_OECD[1]/GLOBEBody[1]/GeneralSection[1]/AdditionalDataPoint';
const ROWS = "//audit:section[@id = '1.2.3']//audit:row";

const _girXml = (dataPoints: string) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" version="1.0">
    <GLOBEBody>
        <FilingInfo><NameMNE>Test MNE</NameMNE></FilingInfo>
        <GeneralSection>
            <RecJurCode>FR</RecJurCode>
            <CorporateStructure/>
            ${dataPoints}
        </GeneralSection>
    </GLOBEBody>
</GLOBE_OECD>`;

const _additionalData = (dataPoints: string) => {
    const audit = GirToAuditTransformer.run(_girXml(dataPoints));
    return (expression: string) => evaluateXPath(audit, expression, AUDIT);
};

describe('GirToAuditTransformer, additional data section', () => {
    it('should_render_one_row_per_data_point_labelled_by_description_with_typed_value', async () => {
        const query = _additionalData(`
            <AdditionalDataPoint><Description>Comment</Description><Text>Free text</Text></AdditionalDataPoint>
            <AdditionalDataPoint><Description>Headcount</Description><Amount>42</Amount></AdditionalDataPoint>
            <AdditionalDataPoint><Description>Rate</Description><Percentage>0.15</Percentage></AdditionalDataPoint>
            <AdditionalDataPoint><Description>Audited</Description><Boolean>true</Boolean></AdditionalDataPoint>`);

        expect(await query(`${ROWS}/@label/string()`)).toEqual(['Comment', 'Headcount', 'Rate', 'Audited']);
        expect(await query(`${ROWS}/audit:cell[1]/audit:value[1]/string()`)).toEqual(['Free text', '42', '0.15', 'true']);
        expect(await query(`${ROWS}/audit:cell[1]/audit:type[1]/*[1]/local-name()`)).toEqual(['string', 'decimal', 'decimal', 'boolean']);
    });

    it('should_link_each_row_and_cell_to_its_source_xml_element', async () => {
        const query = _additionalData(`
            <AdditionalDataPoint><Description>Comment</Description><Text>Free text</Text></AdditionalDataPoint>
            <AdditionalDataPoint><Description>Headcount</Description><Amount>42</Amount></AdditionalDataPoint>`);

        expect(await query(`${ROWS}/@source-xpath/string()`)).toEqual([`${DATA_POINT_XPATH}[1]`, `${DATA_POINT_XPATH}[2]`]);
        expect(await query(`${ROWS}/audit:cell[1]/@xpath/string()`)).toEqual([`${DATA_POINT_XPATH}[1]/Text[1]`, `${DATA_POINT_XPATH}[2]/Amount[1]`]);
    });

    it('should_omit_the_section_when_there_is_no_data_point', async () => {
        expect(await _additionalData('')(ROWS)).toEqual([]);
    });
});

describe('GirToAuditTransformer, type of subgroup', () => {
    const declaration = readFileSync(resolve(import.meta.dirname, 'declaration.test.xml'), 'utf-8');
    const query = (expression: string) => evaluateXPath(GirToAuditTransformer.run(declaration), expression, AUDIT);
    const allowedFor = (xpathSuffix: string) =>
        query(`(//audit:cell[ends-with(@xpath, '${xpathSuffix}')])[1]/audit:type/audit:enum/audit:allowed/@value/string()`);

    // The XSD types Summary/Jurisdiction/Subgroup/TypeofSubGroup as TypeofSubGroup_EnumType (GIR1101-GIR1106)
    // and ETR/SubGroup/TypeofSubGroup as ETRTypeofSubGroup_EnumType (GIR1601-GIR1609).
    it('should_offer_the_summary_subgroup_types_on_the_summary_cell', async () => {
        expect(await allowedFor('/Subgroup[1]/TypeofSubGroup[1]'))
            .toEqual(['GIR1101', 'GIR1102', 'GIR1103', 'GIR1104', 'GIR1105', 'GIR1106']);
    });

    it('should_offer_the_etr_subgroup_types_on_the_etr_cell', async () => {
        expect(await allowedFor('/SubGroup[1]/TypeofSubGroup[1]'))
            .toEqual(['GIR1601', 'GIR1602', 'GIR1603', 'GIR1604', 'GIR1605', 'GIR1606', 'GIR1607', 'GIR1608', 'GIR1609']);
    });
});

describe('GirToAuditTransformer, audit schema', () => {
    const declaration = readFileSync(resolve(import.meta.dirname, 'declaration.test.xml'), 'utf-8');

    // The stylesheet addresses some cells by an attribute step (an election's @name, a NONArt4.1.5
    // block's @block), which the audit schema does not allow. Any other violation fails; fixing the
    // stylesheet empties the list.
    it('should_project_an_audit_document_valid_against_the_audit_schema_but_for_its_attribute_step_cells', async () => {
        const errors = await AuditXsdValidator.run(GirToAuditTransformer.run(declaration));
        expect(errors.map(({message}) => /The value '([^']*)' is not accepted by the pattern/.exec(message)?.[1] ?? message))
            .toEqual(ATTRIBUTE_STEP_CELLS);
    });
});

const ATTRIBUTE_STEP_CELLS = [
    '/GLOBE_OECD[1]/GLOBEBody[1]/JurisdictionSection[1]/GLoBETax[1]/ETR[1]/Election[1]/Art3.2.6[1]/@name',
    '/GLOBE_OECD[1]/GLOBEBody[1]/JurisdictionSection[1]/GLoBETax[1]/ETR[1]/Election[1]/Art3.2.2[1]/@name',
    '/GLOBE_OECD[1]/GLOBEBody[1]/JurisdictionSection[1]/GLoBETax[1]/ETR[1]/ETRStatus[1]/ETRComputation[1]/CEComputation[1]/Elections[1]/Art1.5.3[1]/@name',
    '/GLOBE_OECD[1]/GLOBEBody[1]/JurisdictionSection[1]/GLoBETax[1]/ETR[1]/ETRStatus[1]/ETRComputation[1]/CEComputation[1]/Elections[1]/SimplCalculations[1]/@name',
    '/GLOBE_OECD[1]/GLOBEBody[1]/JurisdictionSection[1]/GLoBETax[1]/ETR[1]/ETRStatus[1]/ETRComputation[1]/CEComputation[1]/Elections[1]/Art6.3.4[1]/@name',
    '/GLOBE_OECD[1]/GLOBEBody[1]/JurisdictionSection[1]/GLoBETax[1]/ETR[1]/ETRStatus[1]/ETRComputation[1]/CEComputation[1]/Elections[1]/AggregatedReporting[1]/@name',
    '/GLOBE_OECD[1]/GLOBEBody[1]/JurisdictionSection[1]/GLoBETax[1]/ETR[1]/ETRStatus[1]/ETRComputation[1]/CEComputation[1]/Elections[1]/Art7.5[1]/@name',
    '/GLOBE_OECD[1]/GLOBEBody[1]/JurisdictionSection[1]/GLoBETax[1]/ETR[1]/ETRStatus[1]/ETRComputation[1]/CEComputation[1]/Elections[1]/Art7.6[1]/@name',
    '/GLOBE_OECD[1]/GLOBEBody[1]/JurisdictionSection[1]/GLoBETax[1]/ETR[1]/ETRStatus[1]/ETRComputation[1]/OverallComputation[1]/AdditionalTopUpTax[1]/NONArt4.1.5[1]/Previous[1]/@block',
    '/GLOBE_OECD[1]/GLOBEBody[1]/JurisdictionSection[1]/GLoBETax[1]/ETR[1]/ETRStatus[1]/ETRComputation[1]/OverallComputation[1]/AdditionalTopUpTax[1]/NONArt4.1.5[1]/Recalculated[1]/@block',
];
