// Release JS end-to-end latency, excluding process startup and fixture creation.
import { performance } from "node:perf_hooks";
import { cpus, platform, arch } from "node:os";
import assert from "node:assert/strict";
import "../_build/js/release/build/cmd/browser/browser.js";

const runs = 21;
const scenarios = [
  [52, "solve", "287188"],
  [52, "analyze", "287188"],
  [52, "frontier", "287188"],
  [365, "solve", "2038660"],
  [365, "analyze", "2038660"],
];
console.log(platform(), arch(), cpus()[0]?.model, process.version);
console.log("periods  mode      median_ms  p95_ms  total");
for (const [n, mode, expected] of scenarios) {
  const input = JSON.stringify({
    initial: 40,
    periods: Array.from({ length: n }, (_, i) => ({
      demand: 40 + 4 * (i % 6),
      receipts: 0,
      minimum: 20,
      limit: 120,
      pack: 4,
      safety: 20,
      capacity: 1000,
      setup: 300,
      holding: 2,
      price: 100 + ((17 * i) % 31),
    })),
  });
  const times = [];
  for (let i = -5; i < runs; i++) {
    const start = performance.now();
    const result = JSON.parse(
      globalThis.lotplanRequest(input, mode, String(n)),
    ).result;
    const elapsed = performance.now() - start;
    const plan =
      mode === "frontier" ? result.at(-1).plan : (result.plan ?? result);
    assert.equal(plan.total, expected);
    assert.equal(plan.entries.length, n);
    if (i >= 0) times.push(elapsed);
  }
  times.sort((a, b) => a - b);
  console.log(
    n,
    mode,
    times[10].toFixed(3),
    times[Math.ceil(0.95 * runs) - 1].toFixed(3),
    expected,
  );
}
