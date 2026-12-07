import {Pipeline, type Bag, type RunOptions} from "@algonomia/xml-core";
import type {IChecksPipeline, INationalPipeline, ISubmissionPipeline, TChecksReport, TSubmissionReport} from "../OECD-GIR/reports";
import {GirOecdPipeline} from "../OECD-GIR/GirOecdPipeline";
import type {TOecdRulesParameters} from "../OECD-GIR/rules/OECDRulesValidator";
import {UkRulesValidator} from "./rules/UkRulesValidator";

// How HMRC reads the OECD rules it applies: a 1% margin widened to whole integers (also for 70105),
// 0 and -0 as distinct signs, and a local lodgement's RecJurCode compared with the receiving country.
const _HMRC_OECD_RULES_PARAMETERS: TOecdRulesParameters = {
    integerTolerance: 'outward-integer-bounds',
    rule70105Comparison: 'integer-tolerance',
    amountPairSign: 'lexical',
    rule60019Reference: 'receiving-country',
};

export class GirOecdUkPipeline {
    static toOecd(submissionXml: string): string {
        return submissionXml;
    }

    static fromOecd(oecdXml: string): string {
        return oecdXml;
    }

    static async runForSubmission(xml: string, options?: RunOptions): Promise<TSubmissionReport> {
        const bag = await this.run(xml, options);
        return {'submission-xml': bag['oecd-gir'] as string, ...this._report(bag)};
    }

    static async runChecks(xml: string, options?: RunOptions): Promise<TChecksReport> {
        return this._report(await this.run(xml, options));
    }

    static run(xml: string, options?: RunOptions) {
        return this._pipeline.run(xml, options);
    }

    private static get _pipeline() {
        return new Pipeline('oecd-gir', [
            {step: GirOecdPipeline.withRulesParameters(_HMRC_OECD_RULES_PARAMETERS), inputKey: 'oecd-gir', outputKey: 'oecd'},
            {step: UkRulesValidator, inputKey: 'oecd-gir', outputKey: 'uk-rules'},
        ]);
    }

    private static _report(bag: Bag): Omit<TSubmissionReport, 'submission-xml'> {
        const oecd = bag['oecd'] as Bag;
        const rules = oecd['rules'] as Bag;
        return {
            'sanity': rules['sanity'],
            'xsd': oecd['xsd'],
            'oecd-rules': rules['oecd-rules'],
            'coherence': rules['coherence'],
            'national-rules': bag['uk-rules'],
        };
    }
}

GirOecdUkPipeline satisfies IChecksPipeline & ISubmissionPipeline & INationalPipeline;
