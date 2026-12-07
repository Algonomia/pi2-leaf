import {defineConfig} from 'vitest/config';
import {xmlCoreVitest} from '@algonomia/xml-core/vitest';

export default defineConfig(xmlCoreVitest({root: import.meta.dirname, xmlCore: 'dist'}));
