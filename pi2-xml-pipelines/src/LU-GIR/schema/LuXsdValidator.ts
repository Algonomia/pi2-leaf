import {XsdValidator, decompressB64ToString, type NamedXSD} from "@algonomia/xml-core";
import schema from "./assets/ACD_P2_GIR.xsd";

export class LuXsdValidator {
    private static _xsd?: NamedXSD;

    static get xsd(): NamedXSD {
        return (this._xsd ??= {
            xsd: {fileName: 'ACD_P2_GIR.xsd', contents: decompressB64ToString(schema)},
            deps: [],
        });
    }

    static run(xml: string) {
        return XsdValidator.validate(xml, this.xsd);
    }
}
