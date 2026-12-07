import {describe, expect, it} from 'vitest';
import type {SchematronErrors} from '@algonomia/xml-core';
import {MultiYearCatalog, MultiYearValidator} from './MultiYearValidator';

type TYear = {
    period: string;
    start?: string;
    end?: string;
    upe?: string;
    ces?: string[];
    excluded?: string[];
    unreported?: boolean;
    summaries?: string[];
    jurisdictions?: string[];
    utpr?: string[];
};

const year = ({period, start, end, upe = 'UPE1', ces = [], excluded = [], unreported, summaries = [], jurisdictions = [], utpr = []}: TYear) => {
    const y = period.slice(0, 4);
    return `<GLOBE_OECD xmlns="urn:oecd:ties:globe:v2" xmlns:stf="urn:oecd:ties:globestf:v5" version="1.0">
<MessageSpec><TransmittingCountry>FR</TransmittingCountry><ReceivingCountry>FR</ReceivingCountry><MessageType>GIR</MessageType>
<MessageRefId>FR${y}FRMSG</MessageRefId><MessageTypeIndic>GIR101</MessageTypeIndic><ReportingPeriod>${period}</ReportingPeriod>
<Timestamp>${Number(y) + 1}-06-30T00:00:00Z</Timestamp></MessageSpec>
<GLOBEBody>
<FilingInfo><Period><Start>${start ?? `${y}-01-01`}</Start><End>${end ?? `${y}-12-31`}</End></Period></FilingInfo>
<GeneralSection><CorporateStructure>
<UPE><OtherUPE><ID><Name>UPE</Name><ResCountryCode>FR</ResCountryCode><TIN>${upe}</TIN><Rules>GIR201</Rules><GlobeStatus>GIR301</GlobeStatus></ID></OtherUPE></UPE>
${ces.join('\n')}${excluded.join('\n')}${unreported === undefined ? '' : `<UnreportChangeCorpStr>${unreported}</UnreportChangeCorpStr>`}
</CorporateStructure></GeneralSection>
${summaries.join('\n')}${jurisdictions.join('\n')}${utpr.join('\n')}
</GLOBEBody></GLOBE_OECD>`;
};

const appendedYears = (...years: TYear[]) => `<AppendedGirs xmlns="urn:algoreg:appended-girs:v1">${years.map(year).join('\n')}</AppendedGirs>`;

const ce = ({tin, name = `Entity ${tin}`, country = 'FR', statuses = ['GIR301'], owners = [['UPE1', 1]], qiir = false, changes = ''}: {
    tin: string; name?: string; country?: string; statuses?: string[]; owners?: Array<[string, number]>; qiir?: boolean; changes?: string;
}) => `<CE><ID><Name>${name}</Name><ResCountryCode>${country}</ResCountryCode><TIN>${tin}</TIN><Rules>GIR201</Rules>${
    statuses.map(s => `<GlobeStatus>${s}</GlobeStatus>`).join('')}</ID>${changes}${
    owners.map(([owner, pct]) => `<Ownership><OwnershipType>GIR802</OwnershipType><TIN>${owner}</TIN><OwnershipPercentage>${pct}</OwnershipPercentage></Ownership>`).join('')}${
    qiir ? '<QIIR><POPE-IPE>GIR901</POPE-IPE></QIIR>' : ''}</CE>`;

const ownershipChange = (date: string, ...pre: string[]) =>
    `<OwnershipChange><ChangeDate>${date}</ChangeDate>${pre.map(p => `<PreGlobeStatus>${p}</PreGlobeStatus>`).join('')}</OwnershipChange>`;

const summary = (jur: string, safeHarbours: string[] = [], subgroups: string[] = []) =>
    `<Summary><Jurisdiction><JurisdictionName>${jur}</JurisdictionName>${subgroups.map(t => `<Subgroup><TIN>${t}</TIN><TypeofSubGroup>GIR1605</TypeofSubGroup></Subgroup>`).join('')}</Jurisdiction>${
        safeHarbours.map(s => `<SafeHarbour>${s}</SafeHarbour>`).join('')}</Summary>`;

const election = (name: string, status: boolean, electionYear?: string, revocationYear?: string, extra = '') =>
    `<${name}><Status>${status}</Status>${electionYear ? `<ElectionYear>${electionYear}</ElectionYear>` : ''}${
        revocationYear ? `<RevocationYear>${revocationYear}</RevocationYear>` : ''}${extra}</${name}>`;

const jurisdiction = ({jur = 'FR', subgroup, tcsh = false, overall, elections = '', initial = '', ltce = ''}: {
    jur?: string; subgroup?: string; tcsh?: boolean; overall?: string; elections?: string; initial?: string; ltce?: string;
}) => `<JurisdictionSection><Jurisdiction>${jur}</Jurisdiction><GLoBETax><ETR>${
    subgroup ? `<SubGroup><TIN>${subgroup}</TIN><TypeofSubGroup>GIR1605</TypeofSubGroup></SubGroup>` : ''}<ETRStatus>${
    tcsh ? '<ETRException><TransitionalCbCRSafeHarbour><Profit>1</Profit></TransitionalCbCRSafeHarbour></ETRException>' : ''}${
    overall === undefined ? '' : `<ETRComputation><OverallComputation>${overall}</OverallComputation></ETRComputation>`}</ETRStatus>${
    elections ? `<Election>${elections}</Election>` : ''}</ETR>${initial}</GLoBETax>${ltce}</JurisdictionSection>`;

const firings = async (xml: string, ruleId: string): Promise<SchematronErrors[]> =>
    (await MultiYearValidator.run(xml)).filter(error => error.patternId === `rule-${ruleId}`);

const Y2024 = '2024-12-31';
const Y2025 = '2025-12-31';
const Y2026 = '2026-12-31';

describe('MultiYearValidator', () => {
    it('exposes the HIST catalog with errors and warnings', () => {
        const rules = MultiYearCatalog.run()['MULTI-YEAR-CHECK']!;

        expect(rules.map(rule => rule.ruleId)).toEqual(expect.arrayContaining([
            'HIST00001', 'HIST00002', 'HIST00003', 'HIST01001', 'HIST01002', 'HIST02001', 'HIST02002', 'HIST02003', 'HIST02004',
            'HIST03001', 'HIST03002', 'HIST03003', 'HIST03004', 'HIST03005', 'HIST04001', 'HIST04002',
            'HIST05001', 'HIST05002', 'HIST05003', 'HIST05004', 'HIST05005', 'HIST05006', 'HIST05007',
        ]));
        expect(new Set(rules.map(rule => rule.errorType))).toEqual(new Set(['Multi-year check', 'Multi-year warning']));
    });

    it('finds nothing in a single year, nor in two identical successive years', async () => {
        const base = {ces: [ce({tin: 'CE1'})], summaries: [summary('FR')], jurisdictions: [jurisdiction({overall: ''})]};

        expect(await MultiYearValidator.run(appendedYears({period: Y2024, ...base}))).toEqual([]);
        expect(await MultiYearValidator.run(appendedYears({period: Y2024, ...base}, {period: Y2025, ...base}))).toEqual([]);
    });

    it('reads the years whatever their order in the document', async () => {
        const xml = appendedYears(
            {period: Y2025, summaries: [summary('FR', ['GIR1203'])]},
            {period: Y2024, summaries: [summary('FR')]},
        );

        expect(await firings(xml, 'HIST01001')).toHaveLength(1);
    });

    describe('A. appended declarations', () => {
        it('HIST00001 warns about a gap between fiscal years', async () => {
            expect(await firings(appendedYears({period: Y2024}, {period: Y2026}), 'HIST00001')).toHaveLength(1);
            expect(await firings(appendedYears({period: Y2024}, {period: Y2025}), 'HIST00001')).toHaveLength(0);
        });

        it('HIST00002 fails on two declarations of one period', async () => {
            expect(await firings(appendedYears({period: Y2024}, {period: Y2024}), 'HIST00002')).toHaveLength(2);
        });

        it('HIST00003 warns about a change of UPE', async () => {
            expect(await firings(appendedYears({period: Y2024}, {period: Y2025, upe: 'UPE2'}), 'HIST00003')).toHaveLength(1);
        });
    });

    describe('B. safe harbours', () => {
        it('HIST01001 forbids the Transitional CbCR Safe Harbour after a year without it', async () => {
            const xml = appendedYears(
                {period: Y2024, summaries: [summary('FR'), summary('DE', ['GIR1204'])]},
                {period: Y2025, summaries: [summary('FR', ['GIR1203']), summary('DE', ['GIR1204'])]},
            );

            const errors = await firings(xml, 'HIST01001');

            expect(errors).toHaveLength(1);
            expect(errors[0]!.message).toContain('[Jurisdiction=FR]');
            expect(errors[0]!.message).toContain('once out, always out');
        });

        it('HIST01001 lets a jurisdiction absent from earlier years claim it', async () => {
            const xml = appendedYears({period: Y2024, summaries: [summary('DE')]}, {period: Y2025, summaries: [summary('FR', ['GIR1203'])]});

            expect(await firings(xml, 'HIST01001')).toHaveLength(0);
        });

        it('HIST01001 tells sub-groups of one jurisdiction apart', async () => {
            const xml = appendedYears(
                {period: Y2024, summaries: [summary('FR', ['GIR1203']), summary('FR', [], ['JV1'])]},
                {period: Y2025, summaries: [summary('FR', ['GIR1203']), summary('FR', ['GIR1203'], ['JV1'])]},
            );

            const errors = await firings(xml, 'HIST01001');

            expect(errors).toHaveLength(1);
            expect(errors[0]!.message).toContain('[Subgroup TIN=JV1]');
        });

        it('HIST01002 forbids it for a sub-group ETR computed under the GloBE rules earlier', async () => {
            const xml = appendedYears(
                {period: Y2024, jurisdictions: [jurisdiction({subgroup: 'JV1', overall: ''})]},
                {period: Y2025, jurisdictions: [jurisdiction({subgroup: 'JV1', tcsh: true})]},
            );

            expect(await firings(xml, 'HIST01002')).toHaveLength(1);
            expect(await firings(appendedYears(
                {period: Y2024, jurisdictions: [jurisdiction({subgroup: 'JV1', tcsh: true})]},
                {period: Y2025, jurisdictions: [jurisdiction({subgroup: 'JV1', tcsh: true})]},
            ), 'HIST01002')).toHaveLength(0);
        });
    });

    describe('C. elections', () => {
        const withElection = (period: string, elections: string) => ({period, jurisdictions: [jurisdiction({overall: '', elections})]});

        it('HIST02001 keeps the ElectionYear of an election in force', async () => {
            const xml = appendedYears(withElection(Y2024, election('Art3.2.5', true, '2024-12-31')), withElection(Y2025, election('Art3.2.5', true, '2025-12-31')));

            expect(await firings(xml, 'HIST02001')).toHaveLength(1);
        });

        it('HIST02002 forbids dropping a five-year election within five years', async () => {
            const made = withElection(Y2024, election('Art3.2.2', true, '2024-12-31'));

            expect(await firings(appendedYears(made, withElection(Y2025, election('Art3.2.2', false, '2024-12-31', '2025-12-31'))), 'HIST02002')).toHaveLength(1);
            expect(await firings(appendedYears(made, withElection(Y2025, election('Art3.2.2', true, '2024-12-31'))), 'HIST02002')).toHaveLength(0);
            // Annual elections are free to change.
            expect(await firings(appendedYears(withElection(Y2024, '<Art3.2.6>true</Art3.2.6>'), withElection(Y2025, '<Art3.2.6>false</Art3.2.6>')), 'HIST02002')).toHaveLength(0);
        });

        it('HIST02002 ignores a jurisdiction no longer computed under the GloBE rules', async () => {
            const xml = appendedYears(withElection(Y2024, election('Art3.2.2', true, '2024-12-31')), {period: Y2025, jurisdictions: [jurisdiction({tcsh: true})]});

            expect(await firings(xml, 'HIST02002')).toHaveLength(0);
        });

        it('HIST02003 forbids electing again within four years of a revocation, and a revoked GloBE loss election for ever', async () => {
            const revoked = withElection(Y2024, election('Art3.2.8', false, '2019-12-31', '2024-12-31'));

            expect(await firings(appendedYears(revoked, withElection(Y2025, election('Art3.2.8', true, '2025-12-31'))), 'HIST02003')).toHaveLength(1);
            expect(await firings(appendedYears(
                withElection(Y2024, election('Art4.5', false, '2020-12-31', '2024-12-31')),
                {period: '2030-12-31', jurisdictions: [jurisdiction({overall: '', elections: election('Art4.5', true, '2030-12-31')})]},
            ), 'HIST02003')).toHaveLength(1);
        });

        it('HIST02004 forbids a GloBE loss election made after the first return of the jurisdiction', async () => {
            const xml = appendedYears({period: Y2024, jurisdictions: [jurisdiction({overall: ''})]}, withElection(Y2025, election('Art4.5', true, '2025-12-31')));

            expect(await firings(xml, 'HIST02004')).toHaveLength(1);
            expect(await firings(appendedYears(withElection(Y2024, election('Art4.5', true, '2024-12-31')), withElection(Y2025, election('Art4.5', true, '2024-12-31'))), 'HIST02004')).toHaveLength(0);
        });
    });

    describe('D. balances', () => {
        const excessNeg = (prior: number, remaining: number) =>
            `<ExcessNegTaxExpense><PriorYearBalance>${prior}</PriorYearBalance><GeneratedInRFY>0</GeneratedInRFY><UtilizedInRFY>0</UtilizedInRFY><Remaining>${remaining}</Remaining></ExcessNegTaxExpense>`;

        it('HIST03001 chains the excess negative tax expense balance', async () => {
            const y2024 = {period: Y2024, jurisdictions: [jurisdiction({overall: excessNeg(0, 100)})]};

            expect(await firings(appendedYears(y2024, {period: Y2025, jurisdictions: [jurisdiction({overall: excessNeg(90, 90)})]}), 'HIST03001')).toHaveLength(1);
            expect(await firings(appendedYears(y2024, {period: Y2025, jurisdictions: [jurisdiction({overall: excessNeg(100, 100)})]}), 'HIST03001')).toHaveLength(0);
        });

        it('HIST03002 chains the Art. 3.2.1(c) balance', async () => {
            const balance = (start: number, end: number) => election('Art3.2.1.c', true, '2024-12-31', undefined,
                `<QualOwnerIntentBalance>${start}</QualOwnerIntentBalance><Additions>0</Additions><Reductions>0</Reductions><OutstandingBalance>${end}</OutstandingBalance>`);
            const xml = appendedYears({period: Y2024, jurisdictions: [jurisdiction({overall: '', elections: balance(0, 50)})]},
                {period: Y2025, jurisdictions: [jurisdiction({overall: '', elections: balance(40, 40)})]});

            expect(await firings(xml, 'HIST03002')).toHaveLength(1);
        });

        it('HIST03003 chains the UTPR top-up tax carry-forward per jurisdiction', async () => {
            const utpr = (carry: number, carried: number) =>
                `<UTPRAttribution><Attribution><ResCountryCode>DE</ResCountryCode><UTPRTopUpTaxCarryForward>${carry}</UTPRTopUpTaxCarryForward><UTPRTopUpTaxCarriedForward>${carried}</UTPRTopUpTaxCarriedForward></Attribution></UTPRAttribution>`;

            expect(await firings(appendedYears({period: Y2024, utpr: [utpr(0, 30)]}, {period: Y2025, utpr: [utpr(0, 0)]}), 'HIST03003')).toHaveLength(1);
            expect(await firings(appendedYears({period: Y2024, utpr: [utpr(0, 30)]}, {period: Y2025, utpr: [utpr(30, 0)]}), 'HIST03003')).toHaveLength(0);
        });

        it('HIST03004 warns when de minimis prior-year data differ from that year\'s return', async () => {
            const deminimis = (...rows: Array<[string, number]>) => `<JurisdictionSection><Jurisdiction>FR</Jurisdiction><GLoBETax><ETR><ETRStatus><ETRException><Deminimis-SimplifiedNMCECalc><Basis>GIR2901</Basis>${
                rows.map(([y, revenue]) => `<FinancialData><Year>${y}</Year><GlobeRevenue>${revenue}</GlobeRevenue><NetGlobeIncome>1</NetGlobeIncome><FANIL>1</FANIL></FinancialData>`).join('')
            }</Deminimis-SimplifiedNMCECalc></ETRException></ETRStatus></ETR></GLoBETax></JurisdictionSection>`;

            const xml = appendedYears({period: Y2024, jurisdictions: [deminimis([Y2024, 100])]}, {period: Y2025, jurisdictions: [deminimis([Y2025, 120], [Y2024, 999])]});

            expect((await firings(xml, 'HIST03004'))[0]?.message).toContain('GlobeRevenue');
        });

        it('HIST03005 warns when recalculated previous figures differ from that year\'s return', async () => {
            const additional = `<NetGlobeIncome><Total>500</Total></NetGlobeIncome><TopUpTax>10</TopUpTax><AdditionalTopUpTax><NONArt4.1.5><Articles>GIR2401</Articles><Year>${Y2024}</Year>`
                + '<Previous><NetGlobeIncome>400</NetGlobeIncome><AdjustedCoveredTax>0</AdjustedCoveredTax><ETRRate>0</ETRRate><ExcessProfits>0</ExcessProfits><TopUpTaxPercentage>0</TopUpTaxPercentage><TopUpTax>5</TopUpTax></Previous>'
                + '</NONArt4.1.5></AdditionalTopUpTax>';
            const xml = appendedYears({period: Y2024, jurisdictions: [jurisdiction({overall: '<NetGlobeIncome><Total>500</Total></NetGlobeIncome><TopUpTax>5</TopUpTax>'})]},
                {period: Y2025, jurisdictions: [jurisdiction({overall: additional})]});

            expect((await firings(xml, 'HIST03005'))[0]?.message).toContain('NetGlobeIncome');
        });
    });

    describe('E. transition', () => {
        const transition = (year: string) => `<AdjustedCoveredTax><DeferTaxAdjustAmt><Transition><Year>${year}</Year></Transition></DeferTaxAdjustAmt></AdjustedCoveredTax>`;

        it('HIST04001 keeps the Transition Year, which is the first year computed under the GloBE rules', async () => {
            expect(await firings(appendedYears({period: Y2024, jurisdictions: [jurisdiction({overall: transition('2024-12-31')})]},
                {period: Y2025, jurisdictions: [jurisdiction({overall: transition('2025-12-31')})]}), 'HIST04001')).toHaveLength(2);
            expect(await firings(appendedYears({period: Y2024, jurisdictions: [jurisdiction({tcsh: true})]},
                {period: Y2025, jurisdictions: [jurisdiction({overall: transition('2025-12-31')})]}), 'HIST04001')).toHaveLength(0);
        });

        it('HIST04002 keeps the start and reference jurisdiction of the initial international activity', async () => {
            const initial = (start: string) => `<InitialIntActivity><StartDate>${start}</StartDate><ReferenceJurisdiction><ResCountryCode>FR</ResCountryCode><TangibleAssetValue>1</TangibleAssetValue></ReferenceJurisdiction></InitialIntActivity>`;

            expect(await firings(appendedYears({period: Y2024, jurisdictions: [jurisdiction({initial: initial('2024-01-01')})]},
                {period: Y2025, jurisdictions: [jurisdiction({initial: initial('2025-01-01')})]}), 'HIST04002')).toHaveLength(1);
        });
    });

    describe('F. entities and ownership', () => {
        const excludedEntity = (name: string, change: boolean) => `<ExcludedEntity><Name>${name}</Name><Type>GIR1001</Type><Change>${change}</Change></ExcludedEntity>`;

        it('HIST05001 matches an unchanged Excluded Entity with the previous year', async () => {
            expect(await firings(appendedYears({period: Y2024}, {period: Y2025, excluded: [excludedEntity('Pension fund', false)]}), 'HIST05001')).toHaveLength(1);
            expect(await firings(appendedYears({period: Y2024, excluded: [excludedEntity('Pension fund', true)]},
                {period: Y2025, excluded: [excludedEntity('Pension fund', false)]}), 'HIST05001')).toHaveLength(0);
        });

        it('HIST05002 requires an OwnershipChange for a changed or new CE', async () => {
            const y2024 = {period: Y2024, ces: [ce({tin: 'CE1'})]};

            expect((await firings(appendedYears(y2024, {period: Y2025, ces: [ce({tin: 'CE1', statuses: ['GIR310']})]}), 'HIST05002'))[0]?.message).toContain('GlobeStatus');
            expect((await firings(appendedYears(y2024, {period: Y2025, ces: [ce({tin: 'CE1', owners: [['UPE1', 0.6]]})]}), 'HIST05002'))[0]?.message).toContain('Ownership');
            expect((await firings(appendedYears(y2024, {period: Y2025, ces: [ce({tin: 'CE1'}), ce({tin: 'CE2'})]}), 'HIST05002'))[0]?.message).toContain('joined the group');
            expect(await firings(appendedYears(y2024, {period: Y2025, ces: [ce({tin: 'CE1', statuses: ['GIR310'], changes: ownershipChange('2025-06-30', 'GIR701')})]}), 'HIST05002')).toHaveLength(0);
            expect(await firings(appendedYears(y2024, {period: Y2025, unreported: true, ces: [ce({tin: 'CE1', owners: [['UPE1', 0.6]]})]}), 'HIST05002')).toHaveLength(0);
        });

        it('HIST05003 warns about a CE leaving without an OwnershipChange', async () => {
            expect(await firings(appendedYears({period: Y2024, ces: [ce({tin: 'CE1'})]}, {period: Y2025}), 'HIST05003')).toHaveLength(1);
            expect(await firings(appendedYears({period: Y2024, ces: [ce({tin: 'CE1', changes: ownershipChange('2024-06-30', 'GIR701')})]}, {period: Y2025}), 'HIST05003')).toHaveLength(0);
        });

        it('HIST05004 allows UnreportChangeCorpStr only for changes without effect on the computations', async () => {
            const y2024 = {period: Y2024, ces: [ce({tin: 'CE1'})], jurisdictions: [jurisdiction({overall: ''})]};
            const unreported = (...ces: string[]) => ({period: Y2025, unreported: true, ces, jurisdictions: [jurisdiction({overall: ''})]});

            // A wholly-owned reshuffle: allowed.
            expect(await firings(appendedYears(y2024, unreported(ce({tin: 'CE1', owners: [['CE9', 1]]}))), 'HIST05004')).toHaveLength(0);
            expect(await firings(appendedYears(y2024, unreported(ce({tin: 'CE1', statuses: ['GIR313']}))), 'HIST05004')).toHaveLength(1);
            expect(await firings(appendedYears(y2024, unreported(ce({tin: 'CE1', country: 'DE'}))), 'HIST05004')).toHaveLength(1);
            expect(await firings(appendedYears(y2024, {...unreported(ce({tin: 'CE1'}), ce({tin: 'CE2'})), jurisdictions: [jurisdiction({overall: '<TopUpTax>10</TopUpTax>'})]}), 'HIST05004')).toHaveLength(1);
            const ltce = '<LowTaxJurisdiction><TopUpTaxAmount>10</TopUpTaxAmount><LTCE><TIN>CE1</TIN></LTCE></LowTaxJurisdiction>';
            expect(await firings(appendedYears(y2024, {...unreported(ce({tin: 'CE1', owners: [['UPE1', 0.6]]})), jurisdictions: [jurisdiction({overall: '', ltce})]}), 'HIST05004')).toHaveLength(1);
        });

        it('HIST05006 warns when UnreportChangeCorpStr is true and ownership changes are reported anyway', async () => {
            const changed = ce({tin: 'CE1', changes: ownershipChange('2025-06-30', 'GIR701')});

            expect((await firings(appendedYears({period: Y2025, unreported: true, ces: [changed, ce({tin: 'CE2'})]}), 'HIST05006'))[0]?.message).toContain("for CE TIN 'CE1'");
            expect(await firings(appendedYears({period: Y2025, unreported: false, ces: [changed]}), 'HIST05006')).toHaveLength(0);
            expect(await firings(appendedYears({period: Y2025, unreported: true, ces: [ce({tin: 'CE1'})]}), 'HIST05006')).toHaveLength(0);
        });

        it('HIST05007 warns about a CE renamed under the same TIN', async () => {
            const renamed = await firings(appendedYears({period: Y2024, ces: [ce({tin: 'CE1', name: 'Alpha'})]}, {period: Y2025, ces: [ce({tin: 'CE1', name: 'Beta'})]}), 'HIST05007');

            expect(renamed).toHaveLength(1);
            expect(renamed[0]!.message).toContain("CE TIN 'CE1' is named 'Beta', but 'Alpha' in 2024-12-31");
            expect(await firings(appendedYears({period: Y2024, ces: [ce({tin: 'CE1'})]}, {period: Y2025, ces: [ce({tin: 'CE1'})]}), 'HIST05007')).toHaveLength(0);
        });

        it('names CEs by TIN in the messages', async () => {
            const errors = await firings(appendedYears({period: Y2024, ces: [ce({tin: 'CE1'})]}, {period: Y2025, ces: [ce({tin: 'CE1', statuses: ['GIR310']})]}), 'HIST05002');

            expect(errors[0]!.message).toContain("CE TIN 'CE1' changed since 2024-12-31");
            expect(errors[0]!.message).not.toContain('Entity CE1');
        });

        it('HIST05005 warns when the PreGlobeStatus does not match the previous status', async () => {
            const y2024 = {period: Y2024, ces: [ce({tin: 'CE1'})]};

            expect(await firings(appendedYears(y2024, {period: Y2025, ces: [ce({tin: 'CE1', statuses: ['GIR310'], changes: ownershipChange('2025-06-30', 'GIR713')})]}), 'HIST05005')).toHaveLength(1);
            expect(await firings(appendedYears(y2024, {period: Y2025, ces: [ce({tin: 'CE1'}), ce({tin: 'CE2', changes: ownershipChange('2025-06-30', 'GIR721')})]}), 'HIST05005')).toHaveLength(0);
            expect(await firings(appendedYears(y2024, {period: Y2025, ces: [ce({tin: 'CE1'}), ce({tin: 'CE2', changes: ownershipChange('2025-06-30', 'GIR701')})]}), 'HIST05005')).toHaveLength(1);
        });
    });
});
