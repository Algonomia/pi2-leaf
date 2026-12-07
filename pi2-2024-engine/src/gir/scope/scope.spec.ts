import {describe, it, expect} from "vitest";
import {Scope} from "./scope.ts";
import scopeJson from "../../../test/fixtures/scope.json" with {type: "json"}

describe("Scope part tests", function() {

    it("should parse json and fill entityList", function() {
        const scopeHandler = new Scope(scopeJson as any);
        expect(scopeHandler.numberOfEntities()).toBeGreaterThan(1);
    });


});
