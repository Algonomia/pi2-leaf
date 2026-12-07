// The package ships no type declarations (CommonJS: module.exports = findCircuits).
declare module "elementary-circuits-directed-graph" {
    /** Johnson's algorithm: every elementary circuit of the graph given as adjacency lists. */
    export default function findCircuits(edges: number[][], cb?: (circuit: number[]) => void): number[][];
}
