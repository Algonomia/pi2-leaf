const {createNodeConfig} = require('@algonomia/xml-core/webpack');

module.exports = createNodeConfig({root: __dirname, uniqueName: 'pi2-xml-pipelines', xmlCore: 'dist'});
