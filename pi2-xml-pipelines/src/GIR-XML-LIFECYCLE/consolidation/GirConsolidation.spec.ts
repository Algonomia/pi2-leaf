import {describe, expect, it} from 'vitest';
import {evaluateXPath} from '@algonomia/xml-core/testing';
import {EGirConsolidationFailure, GirConsolidationError, consolidateGirs} from './GirConsolidation';

const named = (...xmls: string[]) => xmls.map((xml, index) => ({name: `gir-${index + 1}.xml`, xml}));

const _xpath = (xml: string, expression: string) => evaluateXPath(xml, expression) as Promise<unknown[]>;

const _textsOf = (xml: string, localName: string) => _xpath(xml, `//*[local-name() = '${localName}']/string()`);

const CONSOLIDATION_TIMESTAMP = new Date('2026-06-29T16:46:35.763Z');

type TMessage = {
    ref: string;
    timestamp: string;
    bodies: string[];
    indic?: string;
    header?: Partial<Record<'TransmittingCountry' | 'ReceivingCountry' | 'MessageType' | 'ReportingPeriod', string>>;
};

const record = (section: string, docType: string, docRefId: string, value: string, corrDocRefId?: string) =>
    `<${section}><Value>${value}</Value><DocSpec><stf:DocTypeIndic>${docType}</stf:DocTypeIndic><stf:DocRefId>${docRefId}</stf:DocRefId>`
    + `${corrDocRefId ? `<stf:CorrDocRefId>${corrDocRefId}</stf:CorrDocRefId>` : ''}</DocSpec></${section}>`;

const body = (...records: string[]) => `<GLOBEBody>${records.join('')}</GLOBEBody>`;

const oecdGir = ({ref, timestamp, bodies, indic = 'GIR101', header = {}}: TMessage) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" xmlns:stf="urn:oecd:ties:globestf:v5" version="1.0">
<MessageSpec>
<TransmittingCountry>${header.TransmittingCountry ?? 'FR'}</TransmittingCountry>
<ReceivingCountry>${header.ReceivingCountry ?? 'FR'}</ReceivingCountry>
<MessageType>${header.MessageType ?? 'GIR'}</MessageType>
<MessageRefId>${ref}</MessageRefId>
<MessageTypeIndic>${indic}</MessageTypeIndic>
<ReportingPeriod>${header.ReportingPeriod ?? '2024-12-31'}</ReportingPeriod>
<Timestamp>${timestamp}</Timestamp>
</MessageSpec>
${bodies.join('\n')}
</GLOBE_OECD>`;

const luGir = (message: TMessage) => `<eForm><guFile><eFormType>ACD_P2_GIR_XML</eFormType></guFile><Payload>${
    oecdGir(message).replace(/^<\?xml[^>]*\?>\n/, '').replace(/ xmlns(:stf)?="[^"]*"/g, '').replace(/stf:/g, '')
}</Payload></eForm>`;

const INITIAL: TMessage = {
    ref: 'FR2024FR1', timestamp: '2025-01-01T00:00:00Z',
    bodies: [body(
        record('FilingInfo', 'OECD1', 'FR2024-FI', 'filing'),
        record('GeneralSection', 'OECD1', 'FR2024-GS', 'general'),
        record('JurisdictionSection', 'OECD1', 'FR2024-JS1', 'jurisdiction 1'),
    )],
};

const CORRECTION: TMessage = {
    ref: 'FR2024FR2', timestamp: '2025-03-01T00:00:00Z', indic: 'GIR102',
    bodies: [body(
        record('FilingInfo', 'OECD0', 'FR2024-FI', 'filing'),
        record('GeneralSection', 'OECD2', 'FR2024-GS-v2', 'general v2', 'FR2024-GS'),
        record('Summary', 'OECD1', 'FR2024-SU1', 'summary 1'),
        record('JurisdictionSection', 'OECD1', 'FR2024-JS2', 'jurisdiction 2'),
    )],
};

const DELETION: TMessage = {
    ref: 'FR2024FR3', timestamp: '2025-06-01T00:00:00Z', indic: 'GIR102',
    bodies: [body(
        record('FilingInfo', 'OECD0', 'FR2024-FI', 'filing'),
        record('JurisdictionSection', 'OECD3', 'FR2024-JS1-DEL', 'jurisdiction 1', 'FR2024-JS1'),
    )],
};

async function _bodiesOf(xml: string): Promise<string[][]> {
    const bodies = await _xpath(xml, `//*[local-name() = 'GLOBEBody'] ! string-join(* ! normalize-space(local-name() || ' '
        || string-join(*[local-name() = 'DocSpec']/* ! string(), ' ') || ' ' || string(*[local-name() = 'Value'])), '|')`);
    return (bodies as string[]).map(body => body.split('|'));
}

function _consolidationFailureOf(action: () => unknown): {failure: EGirConsolidationFailure; message: string} | null {
    try {
        action();
        return null;
    } catch (error) {
        return error instanceof GirConsolidationError ? {failure: error.failure, message: error.message} : null;
    }
}

describe('consolidateGirs', () => {
    it('should_replay_adds_replacements_and_deletions_in_timestamp_order_whatever_the_input_order', async () => {
        const xml = consolidateGirs(named(oecdGir(DELETION), oecdGir(INITIAL), oecdGir(CORRECTION)));

        expect(await _bodiesOf(xml)).toEqual([[
            'FilingInfo OECD1 FR2024-FI filing',
            'GeneralSection OECD1 FR2024-GS-v2 general v2',
            'Summary OECD1 FR2024-SU1 summary 1',
            'JurisdictionSection OECD1 FR2024-JS2 jurisdiction 2',
        ]]);
    });

    it('should_write_a_GIR101_with_the_header_of_the_most_recent_GIR', async () => {
        const xml = consolidateGirs(named(oecdGir(INITIAL), oecdGir(CORRECTION)));

        expect(await _textsOf(xml, 'MessageTypeIndic')).toEqual(['GIR101']);
        expect(await _textsOf(xml, 'MessageRefId')).toEqual(['FR2024FR2']);
        expect(await _textsOf(xml, 'Timestamp')).toEqual(['2025-03-01T00:00:00Z']);
        expect(await _textsOf(xml, 'CorrDocRefId')).toEqual([]);
    });

    it('should_take_the_message_ref_id_and_timestamp_given_as_options', async () => {
        const xml = consolidateGirs(named(oecdGir(INITIAL)), {messageRefId: 'FR2024FRCONSO', timestamp: CONSOLIDATION_TIMESTAMP});

        expect(await _textsOf(xml, 'MessageRefId')).toEqual(['FR2024FRCONSO']);
        expect(await _textsOf(xml, 'Timestamp')).toEqual(['2026-06-29T16:46:35.763Z']);
    });

    it('should_keep_the_namespaces_and_prefixes_of_the_records', async () => {
        const xml = consolidateGirs(named(oecdGir(INITIAL), oecdGir(CORRECTION)));

        expect(await _xpath(xml, `every $n in //*[local-name() = 'DocRefId'] satisfies namespace-uri($n) = 'urn:oecd:ties:globestf:v5'`)).toEqual([true]);
        expect(await _xpath(xml, `every $n in //*[local-name() = 'GLOBEBody'] satisfies namespace-uri($n) = 'urn:oecd:ties:globe:v2'`)).toEqual([true]);
    });

    it('should_insert_added_records_in_xsd_order', async () => {
        const xml = consolidateGirs(named(oecdGir(INITIAL), oecdGir(CORRECTION)));

        expect((await _bodiesOf(xml))[0]!.map(line => line.split(' ')[0])).toEqual(['FilingInfo', 'GeneralSection', 'Summary', 'JurisdictionSection', 'JurisdictionSection']);
    });

    it('should_append_a_new_GLOBEBody_for_a_new_FilingInfo', async () => {
        const other: TMessage = {
            ref: 'FR2024FR9', timestamp: '2025-02-01T00:00:00Z',
            bodies: [body(record('FilingInfo', 'OECD1', 'FR2024-FI2', 'filing 2'))],
        };

        expect((await _bodiesOf(consolidateGirs(named(oecdGir(INITIAL), oecdGir(other))))).map(records => records[0])).toEqual([
            'FilingInfo OECD1 FR2024-FI filing',
            'FilingInfo OECD1 FR2024-FI2 filing 2',
        ]);
    });

    it('should_correct_a_FilingInfo_in_place', async () => {
        const correction: TMessage = {
            ref: 'FR2024FR2', timestamp: '2025-03-01T00:00:00Z', indic: 'GIR102',
            bodies: [body(record('FilingInfo', 'OECD2', 'FR2024-FI-v2', 'filing v2', 'FR2024-FI'))],
        };

        expect((await _bodiesOf(consolidateGirs(named(oecdGir(INITIAL), oecdGir(correction)))))[0]![0]).toBe('FilingInfo OECD1 FR2024-FI-v2 filing v2');
    });

    it('should_drop_a_GLOBEBody_whose_FilingInfo_and_records_are_all_deleted', async () => {
        const other: TMessage = {
            ref: 'FR2024FR9', timestamp: '2025-02-01T00:00:00Z',
            bodies: [body(record('FilingInfo', 'OECD1', 'FR2024-FI2', 'filing 2'), record('Summary', 'OECD1', 'FR2024-SU2', 'summary 2'))],
        };
        const deletion: TMessage = {
            ref: 'FR2024FR10', timestamp: '2025-04-01T00:00:00Z', indic: 'GIR102',
            bodies: [body(record('FilingInfo', 'OECD3', 'FR2024-FI2-DEL', '', 'FR2024-FI2'), record('Summary', 'OECD3', 'FR2024-SU2-DEL', '', 'FR2024-SU2'))],
        };

        expect(await _bodiesOf(consolidateGirs(named(oecdGir(INITIAL), oecdGir(other), oecdGir(deletion))))).toHaveLength(1);
    });

    it('should_keep_only_the_header_when_every_record_is_deleted', async () => {
        const everythingDeleted: TMessage = {...CORRECTION, bodies: [body(
            record('FilingInfo', 'OECD3', 'FR2024-D1', '', 'FR2024-FI'), record('GeneralSection', 'OECD3', 'FR2024-D2', '', 'FR2024-GS'), record('JurisdictionSection', 'OECD3', 'FR2024-D3', '', 'FR2024-JS1'))]};

        const consolidation = consolidateGirs(named(oecdGir(INITIAL), oecdGir(everythingDeleted)));

        expect(await _bodiesOf(consolidation)).toHaveLength(0);
        expect(await evaluateXPath(consolidation, `string(//*[local-name() = 'MessageTypeIndic'])`)).toEqual(['GIR101']);
    });

    it('should_only_read_oecd_declarations_national_formats_going_through_their_toOecd', async () => {
        expect(_consolidationFailureOf(() => consolidateGirs(named(luGir(INITIAL))))?.failure).toBe(EGirConsolidationFailure.NotOecd);
    });

    it.each([
        ['no input', () => consolidateGirs([]), EGirConsolidationFailure.NoInput],
        ['malformed xml', () => consolidateGirs(named('<GLOBE_OECD>')), EGirConsolidationFailure.UnreadableXml],
        ['a DOCTYPE', () => consolidateGirs(named(`<!DOCTYPE x>${oecdGir(INITIAL).replace(/^<\?xml[^>]*\?>/, '')}`)), EGirConsolidationFailure.UnreadableXml],
        ['another root', () => consolidateGirs(named('<eForm/>')), EGirConsolidationFailure.MissingGlobe],
        ['no namespace', () => consolidateGirs(named('<GLOBE_OECD/>')), EGirConsolidationFailure.NotOecd],
        ['no MessageSpec', () => consolidateGirs(named('<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2"/>')), EGirConsolidationFailure.MissingMessageSpec],
        ['an invalid timestamp', () => consolidateGirs(named(oecdGir({...INITIAL, timestamp: 'yesterday'}))), EGirConsolidationFailure.InvalidTimestamp],
        ['an LU envelope among OECD GIRs', () => consolidateGirs(named(oecdGir(INITIAL), luGir(CORRECTION))), EGirConsolidationFailure.NotOecd],
        ['another reporting period', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir({...CORRECTION, header: {ReportingPeriod: '2025-12-31'}}))), EGirConsolidationFailure.HeaderMismatch],
        ['another transmitting country', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir({...CORRECTION, header: {TransmittingCountry: 'DE'}}))), EGirConsolidationFailure.HeaderMismatch],
        ['the same message twice', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir({...INITIAL, timestamp: '2025-02-01T00:00:00Z'}))), EGirConsolidationFailure.DuplicateMessage],
        ['test data', () => consolidateGirs(named(oecdGir(INITIAL).replace('OECD1', 'OECD11'))), EGirConsolidationFailure.TestData],
        ['an unknown DocTypeIndic', () => consolidateGirs(named(oecdGir(INITIAL).replace('OECD1', 'OECD7'))), EGirConsolidationFailure.UnknownDocType],
        ['the same file twice', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir(INITIAL))), EGirConsolidationFailure.DuplicateMessage],
        ['a record added twice in one message', () => consolidateGirs(named(oecdGir({...INITIAL, bodies: [body(
            record('FilingInfo', 'OECD1', 'FR2024-FI', ''), record('Summary', 'OECD1', 'FR2024-SU1', ''), record('Summary', 'OECD1', 'FR2024-SU1', ''))]}))), EGirConsolidationFailure.DuplicateDocRefId],
        ['a record added again by a later message', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir({...CORRECTION, bodies: [body(
            record('FilingInfo', 'OECD0', 'FR2024-FI', ''), record('JurisdictionSection', 'OECD1', 'FR2024-JS1', 'jurisdiction 1'))]}))), EGirConsolidationFailure.DuplicateDocRefId],
        ['a record added again after its deletion', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir(DELETION), oecdGir({...DELETION, ref: 'FR2024FR4', timestamp: '2025-07-01T00:00:00Z', bodies: [body(
            record('FilingInfo', 'OECD0', 'FR2024-FI', ''), record('JurisdictionSection', 'OECD1', 'FR2024-JS1', 'jurisdiction 1'))]}))), EGirConsolidationFailure.DuplicateDocRefId],
        ['an add reusing a DocRefId', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir({...CORRECTION, bodies: [body(record('FilingInfo', 'OECD0', 'FR2024-FI', ''), record('Summary', 'OECD1', 'FR2024-GS', ''))]}))), EGirConsolidationFailure.DuplicateDocRefId],
        ['a correction of an unknown record', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir({...CORRECTION, bodies: [body(record('GeneralSection', 'OECD2', 'FR2024-X', '', 'FR2024-NOPE'))]}))), EGirConsolidationFailure.UnknownCorrDocRefId],
        ['a deletion of an unknown record', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir({...CORRECTION, bodies: [body(record('Summary', 'OECD3', 'FR2024-X', '', 'FR2024-NOPE'))]}))), EGirConsolidationFailure.UnknownCorrDocRefId],
        ['a correction of a record already corrected', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir(CORRECTION), oecdGir({...DELETION, bodies: [body(record('GeneralSection', 'OECD2', 'FR2024-GS-v3', '', 'FR2024-GS'))]}))), EGirConsolidationFailure.UnknownCorrDocRefId],
        ['a correction without CorrDocRefId', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir({...CORRECTION, bodies: [body(record('GeneralSection', 'OECD2', 'FR2024-X', ''))]}))), EGirConsolidationFailure.MissingCorrDocRefId],
        ['a correction of another section', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir({...CORRECTION, bodies: [body(record('Summary', 'OECD2', 'FR2024-X', '', 'FR2024-GS'))]}))), EGirConsolidationFailure.SectionMismatch],
        ['a FilingInfo deleted with records left', () => consolidateGirs(named(oecdGir(INITIAL), oecdGir({...CORRECTION, bodies: [body(record('FilingInfo', 'OECD3', 'FR2024-X', '', 'FR2024-FI'))]}))), EGirConsolidationFailure.OrphanRecords],
        ['an ambiguous GLOBEBody', () => consolidateGirs(named(oecdGir({...INITIAL, bodies: [...INITIAL.bodies, body(record('FilingInfo', 'OECD1', 'FR2024-FI2', ''))]}),
            oecdGir({...CORRECTION, bodies: [body(record('Summary', 'OECD1', 'FR2024-SU9', ''))]}))), EGirConsolidationFailure.AmbiguousBody],
        ['a blank MessageRefId option', () => consolidateGirs(named(oecdGir(INITIAL)), {messageRefId: ' '}), EGirConsolidationFailure.InvalidOption],
    ])('should_fail_with_a_message_on_%s', (_, action, failure) => {
        const result = _consolidationFailureOf(action);

        expect(result?.failure).toBe(failure);
        expect(result?.message.length).toBeGreaterThan(failure.length + 3);
    });

    it('should_name_the_file_and_the_record_in_its_failure_message', async () => {
        const result = _consolidationFailureOf(() => consolidateGirs([
            {name: 'initial.xml', xml: oecdGir(INITIAL)},
            {name: 'fix.xml', xml: oecdGir({...CORRECTION, bodies: [body(record('GeneralSection', 'OECD2', 'FR2024-X', '', 'FR2024-NOPE'))]})},
        ]));

        expect(result?.message).toContain('fix.xml');
        expect(result?.message).toContain('FR2024-NOPE');
    });
});
