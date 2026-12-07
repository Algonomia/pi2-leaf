import {describe, expect, it} from 'vitest';
import {evaluateXPath} from '@algonomia/xml-core/testing';
import {GirOecdPipeline} from './GirOecdPipeline';
import {GirOecdLuPipeline} from '../LU-GIR/GirOecdLuPipeline';
import {OecdToLuTransformer} from '../LU-GIR/transform/OecdToLuTransformer';
import {EGirConsolidationFailure, GirConsolidationError} from '../GIR-XML-LIFECYCLE/consolidation/GirConsolidation';
import {EGirReportingPeriodFailure, GirReportingPeriodError} from './multi-year/GirReportingPeriod';
import {GirMultiYearPipeline} from './GirMultiYearPipeline';

const named = (...xmls: string[]) => xmls.map((xml, index) => ({name: `gir-${index + 1}.xml`, xml}));

const docSpec = (docType: string, docRefId: string, corrDocRefId?: string) =>
    `<DocSpec><stf:DocTypeIndic>${docType}</stf:DocTypeIndic><stf:DocRefId>${docRefId}</stf:DocRefId>${
        corrDocRefId ? `<stf:CorrDocRefId>${corrDocRefId}</stf:CorrDocRefId>` : ''}</DocSpec>`;

const gir = (country: string, year: number, messageRefId: string, messageTypeIndic: string, timestamp: string, filingInfo: string, summaries: Array<[string, string[], string]>) => `<?xml version="1.0" encoding="UTF-8"?>
<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" xmlns:stf="urn:oecd:ties:globestf:v5" version="1.0">
<MessageSpec><TransmittingCountry>${country}</TransmittingCountry><ReceivingCountry>${country}</ReceivingCountry><MessageType>GIR</MessageType>
<MessageRefId>${messageRefId}</MessageRefId><MessageTypeIndic>${messageTypeIndic}</MessageTypeIndic><ReportingPeriod>${year}-12-31</ReportingPeriod><Timestamp>${timestamp}</Timestamp></MessageSpec>
<GLOBEBody>
<FilingInfo><Period><Start>${year}-01-01</Start><End>${year}-12-31</End></Period>${filingInfo}</FilingInfo>
${summaries.map(([jurisdiction, safeHarbours, summaryDocSpec]) => `<Summary><Jurisdiction><JurisdictionName>${jurisdiction}</JurisdictionName></Jurisdiction>${
    safeHarbours.map(safeHarbour => `<SafeHarbour>${safeHarbour}</SafeHarbour>`).join('')}${summaryDocSpec}</Summary>`).join('\n')}
</GLOBEBody></GLOBE_OECD>`;

const acceptedGirs = (country: string) => ({
    y2024: gir(country, 2024, `${country}2024${country}1`, 'GIR101', '2025-06-01T00:00:00Z', docSpec('OECD1', `${country}2024FI`),
        [[country, [], docSpec('OECD1', `${country}2024SU1`)], ['DE', [], docSpec('OECD1', `${country}2024SU2`)]]),
    y2024fix: gir(country, 2024, `${country}2024${country}2`, 'GIR102', '2025-09-01T00:00:00Z', docSpec('OECD0', `${country}2024FI`),
        [['DE', ['GIR1203'], docSpec('OECD2', `${country}2024SU2B`, `${country}2024SU2`)]]),
    y2025: gir(country, 2025, `${country}2025${country}1`, 'GIR101', '2026-06-01T00:00:00Z', docSpec('OECD1', `${country}2025FI`),
        [[country, ['GIR1203'], docSpec('OECD1', `${country}2025SU1`)], ['DE', ['GIR1203'], docSpec('OECD1', `${country}2025SU2`)]]),
});

describe('GirMultiYearPipeline', () => {
    it('should_consolidate_each_year_append_them_and_report_cross_year_errors', async () => {
        const {y2024, y2024fix, y2025} = acceptedGirs('FR');

        const report = await GirMultiYearPipeline.for(GirOecdPipeline).run([
            {name: '2025.xml', xml: y2025}, {name: '2024-fix.xml', xml: y2024fix}, {name: '2024.xml', xml: y2024},
        ]);

        expect(report.periods).toEqual([
            {period: '2024-12-31', girNames: ['2024-fix.xml', '2024.xml']},
            {period: '2025-12-31', girNames: ['2025.xml']},
        ]);
        expect(await evaluateXPath(report['appended-girs-xml'], `local-name(/*), count(/*/*[local-name() = 'GLOBE_OECD' and namespace-uri() = 'urn:oecd:ties:globe:v2'])`))
            .toEqual(['AppendedGirs', 2]);
        expect(report.errors.map(error => error.patternId)).toEqual(['rule-HIST01001']);
        expect(report.errors[0]!.message).toContain('[Jurisdiction=FR]');
        expect(report.warnings).toEqual([]);
    });

    it('should_read_luxembourgish_envelopes_through_toOecd', async () => {
        const {y2024, y2025} = acceptedGirs('LU');

        const report = await GirMultiYearPipeline.for(GirOecdLuPipeline).run(named(OecdToLuTransformer.run(y2025), OecdToLuTransformer.run(y2024)));

        expect(report.periods.map(({period}) => period)).toEqual(['2024-12-31', '2025-12-31']);
        expect(report.errors.map(error => error.patternId)).toEqual(['rule-HIST01001', 'rule-HIST01001']);
    });

    it('should_fail_like_the_consolidation_when_a_year_does_not_consolidate', async () => {
        const {y2024fix, y2025} = acceptedGirs('FR');

        const error = await GirMultiYearPipeline.for(GirOecdPipeline).run([{name: 'fix.xml', xml: y2024fix}, {name: '2025.xml', xml: y2025}]).catch((e: unknown) => e);

        expect((error as GirConsolidationError).failure).toBe(EGirConsolidationFailure.UnknownCorrDocRefId);
        expect((error as GirConsolidationError).message).toContain('fix.xml');
    });

    it('should_name_the_gir_without_a_reporting_period', async () => {
        const {y2024} = acceptedGirs('FR');
        const withoutPeriod = y2024.replace(/<ReportingPeriod>.*<\/ReportingPeriod>/, '');

        const error = await GirMultiYearPipeline.for(GirOecdPipeline).run([{name: 'no-period.xml', xml: withoutPeriod}]).catch((e: unknown) => e);

        expect((error as GirReportingPeriodError).failure).toBe(EGirReportingPeriodFailure.InvalidReportingPeriod);
        expect((error as GirReportingPeriodError).message).toContain('no-period.xml');
    });
});
