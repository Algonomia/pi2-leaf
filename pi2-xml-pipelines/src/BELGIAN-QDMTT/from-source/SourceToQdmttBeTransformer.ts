import {XsltTransformer, decompressB64ToJson} from "@algonomia/xml-core";
import sefBase64 from "./assets/source-to-qdmtt-be.sef.json";

// Source XML (the flat <qdmtt_be> extract) to the Belgian Declaration_Pillar2.
export class SourceToQdmttBeTransformer {
    private static _sef?: Record<string, unknown>;

    private static get sef(): Record<string, unknown> {
        return (this._sef ??= decompressB64ToJson(sefBase64));
    }

    static run(xml: string): string {
        return XsltTransformer.transform(xml, this.sef);
    }
}
