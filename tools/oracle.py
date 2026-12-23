"""Independent exhaustive reference. Run after moon build --release --target js."""
from itertools import product
import json
from pathlib import Path
from random import Random
import subprocess

ROOT = Path(__file__).resolve().parents[1]
CLI = ROOT / "_build/js/release/build/cmd/lotplan/lotplan.js"


def run(problem, mode, *args):
    proc = subprocess.run(["node", str(CLI), mode, *args], text=True,
                          input=json.dumps(problem), capture_output=True, timeout=10)
    data = json.loads(proc.stdout)
    assert proc.returncode == (2 if "error" in data else 0), proc
    return data


def replay(problem, orders):
    stock = problem["initial"]
    total = 0
    for p, q in zip(problem["periods"], orders, strict=True):
        if q and (q < p["minimum"] or q > p["limit"] or q % p["pack"]):
            return None
        stock += p["receipts"] + q - p["demand"]
        if not p["safety"] <= stock <= p["capacity"]:
            return None
        total += q*p["price"] + (p["setup"] if q else 0) + stock*p["holding"]
    return total


def check(problem):
    periods = problem["periods"]
    options = [[0] + [q for q in range(1, p["limit"]+1)
                      if q >= p["minimum"] and q % p["pack"] == 0] for p in periods]
    feasible = [(c, qs) for qs in product(*options)
                if (c := replay(problem, qs)) is not None]
    result = run(problem, "analyze")
    front = run(problem, "frontier", str(len(periods)))["result"]
    if not feasible:
        assert result["error"] == "blocked" and not front, problem
        return 0
    best = min(feasible)[0]
    data = result["result"]
    for plan in [data["plan"]] + [f["plan"] for f in front]:
        orders = tuple(e["order"] for e in plan["entries"])
        assert (int(plan["total"]), orders) in feasible, problem
    assert int(data["plan"]["total"]) == best, problem
    for i, impact in enumerate(data["impacts"]):
        for key in ("skip", "buy"):
            minimum = min((c for c, qs in feasible if bool(qs[i]) == (key == "buy")), default=None)
            assert impact[key] == (None if minimum is None else str(minimum-best)), (problem, i)
    expected = []
    for k in range(len(periods)+1):
        cost = min((c for c, qs in feasible if sum(map(bool, qs)) == k), default=None)
        if cost is not None and (not expected or cost < expected[-1][1]):
            expected.append((k, cost))
    assert [(f["count"], int(f["plan"]["total"])) for f in front] == expected, problem
    return 1


rng = Random(20261223)
r = rng.randrange
sample = json.loads((ROOT / "examples/cartons.json").read_text())
check(sample)
assert run(sample, "evaluate", "[16,24,0,32,0,0]")["result"]["total"] == "9896"
assert run(sample, "evaluate", "[0]")["error"] == "invalid"
passed = 0
for i in range(100):
    periods = [dict(demand=r(6), receipts=r(4), minimum=r(5), limit=r(10),
                    pack=r(1, 5), safety=r(3), capacity=r(3, 10), price=r(10),
                    setup=r(8), holding=r(4)) for _ in range(r(1, 6))]
    passed += check(dict(initial=r(8), periods=periods))
print(f"Exact matches: sample + 100 generated ({passed} feasible, {100-passed} blocked)")
shutdown = run(sample, "replan", "[null,null,null,0,null,null]")["result"]
assert shutdown["total"] == "10308" and shutdown["entries"][3]["order"] == 0
