import {afterEach, describe, expect, it, vi} from 'vitest';
import type {ISubmissionPipeline, TSubmissionReport} from './reports';
import {GirSourcePipeline} from './GirSourcePipeline';
import {SourceToGirTransformer} from './from-source/SourceToGirTransformer';
import {GirToAuditTransformer} from './to-audit/GirToAuditTransformer';

const SUBMISSION: TSubmissionReport = {
    'sanity': [],
    'xsd': [],
    'oecd-rules': [],
    'coherence': [],
    'national-rules': [],
    'submission-xml': '<submission/>',
};

describe('GirSourcePipeline', () => {
    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('should_report_the_generated_declaration_the_national_checks_and_submission_and_the_audit', async () => {
        const generate = vi.spyOn(SourceToGirTransformer, 'run').mockReturnValue('<declaration/>');
        const national = {runForSubmission: vi.fn<ISubmissionPipeline['runForSubmission']>().mockResolvedValue(SUBMISSION)};
        const project = vi.spyOn(GirToAuditTransformer, 'run').mockReturnValue('<audit/>');

        expect(await GirSourcePipeline.for(national).run('<source/>')).toEqual({'declaration-xml': '<declaration/>', 'checks': SUBMISSION, 'audit-xml': '<audit/>'});
        expect(generate).toHaveBeenCalledWith('<source/>');
        expect(national.runForSubmission).toHaveBeenCalledWith('<declaration/>');
        expect(project).toHaveBeenCalledWith('<declaration/>');
    });
});
