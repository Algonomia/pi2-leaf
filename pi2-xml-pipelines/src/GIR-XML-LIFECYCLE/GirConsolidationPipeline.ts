import type {INationalPipeline} from "../OECD-GIR/reports";
import {toOecdGir, type TNamedGir} from "./common/NamedGir";
import {consolidateGirs, type TGirConsolidationOptions} from "./consolidation/GirConsolidation";

export type TGirConsolidationReport = {
    'oecd-xml': string;
    'submission-xml': string;
};

export type TGirConsolidationPipeline = {
    run(girs: ReadonlyArray<TNamedGir>, options?: TGirConsolidationOptions): TGirConsolidationReport;
};

export class GirConsolidationPipeline {
    static for(national: INationalPipeline): TGirConsolidationPipeline {
        return {
            run: (girs, options) => {
                const oecdGirs = girs.map(gir => toOecdGir(national, gir));
                const consolidatedGir = consolidateGirs(oecdGirs, options);
                const submissionGir = national.fromOecd(consolidatedGir);
                return {'oecd-xml': consolidatedGir, 'submission-xml': submissionGir};
            },
        };
    }
}
