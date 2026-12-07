import {computeGir} from "./gir.ts";
import {computeBeQdmtt} from "./be-qdmtt.ts";
import type {EngineOptions} from "./options.ts";
import type {Pi2Input} from "./input.ts";

export async function computeAll(body: Pi2Input, options: EngineOptions = {}) {
    const gir = await computeGir(body, options);
    const beQdmtt = await computeBeQdmtt(body, gir);
    return {...gir.out, ...beQdmtt};
}
