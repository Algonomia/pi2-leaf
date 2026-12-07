# pi2-xml-pipelines

XML pipelines of the OECD Pillar Two declarations: the GloBE Information Return (the OECD baseline, with national rules and submission formats) and national domestic top-up tax returns.

For each declaration, a pipeline can:

- **check** a declaration: sanity scan, XSD validation, Schematron business rules (OECD rules, coherence checks, national rules);
- **produce a national submission** from the OECD declaration;
- **generate** the declaration from its source XML, check it, and project it into an **audit document** (`urn:algoreg:audit:v1`), a table-shaped view of the declaration.

The engines, the pipeline model and the audit format come from xml-core. The package runs in Node.js and in the browser.

## Pipelines

A pipeline is an ordered list of steps that write their results into a named **bag**. A step is anything with a `run(input)` method, including another pipeline: a national GIR pipeline runs the OECD baseline as one of its steps. Every run is size-capped, rejects `DOCTYPE` and `ENTITY` declarations, and can be given a timeout.

- **Checks pipelines** take a declaration: `runChecks(xml)` returns its checks report, and `runForSubmission(xml)` adds the national submission document.
- **Source pipelines** take the source XML and return the generated `declaration-xml`, its `checks` and its `audit-xml`. The GIR declaration is the same for every nation, so its source pipeline takes the national pipeline as a parameter:

```ts
const {GirSourcePipeline, GirOecdFrPipeline} = await import('@algonomia/pi2-xml-pipelines');
const report = await GirSourcePipeline.for(GirOecdFrPipeline).run(sourceXml);
// report['declaration-xml'], report.checks (with 'submission-xml'), report['audit-xml']
```

The generation and audit transformers are also exported on their own.

## Browser assets

XSD validation runs in a worker that loads a WebAssembly binary. Both are part of xml-core's browser dist, which this package's browser build imports, named by content hash, to be served from the application's base URL.

With Angular, add the files to the assets of the application's build target, `projects.<app>.architect.build.options.assets` in `angular.json`:

```json
{
    "glob": "{xmllint-worker.*.js,*.wasm}",
    "input": "node_modules/@algonomia/xml-core/dist/browser",
    "output": "."
}
```

They are then served next to the application's `index.html`, at its base URL.

With Vite, copy the same files with `vite-plugin-static-copy`. Webpack 5 needs no configuration.

## Command line

```bash
node run-pipeline.mjs <pipeline> <file.xml>    # runs a pipeline on a file
node get-rule-catalog.mjs <pipeline>           # prints the rules a pipeline applies
```

Both run on the build. Without arguments, they print their usage and the list of pipelines.

### GIR tools

`gir-tools.mjs` manipulates GIR declarations. Without arguments, it prints its commands, their options and the national pipelines it accepts.

- **delete**: from a creation message, the correction message that deletes every record it created.
- **consolidate**: from the accepted messages of one reporting period (initial filing and corrections), one creation message holding the current state of every record. The messages are replayed in timestamp order. It fails, naming the file and the record, on any correction or deletion that cannot be applied, and on header elements that must not differ between messages.
- **multi-year**: from the accepted messages of several reporting periods, one consolidation per period, checked against each other by the multi-year Schematron rule set. Its findings are errors or warnings; the command fails on errors.

The tools work on the OECD declaration. A national pipeline converts its own format to the OECD declaration and back (`toOecd`, `fromOecd`), so the tools read and write any national format. Their output is not validated: run `run-pipeline.mjs` on it.

The multi-year rule set reads OECD declarations appended under a single root element, one per reporting period, in any order. The rules it applies are listed by `get-rule-catalog.mjs`, like those of every other rule set.

## Prerequisites

- Node.js 24
- Docker, to build the dists without a local toolchain.

xml-core is the monorepo's git submodule `submodules/xml-core`, pinned to a tag of the `packages/xml-core` repository, and the `@algonomia/xml-core` dependency, linked to it. Everything XML comes from it: the engines and spec helpers imported in TypeScript, the `xml-core` command that compiles the Schematron rule sets and stylesheets, and the webpack and Vitest settings. Its dist is used as is, never compiled here.

```bash
npm install
```

`npm install` also:

1. initializes and updates `submodules/xml-core` to the commit recorded in the monorepo;
2. builds xml-core's dist, in xml-core's own Docker build, which only recompiles what changed;
3. compiles this package's Schematron rule sets (`xml-core compile-schematrons`, each with a machine-readable rules catalog) and stylesheets (`xml-core compile-stylesheets`) to SaxonJS's SEF format.

`npm run submodule:freeze` keeps the xml-core checkout as it is on the next installs, to work on xml-core from here; `npm run submodule:unfreeze` restores it.

To move to another xml-core tag:

```bash
git -C ../submodules/xml-core fetch --tags
git -C ../submodules/xml-core checkout <tag>
git add ../submodules/xml-core
git commit -m "xml-core <tag>"
npm install
```

## Build

With Docker (target `dist-browser`, `dist-node` or `dist-all`), xml-core given as named build contexts:

```bash
docker build --build-context xml-core=../submodules/xml-core \
    --build-context xml-core-types=../submodules/xml-core/dist/types \
    --target dist-all --output type=local,dest=dist .
```

Without Docker:

```bash
npm run build:assets && npm run build:types && npm run build:_browser && npm run build:_node
```

The package exposes `dist/node` and `dist/browser`, with their type declarations in `dist/types`:

- the compiled Schematron rule sets and stylesheets, the schemas and the catalogs are compressed and inlined into the bundles;
- the bundles import `@algonomia/xml-core` at run time: the engines run from xml-core's own dist, never bundled or copied here.

The Docker build compiles the Schematron rule sets and the stylesheets in separate stages, each on its own files, then the type declarations and each bundle: a change only rebuilds what depends on it.

## Tests

```bash
npm test
```

Unit tests run on the TypeScript sources, against xml-core's dist, after the Schematron rule sets and stylesheets are compiled:

- a generation stylesheet must turn its source fixture into a declaration valid against the declaration's schema;
- an audit stylesheet must project its declaration fixture into a document valid against the audit schema;
- a source pipeline must chain generation, checks and audit on the generated declaration;
- checks pipelines are tested on valid documents and on documents breaking their rules;
- a GIR tool must produce declarations valid against the schemas and the OECD rules.

## Adding a declaration or a nation

Each lives in its own folder under `src`:

1. **Assets**: schemas, Schematron rule sets, the generation stylesheet under `from-source`, the audit stylesheet under `to-audit`.
2. **Engines**: one class per asset, running it on an xml-core engine.
3. **Pipelines**: a checks pipeline (a nation runs the OECD baseline as a step), with the conversions between its format and the OECD declaration, and a source pipeline when the declaration is generated from a source XML.
4. **Exports and command line**: export them from the package and add them to the command-line scripts.
5. **Tests**: a spec next to each class.
