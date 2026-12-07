// A real LU GIR is a namespace-less MyGuichet envelope wrapping GLOBE_OECD, while the rules are
// written against the OECD namespaces.
export class LuToOecdTransformer {
    private static readonly STF_ELEMENTS = ['DocTypeIndic', 'DocRefId', 'CorrDocRefId'] as const;
    private static readonly GLOBE_NS = 'urn:oecd:ties:globe:v2';
    private static readonly STF_NS = 'urn:oecd:ties:globestf:v5';
    private static readonly XML_DECL = '<?xml version="1.0" encoding="UTF-8"?>\n';

    static run(xml: string): string {
        if (/<(?:\w+:)?GLOBE_OECD\b[^>]*\sxmlns/.test(xml)) {
            return xml;
        }
        const match = /<GLOBE_OECD\b[\s\S]*<\/GLOBE_OECD\s*>/.exec(xml);
        if (!match) {
            return xml;
        }
        let globe = match[0].replace(
            /<GLOBE_OECD\b/,
            `<GLOBE_OECD xmlns="${this.GLOBE_NS}" xmlns:stf="${this.STF_NS}"`,
        );
        for (const name of this.STF_ELEMENTS) {
            globe = globe
                .replace(new RegExp(`<${name}\\b`, 'g'), `<stf:${name}`)
                .replace(new RegExp(`</${name}>`, 'g'), `</stf:${name}>`);
        }
        return this.XML_DECL + globe;
    }
}
