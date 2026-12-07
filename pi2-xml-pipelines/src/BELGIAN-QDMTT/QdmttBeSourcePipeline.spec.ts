import {afterEach, describe, expect, it, vi} from 'vitest';
import {QdmttBePipeline} from './QdmttBePipeline';
import {QdmttBeSourcePipeline} from './QdmttBeSourcePipeline';
import {SourceToQdmttBeTransformer} from './from-source/SourceToQdmttBeTransformer';
import {QdmttBeToAuditTransformer} from './to-audit/QdmttBeToAuditTransformer';

const CHECKS = {'xsd': []};

describe('QdmttBeSourcePipeline', () => {
    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('should_report_the_generated_declaration_its_checks_without_the_declaration_echo_and_its_audit', async () => {
        const generate = vi.spyOn(SourceToQdmttBeTransformer, 'run').mockReturnValue('<declaration/>');
        const check = vi.spyOn(QdmttBePipeline, 'run').mockResolvedValue({'qdmtt-be': '<declaration/>', ...CHECKS});
        const project = vi.spyOn(QdmttBeToAuditTransformer, 'run').mockReturnValue('<audit/>');

        expect(await QdmttBeSourcePipeline.run('<source/>')).toEqual({'declaration-xml': '<declaration/>', 'checks': CHECKS, 'audit-xml': '<audit/>'});
        expect(generate).toHaveBeenCalledWith('<source/>');
        expect(check).toHaveBeenCalledWith('<declaration/>');
        expect(project).toHaveBeenCalledWith('<declaration/>');
    });
});
