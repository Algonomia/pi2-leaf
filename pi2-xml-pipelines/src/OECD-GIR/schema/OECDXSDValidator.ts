import {XsdValidator, decompressB64ToString, type NamedXSD} from "@algonomia/xml-core";
import schema from "./assets/GLOBEXML_v1.0.xsd";
import isoDep from "./assets/isoglobetypes_v1.1.xsd";
import oecdDep from "./assets/oecdglobetypes_v5.0.xsd";

export class OECDXSDValidator {
    private static _xsd?: NamedXSD;

    static get xsd(): NamedXSD {
        return (this._xsd ??= {
            xsd: {fileName: 'GLOBEXML_v1.0.xsd', contents: decompressB64ToString(schema)},
            deps: [
                {fileName: 'isoglobetypes_v1.1.xsd', contents: decompressB64ToString(isoDep)},
                {fileName: 'oecdglobetypes_v5.0.xsd', contents: decompressB64ToString(oecdDep)},
            ],
        });
    }

    static run(xml: string) {
        return XsdValidator.validate(xml, this.xsd);
    }
}
