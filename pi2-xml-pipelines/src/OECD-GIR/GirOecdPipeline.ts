import {Pipeline, SanityValidator, type Bag, type PipelineStep, type RunOptions} from "@algonomia/xml-core";
import type {IChecksPipeline, INationalPipeline, TChecksReport} from "./reports";
import {OECDXSDValidator} from "./schema/OECDXSDValidator";
import {OECDRulesValidator, type TOecdRulesParameters} from "./rules/OECDRulesValidator";
import {CoherenceValidator} from "./coherence/CoherenceValidator";

export type TBagPipeline = {
    run(xml: string, options?: RunOptions): Promise<Bag>;
};

export class GirOecdPipeline {
    static toOecd(submissionXml: string): string {
        return submissionXml;
    }

    static fromOecd(oecdXml: string): string {
        return oecdXml;
    }

    static async runChecks(xml: string, options?: RunOptions): Promise<TChecksReport> {
        return this._report(await this.run(xml, options));
    }

    static run(xml: string, options?: RunOptions) {
        return this._pipeline(GirOecdNoXSDPipeline).run(xml, options);
    }

    static withRulesParameters(parameters: TOecdRulesParameters): IChecksPipeline & TBagPipeline {
        const rules = GirOecdNoXSDPipeline.withRulesParameters(parameters);
        return {
            runChecks: async (xml, options) => this._report(await this._pipeline(rules).run(xml, options)),
            run: (xml, options) => this._pipeline(rules).run(xml, options),
        };
    }

    private static _pipeline(rules: PipelineStep) {
        return new Pipeline('oecd-gir', [
            {step: rules, inputKey: 'oecd-gir', outputKey: 'rules'},
            {step: OECDXSDValidator, inputKey: 'oecd-gir', outputKey: 'xsd'}
        ]);
    }

    private static _report(bag: Bag): TChecksReport {
        const rules = bag['rules'] as Bag;
        return {
            'sanity': rules['sanity'],
            'xsd': bag['xsd'],
            'oecd-rules': rules['oecd-rules'],
            'coherence': rules['coherence'],
        };
    }
}

GirOecdPipeline satisfies IChecksPipeline & INationalPipeline;

export class GirOecdNoXSDPipeline {
    static run(xml: string, options?: RunOptions) {
        return this._pipeline(OECDRulesValidator).run(xml, options);
    }

    static withRulesParameters(parameters: TOecdRulesParameters): TBagPipeline {
        const rules = OECDRulesValidator.withParameters(parameters);
        return {run: (xml, options) => this._pipeline(rules).run(xml, options)};
    }

    private static _pipeline(rules: PipelineStep) {
        return new Pipeline('oecd-gir', [
            {step: SanityValidator.forSchema(() => OECDXSDValidator.xsd), inputKey: 'oecd-gir', outputKey: 'sanity'},
            {step: rules, inputKey: 'oecd-gir', outputKey: 'oecd-rules'},
            {step: CoherenceValidator, inputKey: 'oecd-gir', outputKey: 'coherence'},
        ]);
    }
}
