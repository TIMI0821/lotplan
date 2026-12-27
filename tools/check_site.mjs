import { readFileSync } from "node:fs";
import { runInNewContext } from "node:vm";
import assert from "node:assert/strict";

// Execute exactly the built static asset, in a browser-like global scope without Node APIs.
const scope = { window: {} };
runInNewContext(readFileSync("_build/site/engine.js", "utf8"), scope);
const { cartons, deliveries } = scope.window.samples;
function run(p, mode, arg = "") {
  return JSON.parse(scope.lotplanRequest(JSON.stringify(p), mode, arg));
}
const a = run(cartons, "analyze").result;
assert.equal(a.plan.total, "9000");
assert.equal(a.impacts[3].skip, "1308");
assert.equal(run(cartons, "evaluate", "[16,24,0,32,0,0]").result.total, "9896");
cartons.periods[3].limit = 0;
assert.equal(run(cartons, "solve").result.total, "10308");
cartons.periods[0].limit = 0;
assert.equal(run(cartons, "solve").error, "blocked");
assert.deepEqual(
  run(deliveries, "frontier", "3").result.map((c) => c.plan.total),
  ["24", "20", "18"],
);
console.log("Site engine and both packaged examples passed");
