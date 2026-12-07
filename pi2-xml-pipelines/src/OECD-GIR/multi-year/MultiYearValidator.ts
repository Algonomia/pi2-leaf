import {SchematronValidator, SchematronSource, decompressB64ToJson, type RuleInfo} from "@algonomia/xml-core";
import _sef from "./assets/schematron.sef.json";
import _catalog from "./assets/schematron.rules.json";

export class MultiYearValidator {
    static run(xml: string) {
        return SchematronValidator.validate(xml, _source.schematron);
    }
}

export class MultiYearCatalog {
    static run() {
        return SchematronValidator.rulesCatalog(_source.schematron);
    }
}

// Pure: lets a consumer drop the assets this closes over when neither class above is imported.
const _source = /*#__PURE__*/ new SchematronSource(() => ({
    key: 'MULTI-YEAR-CHECK',
    sef: decompressB64ToJson(_sef),
    rules: decompressB64ToJson(_catalog) as unknown as ReadonlyArray<RuleInfo>,
}));
