import type {Matrix} from "mathjs";

import findCircuits from "elementary-circuits-directed-graph";
import {forEachEntry} from "./matrix.ts";

export class ElementaryCircuitsDirected {

    public static getCircuits(adjacentMatrix: Matrix): number[][] {
        const adjacencyList: number[][] = [];
        forEachEntry(adjacentMatrix, (value, index) => {
            if (value !== 0) {
                if (!adjacencyList[index[0]]) {
                    adjacencyList[index[0]] = [index[1]];
                } else {
                    adjacencyList[index[0]].push(index[1]);
                }
            }
        }, true);
        return findCircuits(adjacencyList);
    }

}
