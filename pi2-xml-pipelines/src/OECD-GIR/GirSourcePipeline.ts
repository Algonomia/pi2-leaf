import {Pipeline, type RunOptions, type TDeclarationReport} from "@algonomia/xml-core";
import type {ISubmissionPipeline, TSubmissionReport} from "./reports";
import {SourceToGirTransformer} from "./from-source/SourceToGirTransformer";
import {GirToAuditTransformer} from "./to-audit/GirToAuditTransformer";

export type TGirSourcePipeline = {
    run(source: string, options?: RunOptions): Promise<TDeclarationReport<TSubmissionReport>>;
};

// Source XML -> GLOBE_OECD declaration -> the checks and submission document of a nation, and the
// audit document of the declaration. The declaration is the same for every nation; what a nation adds
// (its rules, its submission format) is the national pipeline given.
export class GirSourcePipeline {
    static for(national: ISubmissionPipeline): TGirSourcePipeline {
        const pipeline = new Pipeline('source', [
            {step: SourceToGirTransformer, inputKey: 'source', outputKey: 'declaration-xml'},
            {step: {run: (xml: string) => national.runForSubmission(xml)}, inputKey: 'declaration-xml', outputKey: 'checks'},
            {step: GirToAuditTransformer, inputKey: 'declaration-xml', outputKey: 'audit-xml'},
        ], ['source']);
        return {
            run: async (source, options) => await pipeline.run(source, options) as TDeclarationReport<TSubmissionReport>,
        };
    }
}
