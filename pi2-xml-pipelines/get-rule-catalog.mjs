const m = await import('./dist/node/index.js');

// Each pipeline applies zero or more Schematron rule sets. List the catalogs
// for the rule sets each pipeline runs; a source pipeline runs its nation's.
const oecd = [m.OECDRulesCatalog, m.CoherenceCatalog];
const catalogs = {
    'gir-oecd': oecd,
    'gir-oecd-fr': [...oecd, m.FrRulesCatalog],
    'gir-oecd-li': [...oecd, m.LiRulesCatalog],
    'gir-oecd-uk': [...oecd, m.UkRulesCatalog],
    'gir-lu-oecd': [...oecd, m.LuRulesCatalog],
    'gir-oecd-lu': [...oecd, m.LuRulesCatalog],
    'qdmtt-be': [m.QdmttBeRulesCatalog],
};
for (const nation of ['fr', 'li', 'uk', 'lu']) {
    catalogs[`gir-source-${nation}`] = catalogs[`gir-oecd-${nation}`];
}
catalogs['qdmtt-be-source'] = catalogs['qdmtt-be'];
catalogs['gir-multi-year'] = [m.MultiYearCatalog];

const name = process.argv[2]?.toLowerCase();

if (!name || !(name in catalogs)) {
    console.error('Usage: node get-rule-catalog.mjs <pipeline>');
    console.error('Pipelines: ' + Object.keys(catalogs).join(', '));
    process.exit(1);
}

try {
    const catalog = catalogs[name].reduce((acc, c) => ({...acc, ...c.run()}), {});
    console.log(JSON.stringify(catalog, null, 4));
} catch (e) {
    console.error('Failed to get rules catalog:', e);
    process.exit(1);
}
