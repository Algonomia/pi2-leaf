import {XsltTransformer, decompressB64ToJson} from "@algonomia/xml-core";
import sefBase64 from "./assets/reporting-period.sef.json";
import {escapeXml, failureCodeOf} from "../../GIR-XML-LIFECYCLE/common/GirRequestXml";
import type {TNamedGir} from "../../GIR-XML-LIFECYCLE/common/NamedGir";

export enum EGirReportingPeriodFailure {
    UnreadableXml = 'unreadableXml',
    NotOecd = 'notOecd',
    InvalidReportingPeriod = 'invalidReportingPeriod'
}

export class GirReportingPeriodError extends Error {
    constructor(readonly failure: EGirReportingPeriodFailure, message: string) {
        super(`[${failure}] ${message}`);
        this.name = 'GirReportingPeriodError';
    }
}

export function girReportingPeriodOf(gir: TNamedGir): string {
    const girXml = `<t:Gir name="${escapeXml(gir.name)}">${escapeXml(gir.xml)}</t:Gir>`;
    const request = `<t:Request xmlns:t="urn:algoreg:gir-tools:v1">${girXml}</t:Request>`;
    try {
        return XsltTransformer.transform(request, _reportingPeriodSef());
    } catch (error) {
        throw _reportingPeriodError(error) ?? error;
    }
}

let _sef: Record<string, unknown> | undefined;

function _reportingPeriodSef(): Record<string, unknown> {
    return (_sef ??= decompressB64ToJson(sefBase64));
}

function _reportingPeriodError(error: unknown): GirReportingPeriodError | undefined {
    const failure = failureCodeOf(error);
    return _isReportingPeriodFailure(failure) ? new GirReportingPeriodError(failure, (error as Error).message) : undefined;
}

function _isReportingPeriodFailure(failure: string | undefined): failure is EGirReportingPeriodFailure {
    return Object.values<string | undefined>(EGirReportingPeriodFailure).includes(failure);
}
