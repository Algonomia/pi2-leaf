import type {INationalPipeline} from "../../OECD-GIR/reports";

export type TNamedGir = {readonly name: string; readonly xml: string};

export function toOecdGir(national: Pick<INationalPipeline, 'toOecd'>, gir: TNamedGir): TNamedGir {
    return {name: gir.name, xml: national.toOecd(gir.xml)};
}
