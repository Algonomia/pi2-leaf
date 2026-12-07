import {SchematronValidator, SchematronSource, decompressB64ToJson, type RuleInfo} from "@algonomia/xml-core";
import _sef from "./assets/schematron.sef.json";
import _catalog from "./assets/schematron.rules.json";

export class CoherenceValidator {
    static run(xml: string) {
        return SchematronValidator.validate(xml, _source.schematron);
    }
}

export class CoherenceCatalog {
    static run() {
        return SchematronValidator.rulesCatalog(_source.schematron);
    }
}

// Pure: lets a consumer drop the assets this closes over when neither class above is imported.
const _source = /*#__PURE__*/ new SchematronSource(() => ({
    key: 'COHERENCE-CHECK',
    sef: decompressB64ToJson(_sef),
    rules: decompressB64ToJson(_catalog) as unknown as ReadonlyArray<RuleInfo>,
}));
