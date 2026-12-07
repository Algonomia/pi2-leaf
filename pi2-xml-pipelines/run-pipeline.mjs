import { readFileSync } from 'fs';
import { resolve } from 'path';

const m = await import('./dist/node/index.js');

// Checks pipelines take a declaration; source pipelines take the source XML and return the generated
// declaration, its checks (with the national submission document) and its audit document.
const pipelines = {
    'gir-oecd-fr': m.GirOecdFrPipeline,
    'gir-oecd-li': m.GirOecdLiPipeline,
    'gir-oecd-uk': m.GirOecdUkPipeline,
    'gir-oecd': m.GirOecdPipeline,
    'gir-lu-oecd': m.GirLuOecdPipeline,
    'gir-oecd-lu': m.GirOecdLuPipeline,
    'qdmtt-be': m.QdmttBePipeline,
    'gir-source-fr': m.GirSourcePipeline.for(m.GirOecdFrPipeline),
    'gir-source-li': m.GirSourcePipeline.for(m.GirOecdLiPipeline),
    'gir-source-uk': m.GirSourcePipeline.for(m.GirOecdUkPipeline),
    'gir-source-lu': m.GirSourcePipeline.for(m.GirOecdLuPipeline),
    'qdmtt-be-source': m.QdmttBeSourcePipeline,
};

const name = process.argv[2]?.toLowerCase();
const filePath = process.argv[3];

if (!name || !filePath || !pipelines[name]) {
    console.error('Usage: node run-pipeline.mjs <pipeline> <path-to-xml-file>');
    console.error('Pipelines: ' + Object.keys(pipelines).join(', '));
    process.exit(1);
}

const xml = readFileSync(resolve(filePath), 'utf-8');

const pipeline = pipelines[name];
const report = pipeline.runChecks
    ? pipeline.runChecks(xml)
    : pipeline.run(xml);

try {
    console.log(JSON.stringify(await report, null, 4));
} catch (e) {
    console.error('Pipeline failed:', e);
    process.exit(1);
}
