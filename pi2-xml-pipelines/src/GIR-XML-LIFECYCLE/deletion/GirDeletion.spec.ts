import {describe, expect, it} from 'vitest';
import {evaluateXPath} from '@algonomia/xml-core/testing';
import {EGirDeletionFailure, GirDeletionError, toGirDeletion} from './GirDeletion';

const _xpath = (xml: string, expression: string) => evaluateXPath(xml, expression) as Promise<unknown[]>;

const _textsOf = (xml: string, localName: string) => _xpath(xml, `//*[local-name() = '${localName}']/string()`);

const DELETION_TIMESTAMP = new Date('2026-06-29T16:46:35.763Z');

const GIR = `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" xmlns:stf="urn:oecd:ties:globestf:v5" version="1.0">
    <MessageSpec>
        <TransmittingCountry>FR</TransmittingCountry>
        <MessageRefId>FR2024MSG1</MessageRefId>
        <MessageTypeIndic>GIR101</MessageTypeIndic>
        <ReportingPeriod>2024-12-31</ReportingPeriod>
        <Timestamp>2025-01-02T10:11:12Z</Timestamp>
    </MessageSpec>
    <GLOBEBody>
        <FilingInfo>
            <DocSpec>
                <stf:DocTypeIndic>OECD1</stf:DocTypeIndic>
                <stf:DocRefId>FR2024-FI</stf:DocRefId>
            </DocSpec>
        </FilingInfo>
        <GeneralSection>
            <DocSpec>
                <stf:DocTypeIndic>OECD1</stf:DocTypeIndic>
                <stf:DocRefId>FR2024-GS</stf:DocRefId>
            </DocSpec>
        </GeneralSection>
    </GLOBEBody>
</GLOBE_OECD>
`;

function _deletionFailureOf(action: () => unknown): EGirDeletionFailure | null {
    try {
        action();
        return null;
    } catch (error) {
        return error instanceof GirDeletionError ? error.failure : null;
    }
}

describe('toGirDeletion', () => {
    it('should_set_message_type_indic_to_GIR102', async () => {
        expect(await _textsOf(toGirDeletion(GIR, DELETION_TIMESTAMP), 'MessageTypeIndic')).toEqual(['GIR102']);
    });

    it('should_suffix_message_ref_id_with_the_DELETE_marker', async () => {
        expect(await _textsOf(toGirDeletion(GIR, DELETION_TIMESTAMP), 'MessageRefId')).toEqual(['FR2024MSG1DELETE']);
    });

    it('should_set_timestamp_to_the_deletion_timestamp_as_xsd_date_time', async () => {
        expect(await _textsOf(toGirDeletion(GIR, DELETION_TIMESTAMP), 'Timestamp')).toEqual(['2026-06-29T16:46:35.763Z']);
    });

    it('should_point_an_existing_corr_message_ref_id_at_the_original_message_ref_id', async () => {
        const gir = GIR.replace('<ReportingPeriod>', '<CorrMessageRefId>OLD</CorrMessageRefId>\n        <ReportingPeriod>');

        expect(await _textsOf(toGirDeletion(gir, DELETION_TIMESTAMP), 'CorrMessageRefId')).toEqual(['FR2024MSG1']);
    });

    it('should_not_add_a_corr_message_ref_id_when_absent', async () => {
        expect(await _textsOf(toGirDeletion(GIR, DELETION_TIMESTAMP), 'CorrMessageRefId')).toEqual([]);
    });

    it('should_turn_every_doc_spec_into_an_OECD3_deletion_of_its_current_doc_ref_id_in_xsd_order', async () => {
        const docSpecs = await _xpath(toGirDeletion(GIR, DELETION_TIMESTAMP), `//*[local-name() = 'DocSpec'] ! string-join(* ! (local-name() || '=' || string()), ' ')`);

        expect(docSpecs).toEqual([
            'DocTypeIndic=OECD3 DocRefId=FR2024-FIDELETE CorrDocRefId=FR2024-FI',
            'DocTypeIndic=OECD3 DocRefId=FR2024-GSDELETE CorrDocRefId=FR2024-GS',
        ]);
    });

    it('should_create_corr_doc_ref_id_in_the_namespace_and_prefix_of_its_doc_spec_siblings', async () => {
        expect(await _xpath(toGirDeletion(GIR, DELETION_TIMESTAMP), `(//*[local-name() = 'CorrDocRefId'])[1] ! (namespace-uri() || ' ' || prefix-from-QName(node-name()))`))
            .toEqual(['urn:oecd:ties:globestf:v5 stf']);
    });

    it('should_leave_a_reference_already_containing_the_marker_unchanged', async () => {
        const xml = toGirDeletion(GIR.replace('FR2024-GS', 'FR2024-GS-delete'), DELETION_TIMESTAMP);

        expect(await _textsOf(xml, 'DocRefId')).toEqual(['FR2024-FIDELETE', 'FR2024-GS-delete']);
    });

    it('should_convert_the_luxembourgish_submission_without_namespace', async () => {
        const gir = `<MyGuichet><Payload>${GIR.replace(/^<\?xml[^>]*\?>\n/, '').replace(/ xmlns(:stf)?="[^"]*"/g, '').replace(/stf:/g, '')}</Payload></MyGuichet>`;

        expect(await _textsOf(toGirDeletion(gir, DELETION_TIMESTAMP), 'CorrDocRefId')).toEqual(['FR2024-FI', 'FR2024-GS']);
    });

    it('should_reject_malformed_xml', async () => {
        expect(_deletionFailureOf(() => toGirDeletion('<GLOBE_OECD>', DELETION_TIMESTAMP))).toBe(EGirDeletionFailure.UnreadableXml);
    });

    it('should_reject_a_document_type_declaration', async () => {
        expect(_deletionFailureOf(() => toGirDeletion(`<!DOCTYPE GLOBE_OECD>${GIR.replace(/^<\?xml[^>]*\?>/, '')}`, DELETION_TIMESTAMP)))
            .toBe(EGirDeletionFailure.UnreadableXml);
    });

    it('should_reject_test_data', async () => {
        const gir = GIR.replace('<stf:DocTypeIndic>OECD1</stf:DocTypeIndic>', '<stf:DocTypeIndic>OECD11</stf:DocTypeIndic>');

        expect(_deletionFailureOf(() => toGirDeletion(gir, DELETION_TIMESTAMP))).toBe(EGirDeletionFailure.TestData);
    });

    it('should_reject_a_message_that_is_not_a_creation', async () => {
        expect(_deletionFailureOf(() => toGirDeletion(GIR.replace('GIR101', 'GIR102'), DELETION_TIMESTAMP))).toBe(EGirDeletionFailure.NotFullCreation);
    });

    it('should_reject_a_message_without_message_type_indic', async () => {
        const gir = GIR.replace('<MessageTypeIndic>GIR101</MessageTypeIndic>', '');

        expect(_deletionFailureOf(() => toGirDeletion(gir, DELETION_TIMESTAMP))).toBe(EGirDeletionFailure.NotFullCreation);
    });

    it('should_reject_a_record_that_is_not_new_data', async () => {
        const gir = GIR.replace('<stf:DocTypeIndic>OECD1</stf:DocTypeIndic>', '<stf:DocTypeIndic>OECD2</stf:DocTypeIndic>');

        expect(_deletionFailureOf(() => toGirDeletion(gir, DELETION_TIMESTAMP))).toBe(EGirDeletionFailure.NotFullCreation);
    });

    it('should_reject_a_file_without_message_spec', async () => {
        expect(_deletionFailureOf(() => toGirDeletion('<GLOBE_OECD/>', DELETION_TIMESTAMP))).toBe(EGirDeletionFailure.MissingMessageSpec);
    });

    it('should_reject_a_file_without_message_ref_id', async () => {
        expect(_deletionFailureOf(() => toGirDeletion(GIR.replace('FR2024MSG1', ' '), DELETION_TIMESTAMP))).toBe(EGirDeletionFailure.MissingMessageRefId);
    });

    it('should_reject_a_file_without_any_doc_spec', async () => {
        expect(_deletionFailureOf(() => toGirDeletion(GIR.replace(/<DocSpec>[\s\S]*?<\/DocSpec>/g, ''), DELETION_TIMESTAMP)))
            .toBe(EGirDeletionFailure.MissingDocSpec);
    });

    it('should_reject_a_doc_spec_without_doc_ref_id', async () => {
        expect(_deletionFailureOf(() => toGirDeletion(GIR.replace('<stf:DocRefId>FR2024-GS</stf:DocRefId>', ''), DELETION_TIMESTAMP)))
            .toBe(EGirDeletionFailure.MissingDocRefId);
    });
});

