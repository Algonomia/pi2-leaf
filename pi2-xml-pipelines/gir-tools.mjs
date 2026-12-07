import { readFileSync, writeFileSync } from 'fs';
import { parseArgs } from 'util';

const xmlPipelines = await import('./dist/node/index.js');

const NATIONAL_PIPELINES = {
    'gir-oecd': xmlPipelines.GirOecdPipeline,
    'gir-oecd-fr': xmlPipelines.GirOecdFrPipeline,
    'gir-oecd-li': xmlPipelines.GirOecdLiPipeline,
    'gir-oecd-uk': xmlPipelines.GirOecdUkPipeline,
    'gir-oecd-lu': xmlPipelines.GirOecdLuPipeline,
};

const COMMANDS = {
    'delete': deleteGir,
    'consolidate': consolidateGirs,
    'multi-year': checkMultiYear,
};

const USAGE = `Usage:
  node gir-tools.mjs delete <gir.xml> [--timestamp <iso>] [--out <file>]
      The GIR102 deleting every record of a GIR101 (OECD1 records).

  node gir-tools.mjs consolidate <gir.xml>... [--pipeline <name>] [--message-ref-id <id>] [--timestamp <iso>] [--out <file>] [--oecd-out <file>]
      The GIR101 holding the current state of the accepted GIRs, replayed in Timestamp order:
      national GIRs -> OECD -> consolidation -> national format. Nothing is validated: run
      run-pipeline.mjs on the result for that. --oecd-out also writes the OECD consolidation.
      Pipelines (default gir-oecd): ${Object.keys(NATIONAL_PIPELINES).join(', ')}

  node gir-tools.mjs multi-year <gir.xml>... [--pipeline <name>] [--out <file>]
      Cross-year consistency of a group's GIRs of several years (initial filings and corrections):
      national GIRs -> OECD -> one consolidation per ReportingPeriod -> the years appended ->
      multi-year Schematron. Prints the findings as JSON; exits with 1 when there are errors.
      --out writes the appended years that were checked.

Without --out, the XML goes to the standard output.`;

const {values, positionals} = parseArguments();
const [command, ...girFiles] = positionals;

if (values.help || !Object.hasOwn(COMMANDS, command ?? '') || girFiles.length === 0) {
    console.error(USAGE);
    process.exit(values.help ? 0 : 1);
}

try {
    await COMMANDS[command](girFiles);
} catch (e) {
    console.error(`${command} failed: ${e.message}`);
    process.exit(1);
}

function parseArguments() {
    try {
        return parseArgs({
            allowPositionals: true,
            options: {
                'out': {type: 'string', short: 'o'},
                'timestamp': {type: 'string'},
                'message-ref-id': {type: 'string'},
                'pipeline': {type: 'string', default: 'gir-oecd'},
                'oecd-out': {type: 'string'},
                'help': {type: 'boolean', short: 'h'},
            },
        });
    } catch (e) {
        console.error(`${e.message}\n\n${USAGE}`);
        process.exit(1);
    }
}

function deleteGir(girFiles) {
    if (girFiles.length !== 1) {
        throw new Error('delete takes exactly one GIR.');
    }
    const gir = readGir(girFiles[0]);
    const deletion = xmlPipelines.toGirDeletion(gir.xml, deletionTimestamp());
    writeXml(deletion);
}

function readGir(file) {
    return {name: file, xml: readFileSync(file, 'utf-8')};
}

function deletionTimestamp() {
    const timestamp = values.timestamp ? new Date(values.timestamp) : new Date();
    if (Number.isNaN(timestamp.getTime())) {
        throw new Error(`Invalid timestamp '${values.timestamp}'.`);
    }
    return timestamp;
}

function writeXml(xml, file = values.out) {
    if (file) {
        writeFileSync(file, xml, 'utf-8');
        return;
    }
    const terminatedXml = xml.endsWith('\n') ? xml : `${xml}\n`;
    process.stdout.write(terminatedXml);
}

function consolidateGirs(girFiles) {
    const girs = girFiles.map(readGir);
    const options = {messageRefId: values['message-ref-id'], timestamp: values.timestamp};
    const report = xmlPipelines.GirConsolidationPipeline.for(nationalPipeline()).run(girs, options);
    if (values['oecd-out']) {
        writeXml(report['oecd-xml'], values['oecd-out']);
    }
    writeXml(report['submission-xml']);
}

function nationalPipeline() {
    const pipeline = NATIONAL_PIPELINES[values.pipeline.toLowerCase()];
    if (!pipeline) {
        throw new Error(`Unknown pipeline '${values.pipeline}'. Pipelines: ${Object.keys(NATIONAL_PIPELINES).join(', ')}`);
    }
    return pipeline;
}

async function checkMultiYear(girFiles) {
    const girs = girFiles.map(readGir);
    const report = await xmlPipelines.GirMultiYearPipeline.for(nationalPipeline()).run(girs);
    if (values.out) {
        writeXml(report['appended-girs-xml']);
    }
    const {periods, errors, warnings} = report;
    process.stdout.write(`${JSON.stringify({periods, errors, warnings}, null, 4)}\n`);
    if (errors.length > 0) {
        console.error(`multi-year: ${errors.length} error(s), ${warnings.length} warning(s).`);
        process.exitCode = 1;
    }
}
