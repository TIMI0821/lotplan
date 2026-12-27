///|
fn document() -> String {
  (
    #|{"initial":0,"periods":[{"demand":2,"receipts":0,"minimum":2,"limit":8,"pack":2,"safety":0,"capacity":8,"price":3,"setup":5,"holding":1}]}
  )
}

///|
test "public request distinguishes missing mode and impossible demand" {
  guard! @lotplan.request(document(), "unknown", "")
    is { "error": "invalid", .. }
  guard! @lotplan.request(document(), "replan", "[0]")
    is { "error": "blocked", "period": 0, .. }
}

///|
test "reject malformed and impossible locks" {
  for arg in ["[]", "[true]", "[3]", "[1.0]", "[-2]", "{}"] {
    guard! @lotplan.request(document(), "replan", arg)
      is { "error": "invalid", .. }
  }
}

///|
test "frontier returns an empty list for inadequate budget" {
  guard! @lotplan.request(document(), "frontier", "0") is { "result": [], .. }
  guard! @lotplan.request(document(), "frontier", "1")
    is { "result": [{ "count": 1, "plan": { "total": "11", .. }, .. }], .. }
}

///|
test "forced purchase costs and infeasible skip are unambiguous in JSON" {
  guard! @lotplan.request(document(), "analyze", "")
    is { "result": { "impacts": [{ "skip": Null, "buy": "0", .. }], .. }, .. }
}

///|
test "invalid replay cannot contaminate the next request" {
  guard! @lotplan.request(document(), "evaluate", "[10]")
    is { "error": "invalid", .. }
  guard! @lotplan.request(document(), "evaluate", "[2]")
    is { "result": { "total": "11", .. }, .. }
}
