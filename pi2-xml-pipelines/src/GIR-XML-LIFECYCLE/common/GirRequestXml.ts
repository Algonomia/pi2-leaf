const _FAILURE_CODE = /^Q\{urn:algoreg:gir-tools:v1\}(\w+)$/;

const _XML_ESCAPES: Readonly<Record<string, string>> = {
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', '\r': '&#13;', '\n': '&#10;', '\t': '&#9;',
};

export function escapeXml(text: string): string {
    return text.replace(/[&<>"\r\n\t]/g, character => _XML_ESCAPES[character] ?? character);
}

export function failureCodeOf(error: unknown): string | undefined {
    const code = String((error as {code?: unknown}).code);
    return _FAILURE_CODE.exec(code)?.[1];
}
