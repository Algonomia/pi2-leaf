import {XsltTransformer, decompressB64ToJson} from "@algonomia/xml-core";
import sefBase64 from "./assets/gir-consolidation.sef.json";
import {escapeXml, failureCodeOf} from "../common/GirRequestXml";
import type {TNamedGir} from "../common/NamedGir";

export enum EGirConsolidationFailure {
    NoInput = 'noInput',
    UnreadableXml = 'unreadableXml',
    MissingGlobe = 'missingGlobe',
    MissingMessageSpec = 'missingMessageSpec',
    InvalidTimestamp = 'invalidTimestamp',
    NotOecd = 'notOecd',
    HeaderMismatch = 'headerMismatch',
    DuplicateMessage = 'duplicateMessage',
    TestData = 'testData',
    UnknownDocType = 'unknownDocType',
    MissingDocRefId = 'missingDocRefId',
    MissingCorrDocRefId = 'missingCorrDocRefId',
    DuplicateDocRefId = 'duplicateDocRefId',
    UnknownCorrDocRefId = 'unknownCorrDocRefId',
    SectionMismatch = 'sectionMismatch',
    AmbiguousBody = 'ambiguousBody',
    OrphanRecords = 'orphanRecords',
    InvalidOption = 'invalidOption'
}

export class GirConsolidationError extends Error {
    constructor(readonly failure: EGirConsolidationFailure, message: string) {
        super(`[${failure}] ${message}`);
        this.name = 'GirConsolidationError';
    }
}

export type TGirConsolidationOptions = {
    /** Default: the most recent GIR's. */
    readonly messageRefId?: string;
    /** Default: the most recent GIR's. */
    readonly timestamp?: string | Date;
};

export function consolidateGirs(girs: ReadonlyArray<TNamedGir>, options: TGirConsolidationOptions = {}): string {
    const optionAttributes = _optionAttributes(options);
    const optionsXml = Object.entries(optionAttributes).map(_attributeXml).join('');
    const girsXml = girs.map(_girXml).join('');
    const request = `<t:Request xmlns:t="urn:algoreg:gir-tools:v1"${optionsXml}>${girsXml}</t:Request>`;
    try {
        return XsltTransformer.transform(request, _consolidationSef());
    } catch (error) {
        throw _consolidationError(error) ?? error;
    }
}

function _optionAttributes(options: TGirConsolidationOptions): Record<string, string> {
    const optionAttributes: Record<string, string> = {};
    if (options.messageRefId !== undefined) {
        optionAttributes['messageRefId'] = _validMessageRefId(options.messageRefId);
    }
    if (options.timestamp !== undefined) {
        optionAttributes['timestamp'] = _validTimestamp(options.timestamp);
    }
    return optionAttributes;
}

function _validMessageRefId(messageRefId: string): string {
    const trimmedMessageRefId = messageRefId.trim();
    if (!trimmedMessageRefId) {
        throw new GirConsolidationError(EGirConsolidationFailure.InvalidOption, 'The MessageRefId must not be blank.');
    }
    return trimmedMessageRefId;
}

function _validTimestamp(timestamp: string | Date): string {
    const date = new Date(timestamp);
    if (Number.isNaN(date.getTime())) {
        throw new GirConsolidationError(EGirConsolidationFailure.InvalidOption, `Invalid timestamp '${String(timestamp)}'.`);
    }
    return date.toISOString();
}

function _attributeXml([name, value]: [string, string]): string {
    return ` ${name}="${escapeXml(value)}"`;
}

function _girXml(gir: TNamedGir): string {
    return `<t:Gir name="${escapeXml(gir.name)}">${escapeXml(gir.xml)}</t:Gir>`;
}

let _sef: Record<string, unknown> | undefined;

function _consolidationSef(): Record<string, unknown> {
    return (_sef ??= decompressB64ToJson(sefBase64));
}

function _consolidationError(error: unknown): GirConsolidationError | undefined {
    const failure = failureCodeOf(error);
    return _isConsolidationFailure(failure) ? new GirConsolidationError(failure, (error as Error).message) : undefined;
}

function _isConsolidationFailure(failure: string | undefined): failure is EGirConsolidationFailure {
    return Object.values<string | undefined>(EGirConsolidationFailure).includes(failure);
}
