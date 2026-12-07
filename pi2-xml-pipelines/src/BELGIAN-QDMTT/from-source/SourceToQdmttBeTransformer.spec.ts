import {readFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {describe, expect, it} from 'vitest';
import {BelgianQDMTTValidator} from '../xsd/BelgianQDMTTValidator';
import {SourceToQdmttBeTransformer} from './SourceToQdmttBeTransformer';

const SOURCE = readFileSync(resolve(import.meta.dirname, 'source.test.xml'), 'utf-8');

describe('SourceToQdmttBeTransformer', () => {
    it('should_generate_a_declaration_valid_against_the_belgian_qdmtt_schema', async () => {
        expect(await BelgianQDMTTValidator.run(SourceToQdmttBeTransformer.run(SOURCE))).toEqual([]);
    });
});
