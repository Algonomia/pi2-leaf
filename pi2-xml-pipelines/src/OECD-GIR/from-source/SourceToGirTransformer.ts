import {XsltTransformer, decompressB64ToJson} from "@algonomia/xml-core";
import sefBase64 from "./assets/source-to-gir.sef.json";

// Source XML (the flat <gir> extract) to the GLOBE_OECD declaration, the same for every nation.
export class SourceToGirTransformer {
    private static _sef?: Record<string, unknown>;

    private static get sef(): Record<string, unknown> {
        return (this._sef ??= decompressB64ToJson(sefBase64));
    }

    static run(xml: string): string {
        return XsltTransformer.transform(xml, this.sef);
    }
}
