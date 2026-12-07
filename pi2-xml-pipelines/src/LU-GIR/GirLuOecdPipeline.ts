import {Pipeline, SanityValidator, type RunOptions} from "@algonomia/xml-core";
import type {IChecksPipeline, TChecksReport} from "../OECD-GIR/reports";
import {OECDRulesValidator} from "../OECD-GIR/rules/OECDRulesValidator";
import {CoherenceValidator} from "../OECD-GIR/coherence/CoherenceValidator";
import {LuXsdValidator} from "./schema/LuXsdValidator";
import {LuRulesValidator} from "./rules/LuRulesValidator";
import {LuToOecdTransformer} from "./transform/LuToOecdTransformer";

export class GirLuOecdPipeline {
    static async runChecks(xml: string, options?: RunOptions): Promise<TChecksReport> {
        const bag = await this.run(xml, options);
        return {
            'sanity': bag['sanity'],
            'xsd': bag['lu-xsd'],
            'oecd-rules': bag['oecd-rules'],
            'coherence': bag['coherence'],
            'national-rules': bag['lu-rules'],
        };
    }

    static run(xml: string, options?: RunOptions) {
        return this._pipeline.run(xml, options);
    }

    private static get _pipeline() {
        return new Pipeline('lu-gir', [
            {step: SanityValidator.forSchema(() => LuXsdValidator.xsd), inputKey: 'lu-gir', outputKey: 'sanity'},
            {step: LuXsdValidator, inputKey: 'lu-gir', outputKey: 'lu-xsd'},
            {step: LuToOecdTransformer, inputKey: 'lu-gir', outputKey: 'oecd-gir'},
            {step: OECDRulesValidator, inputKey: 'oecd-gir', outputKey: 'oecd-rules'},
            {step: CoherenceValidator, inputKey: 'oecd-gir', outputKey: 'coherence'},
            {step: LuRulesValidator, inputKey: 'oecd-gir', outputKey: 'lu-rules'},
        ]);
    }
}

GirLuOecdPipeline satisfies IChecksPipeline;
