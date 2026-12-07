import {Pipeline, type Bag, type RunOptions} from "@algonomia/xml-core";
import type {IChecksPipeline, INationalPipeline, ISubmissionPipeline, TChecksReport, TSubmissionReport} from "../OECD-GIR/reports";
import {GirOecdNoXSDPipeline} from "../OECD-GIR/GirOecdPipeline";
import {LuRulesValidator} from "./rules/LuRulesValidator";
import {LuXsdValidator} from "./schema/LuXsdValidator";
import {OecdToLuTransformer} from "./transform/OecdToLuTransformer";
import {LuToOecdTransformer} from "./transform/LuToOecdTransformer";

export class GirOecdLuPipeline {
    static toOecd(submissionXml: string): string {
        return LuToOecdTransformer.run(submissionXml);
    }

    static fromOecd(oecdXml: string): string {
        return OecdToLuTransformer.run(oecdXml);
    }

    static async runChecks(xml: string, options?: RunOptions): Promise<TChecksReport> {
        return this._report(await this.run(xml, options));
    }

    static async runForSubmission(xml: string, options?: RunOptions): Promise<TSubmissionReport> {
        const bag = await this.run(xml, options);
        return {'submission-xml': bag['lu-submission'] as string, ...this._report(bag)};
    }

    static run(xml: string, options?: RunOptions) {
        return this._pipeline.run(xml, options);
    }

    private static get _pipeline() {
        return new Pipeline('oecd-gir', [
            {step: GirOecdNoXSDPipeline, inputKey: 'oecd-gir', outputKey: 'oecd'},
            {step: LuRulesValidator, inputKey: 'oecd-gir', outputKey: 'lu-rules'},
            {step: OecdToLuTransformer, inputKey: 'oecd-gir', outputKey: 'lu-submission'},
            {step: LuXsdValidator, inputKey: 'lu-submission', outputKey: 'lu-xsd'},
        ]);
    }

    private static _report(bag: Bag): Omit<TSubmissionReport, 'submission-xml'> {
        const oecd = bag['oecd'] as Bag;
        return {
            'sanity': oecd['sanity'],
            'xsd': bag['lu-xsd'],
            'oecd-rules': oecd['oecd-rules'],
            'coherence': oecd['coherence'],
            'national-rules': bag['lu-rules'],
        };
    }
}

GirOecdLuPipeline satisfies IChecksPipeline & ISubmissionPipeline & INationalPipeline;
