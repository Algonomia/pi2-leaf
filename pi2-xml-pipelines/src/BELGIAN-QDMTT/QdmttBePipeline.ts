import {Pipeline, SanityValidator, type RunOptions} from "@algonomia/xml-core";
import {BelgianQDMTTValidator} from "./xsd/BelgianQDMTTValidator";
import {QdmttBeRulesValidator} from "./rules/QdmttBeRulesValidator";

export class QdmttBePipeline {
    static run(xml: string, options?: RunOptions) {
        return this._pipeline.run(xml, options);
    }

    private static get _pipeline() {
        return new Pipeline('qdmtt-be', [
            {step: SanityValidator.forSchema(() => BelgianQDMTTValidator.xsd), inputKey: 'qdmtt-be', outputKey: 'qdmtt-sanity'},
            {step: BelgianQDMTTValidator, inputKey: 'qdmtt-be', outputKey: 'qdmtt-xsd'},
            {step: QdmttBeRulesValidator, inputKey: 'qdmtt-be', outputKey: 'qdmtt-rules'},
        ]);
    }
}
