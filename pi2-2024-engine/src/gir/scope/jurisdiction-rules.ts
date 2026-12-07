import {type Election, IDTypeRules} from './scope.interface.ts';

// Derives the applicable Pillar Two rules for a jurisdiction from its declared
// charging-rule inputs. Each flag maps to one GIR code; when none are set the
// jurisdiction has no charging rule and defaults to GIR205.
export function getElectionRules(election: Election | undefined): IDTypeRules[] {
    const rules: IDTypeRules[] = [];
    if (election?.has_QIIR_other_jurisdictions) { rules.push(IDTypeRules.GIR201); }
    if (election?.has_QIIR_all_jurisdictions)   { rules.push(IDTypeRules.GIR202); }
    if (election?.has_QUTPR)                     { rules.push(IDTypeRules.GIR203); }
    if (election?.has_QDMTT)                     { rules.push(IDTypeRules.GIR204); }
    return rules.length > 0 ? rules : [IDTypeRules.GIR205];
}
