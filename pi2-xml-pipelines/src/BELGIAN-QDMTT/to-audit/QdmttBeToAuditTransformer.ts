import {XsltTransformer, decompressB64ToJson} from "@algonomia/xml-core";
import sefBase64 from "./assets/qdmtt-be-to-audit.sef.json";

// Belgian Declaration_Pillar2 to its audit document (urn:algoreg:audit:v1).
export class QdmttBeToAuditTransformer {
    private static _sef?: Record<string, unknown>;

    private static get sef(): Record<string, unknown> {
        return (this._sef ??= decompressB64ToJson(sefBase64));
    }

    static run(xml: string): string {
        return XsltTransformer.transform(xml, this.sef);
    }
}
