import {Pipeline, type Bag, type RunOptions} from "@algonomia/xml-core";
import type {IChecksPipeline, INationalPipeline, ISubmissionPipeline, TChecksReport, TSubmissionReport} from "../OECD-GIR/reports";
import {GirOecdPipeline} from "../OECD-GIR/GirOecdPipeline";
import {FrRulesValidator} from "./rules/FrRulesValidator";

export class GirOecdFrPipeline {
    static toOecd(submissionXml: string): string {
        return submissionXml;
    }

    static fromOecd(oecdXml: string): string {
        return oecdXml;
    }

    static async runChecks(xml: string, options?: RunOptions): Promise<TChecksReport> {
        return this._report(await this.run(xml, options));
    }

    static async runForSubmission(xml: string, options?: RunOptions): Promise<TSubmissionReport> {
        const bag = await this.run(xml, options);
        return {'submission-xml': bag['oecd-gir'] as string, ...this._report(bag)};
    }

    static run(xml: string, options?: RunOptions) {
        return this._pipeline.run(xml, options);
    }

    private static get _pipeline() {
        return new Pipeline('oecd-gir', [
            {step: GirOecdPipeline, inputKey: 'oecd-gir', outputKey: 'oecd'},
            {step: FrRulesValidator, inputKey: 'oecd-gir', outputKey: 'fr-rules'},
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
            'national-rules': bag['fr-rules'],
        };
    }
}

GirOecdFrPipeline satisfies IChecksPipeline & ISubmissionPipeline & INationalPipeline;
