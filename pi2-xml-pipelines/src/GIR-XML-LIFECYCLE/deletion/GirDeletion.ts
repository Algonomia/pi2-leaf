import {XsltTransformer, decompressB64ToJson} from "@algonomia/xml-core";
import sefBase64 from "./assets/gir-deletion.sef.json";
import {escapeXml, failureCodeOf} from "../common/GirRequestXml";

export enum EGirDeletionFailure {
    UnreadableXml = 'unreadableXml',
    InvalidXsd = 'invalidXsd',
    UnsupportedLayout = 'unsupportedLayout',
    TestData = 'testData',
    NotFullCreation = 'notFullCreation',
    MissingMessageSpec = 'missingMessageSpec',
    MissingMessageRefId = 'missingMessageRefId',
    MissingDocSpec = 'missingDocSpec',
    MissingDocRefId = 'missingDocRefId'
}

export class GirDeletionError extends Error {
    constructor(readonly failure: EGirDeletionFailure) {
        super(failure);
        this.name = 'GirDeletionError';
    }
}

export function toGirDeletion(xml: string, deletionTimestamp: Date): string {
    const girXml = `<t:Gir name="GIR">${escapeXml(xml)}</t:Gir>`;
    const request = `<t:Request xmlns:t="urn:algoreg:gir-tools:v1" timestamp="${deletionTimestamp.toISOString()}">${girXml}</t:Request>`;
    try {
        return XsltTransformer.transform(request, _deletionSef());
    } catch (error) {
        throw _deletionError(error) ?? error;
    }
}

let _sef: Record<string, unknown> | undefined;

function _deletionSef(): Record<string, unknown> {
    return (_sef ??= decompressB64ToJson(sefBase64));
}

function _deletionError(error: unknown): GirDeletionError | undefined {
    const failure = failureCodeOf(error);
    return _isDeletionFailure(failure) ? new GirDeletionError(failure) : undefined;
}

function _isDeletionFailure(failure: string | undefined): failure is EGirDeletionFailure {
    return Object.values<string | undefined>(EGirDeletionFailure).includes(failure);
}
