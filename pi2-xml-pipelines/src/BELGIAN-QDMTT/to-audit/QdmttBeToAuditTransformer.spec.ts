import {readFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {describe, expect, it} from 'vitest';
import {AuditXsdValidator} from '@algonomia/xml-core';
import {QdmttBeToAuditTransformer} from './QdmttBeToAuditTransformer';

const DECLARATION = readFileSync(resolve(import.meta.dirname, 'declaration.test.xml'), 'utf-8');

describe('QdmttBeToAuditTransformer', () => {
    it('should_project_an_audit_document_valid_against_the_audit_schema', async () => {
        expect(await AuditXsdValidator.run(QdmttBeToAuditTransformer.run(DECLARATION))).toEqual([]);
    });
});
