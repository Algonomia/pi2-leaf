import {Pipeline, type Bag, type RunOptions, type TDeclarationReport} from "@algonomia/xml-core";
import {QdmttBePipeline} from "./QdmttBePipeline";
import {SourceToQdmttBeTransformer} from "./from-source/SourceToQdmttBeTransformer";
import {QdmttBeToAuditTransformer} from "./to-audit/QdmttBeToAuditTransformer";

// Source XML -> Belgian Declaration_Pillar2 -> its checks and its audit document.
export class QdmttBeSourcePipeline {
    static async run(source: string, options?: RunOptions): Promise<TDeclarationReport<Bag>> {
        return await this._pipeline.run(source, options) as TDeclarationReport<Bag>;
    }

    private static get _pipeline() {
        return new Pipeline('source', [
            {step: SourceToQdmttBeTransformer, inputKey: 'source', outputKey: 'declaration-xml'},
            {step: {run: _checks}, inputKey: 'declaration-xml', outputKey: 'checks'},
            {step: QdmttBeToAuditTransformer, inputKey: 'declaration-xml', outputKey: 'audit-xml'},
        ], ['source']);
    }
}

// The checks pipeline echoes its input under 'qdmtt-be': the declaration is already in the report.
async function _checks(xml: string): Promise<Bag> {
    const {'qdmtt-be': _declaration, ...checks} = await QdmttBePipeline.run(xml);
    return checks;
}
