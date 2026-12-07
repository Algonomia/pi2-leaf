// The report shapes shared by the GIR pipelines: the OECD baseline checks, plus the national rules
// and submission document a national pipeline adds.
import type {RunOptions} from "@algonomia/xml-core";

export type TChecksReport = {
    'sanity': unknown;
    'xsd': unknown;
    'oecd-rules': unknown;
    'coherence': unknown;
    'national-rules'?: unknown;
};

export type TSubmissionReport = TChecksReport & {
    'submission-xml': string;
    'national-rules': unknown;
};

export interface IChecksPipeline {
    runChecks(xml: string, options?: RunOptions): Promise<TChecksReport>;
}

export interface ISubmissionPipeline {
    runForSubmission(xml: string, options?: RunOptions): Promise<TSubmissionReport>;
}

export interface INationalPipeline {
    toOecd(submissionXml: string): string;
    fromOecd(oecdXml: string): string;
}
