import {XsdValidator, decompressB64ToString, type NamedXSD} from "@algonomia/xml-core";
import schema from "./assets/qdmtt_declaration_v1.0.3.xsd";
import isoDep from "./assets/isoqdmtttypes_v1.xsd";

export class BelgianQDMTTValidator {
    private static _xsd?: NamedXSD;

    static get xsd(): NamedXSD {
        return (this._xsd ??= {
            xsd: {fileName: 'qdmtt_declaration_v1.0.3.xsd', contents: decompressB64ToString(schema)},
            deps: [
                {fileName: 'isoqdmtttypes_v1.xsd', contents: decompressB64ToString(isoDep)},
            ],
        });
    }

    static run(xml: string) {
        return XsdValidator.validate(xml, this.xsd);
    }
}
