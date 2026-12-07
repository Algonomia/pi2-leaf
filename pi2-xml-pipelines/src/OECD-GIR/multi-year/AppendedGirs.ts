import {XsltTransformer, decompressB64ToJson} from "@algonomia/xml-core";
import sefBase64 from "./assets/appended-girs.sef.json";
import {escapeXml} from "../../GIR-XML-LIFECYCLE/common/GirRequestXml";

export function appendGirs(girs: ReadonlyArray<string>): string {
    const girsXml = girs.map(_girXml).join('');
    const request = `<t:Request xmlns:t="urn:algoreg:gir-tools:v1">${girsXml}</t:Request>`;
    return XsltTransformer.transform(request, _appendedGirsSef());
}

function _girXml(gir: string): string {
    return `<t:Gir>${escapeXml(gir)}</t:Gir>`;
}

let _sef: Record<string, unknown> | undefined;

function _appendedGirsSef(): Record<string, unknown> {
    return (_sef ??= decompressB64ToJson(sefBase64));
}
