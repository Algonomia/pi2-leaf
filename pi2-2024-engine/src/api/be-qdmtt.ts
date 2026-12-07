import {getBeQdmttOut} from "../be-qdmtt/be-qdmtt.ts";
import type {GirComputation} from "./gir.ts";

import type {Pi2Input} from "./input.ts";

// Belgian QDMTT: built on top of the GIR computation, read-only on it.
export function computeBeQdmtt(body: Pi2Input, gir: GirComputation) {
    return getBeQdmttOut(body, gir.tutComputation);
}
