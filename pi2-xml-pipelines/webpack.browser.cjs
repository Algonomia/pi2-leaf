const {createBrowserConfig} = require('@algonomia/xml-core/webpack');

module.exports = createBrowserConfig({root: __dirname, uniqueName: 'pi2-xml-pipelines', xmlCore: 'dist'});
