import {SchematronValidator, SchematronSource, decompressB64ToJson, type RuleInfo, type SchematronErrors} from "@algonomia/xml-core";
import _sef from "./assets/schematron.sef.json";
import _catalog from "./assets/schematron.rules.json";

// The first value of each list is the schematron's own default (the OECD reading of the rule).
const _PARAMETER_VALUES = {
    // How a calculated integer is compared with its reported value (60026, 60027, 60028, 700xx...).
    integerTolerance: ['rounded-operands', 'outward-integer-bounds'],
    // Whether 70105 requires exact equality or the same 1% tolerance as the other calculation rules.
    rule70105Comparison: ['exact', 'integer-tolerance'],
    // How 70114/70118/70122 judge the sign of an Amount: numerically, or by a leading '-' (0 vs -0).
    amountPairSign: ['numeric', 'lexical'],
    // Which MessageSpec element 60019 compares RecJurCode with for a local lodgement.
    rule60019Reference: ['transmitting-country', 'receiving-country'],
} as const satisfies Record<string, ReadonlyArray<string>>;

export type TOecdRulesParameters = {
    readonly [Name in keyof typeof _PARAMETER_VALUES]: typeof _PARAMETER_VALUES[Name][number];
};

export class OECDRulesValidator {
    static run(xml: string) {
        return SchematronValidator.validate(xml, _source.schematron);
    }

    // Values are checked when the step is built, so a misconfigured pipeline fails before any file.
    static withParameters(parameters: TOecdRulesParameters): {run(xml: string): SchematronErrors[]} {
        _assertKnownParameters(parameters);
        return {run: (xml: string) => SchematronValidator.validate(xml, _source.schematron, parameters)};
    }
}

export class OECDRulesCatalog {
    static run() {
        return SchematronValidator.rulesCatalog(_source.schematron);
    }
}

function _assertKnownParameters(parameters: TOecdRulesParameters): void {
    for (const [name, value] of Object.entries(parameters)) {
        if (!Object.hasOwn(_PARAMETER_VALUES, name)) {
            throw new RangeError(`Unknown OECD GIR rules parameter "${name}". Expected one of: ${Object.keys(_PARAMETER_VALUES).join(', ')}.`);
        }
        const allowed: ReadonlyArray<string> = _PARAMETER_VALUES[name as keyof TOecdRulesParameters];
        if (!allowed.includes(value)) {
            throw new RangeError(`Unknown value "${value}" for OECD GIR rules parameter "${name}". Expected one of: ${allowed.join(', ')}.`);
        }
    }
}

// Pure: lets a consumer drop the assets this closes over when neither class above is imported.
const _source = /*#__PURE__*/ new SchematronSource(() => ({
    key: 'OECD-GIR',
    sef: decompressB64ToJson(_sef),
    rules: decompressB64ToJson(_catalog) as unknown as ReadonlyArray<RuleInfo>,
}));
