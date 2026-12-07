import {XsltTransformer, decompressB64ToJson} from "@algonomia/xml-core";
import sefBase64 from "./assets/oecd-to-lu.sef.json";

// The LU submission format is a MyGuichet (ACD) envelope.
export class OecdToLuTransformer {
    private static _sef?: Record<string, unknown>;

    private static get sef(): Record<string, unknown> {
        return (this._sef ??= decompressB64ToJson(sefBase64));
    }

    static run(xml: string): string {
        return XsltTransformer.transform(xml, this.sef);
    }
}
