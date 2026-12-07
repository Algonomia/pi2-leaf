import type {RuleInfo, SchematronErrors} from "@algonomia/xml-core";
import type {INationalPipeline} from "./reports";
import {MultiYearCatalog, MultiYearValidator} from "./multi-year/MultiYearValidator";
import {toOecdGir, type TNamedGir} from "../GIR-XML-LIFECYCLE/common/NamedGir";
import {consolidateGirs} from "../GIR-XML-LIFECYCLE/consolidation/GirConsolidation";
import {appendGirs} from "./multi-year/AppendedGirs";
import {girReportingPeriodOf} from "./multi-year/GirReportingPeriod";

export type TGirMultiYearReport = {
    'periods': Array<{period: string; girNames: string[]}>;
    'appended-girs-xml': string;
    'errors': SchematronErrors[];
    'warnings': SchematronErrors[];
};

export type TGirMultiYearPipeline = {
    run(girs: ReadonlyArray<TNamedGir>): Promise<TGirMultiYearReport>;
};

export class GirMultiYearPipeline {
    static for(national: Pick<INationalPipeline, 'toOecd'>): TGirMultiYearPipeline {
        return {
            run: async girs => {
                const oecdGirs = girs.map(gir => toOecdGir(national, gir));
                const oecdGirsByPeriod = _groupByReportingPeriod(oecdGirs);
                const periods = [...oecdGirsByPeriod.keys()].sort();
                const consolidatedGirs = periods.map(period => consolidateGirs(oecdGirsByPeriod.get(period)!));
                const appendedGirs = appendGirs(consolidatedGirs);
                const findings = await MultiYearValidator.run(appendedGirs);
                const isWarning = _warningPredicate();
                return {
                    'periods': periods.map(period => _periodGirNames(period, oecdGirsByPeriod.get(period)!)),
                    'appended-girs-xml': appendedGirs,
                    'errors': findings.filter(finding => !isWarning(finding)),
                    'warnings': findings.filter(isWarning),
                };
            },
        };
    }
}

function _groupByReportingPeriod(oecdGirs: ReadonlyArray<TNamedGir>): Map<string, TNamedGir[]> {
    const oecdGirsByPeriod = new Map<string, TNamedGir[]>();
    for (const oecdGir of oecdGirs) {
        const period = girReportingPeriodOf(oecdGir);
        const oecdGirsOfPeriod = oecdGirsByPeriod.get(period);
        if (oecdGirsOfPeriod) {
            oecdGirsOfPeriod.push(oecdGir);
        } else {
            oecdGirsByPeriod.set(period, [oecdGir]);
        }
    }
    return oecdGirsByPeriod;
}

function _warningPredicate(): (finding: SchematronErrors) => boolean {
    const rules = Object.values(MultiYearCatalog.run()).flat() as RuleInfo[];
    const warningRules = rules.filter(rule => rule.errorType === 'Multi-year warning');
    const warningPatternIds = new Set(warningRules.map(rule => rule.patternId));
    return finding => warningPatternIds.has(finding.patternId);
}

function _periodGirNames(period: string, oecdGirsOfPeriod: ReadonlyArray<TNamedGir>): {period: string; girNames: string[]} {
    const girNames = oecdGirsOfPeriod.map(gir => gir.name);
    return {period, girNames};
}
