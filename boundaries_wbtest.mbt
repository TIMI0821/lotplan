///|
test "exact total exceeds JS safe integer range" {
  let p = {
    ..base(),
    demand: 1000000,
    limit: 1000000,
    price: 100000000,
    setup: 1,
    capacity: 0,
  }
  let problem : Problem = { initial: 0, periods: Array::make(101, p), }
  let result = analyze(problem)
  assert_eq(result.plan.total, 10100000000000101L)
  assert_eq(result.impacts[100].skip, None)
  guard! ToJson::to_json(result.plan) is { "total": "10100000000000101", .. }
}

///|
test "pack exceeds state width and receipts overflow storage" {
  let p = {
    ..base(),
    pack: 1000000,
    demand: 1000000,
    limit: 1000000,
    capacity: 0,
  }
  assert_eq(solve({ initial: 0, periods: [p], }).entries[0].order, 1000000)
  let bad = { ..p, demand: 0, receipts: 1, }
  guard! (Ok(solve({ initial: 0, periods: [bad], })) catch { e => Err(e) })
    is Err(Blocked(0, 0, 0))
}

///|
test "unreachable minimum permits skipping and tied decisions stay stable" {
  let p = { ..base(), setup: 0, price: 0, holding: 0, }
  let a = analyze({ initial: 0, periods: [p, p], })
  assert_eq(a.plan.entries[1].order, 0)
  assert_eq(a.impacts[1], { skip: Some(0L), buy: Some(0L), })
  let b = analyze({ initial: 2, periods: [{ ..p, minimum: 9, }], })
  assert_eq(b.impacts[0].buy, None)
}

///|
test "frontier respects memory guard before allocating" {
  let p = { ..base(), capacity: 10000, }
  let problem : Problem = { initial: 0, periods: Array::make(30, p), }
  guard! (Ok(frontier(problem, 30)) catch { e => Err(e) })
    is Err(Invalid(-1, _))
}

///|
test "reject unexpected JSON structure, duplicates and unsigned fractions" {
  let problem : Problem = { initial: 0, periods: [base()], }
  let text = ToJson::to_json(problem).stringify()
  for
    bad in [
      text.replace(old=":0", new=":0.0"),
      text.replace(old=":0", new=":1e0"),
      text.replace(old="{", new="{\"other\":0,"),
      text.replace(old=":0", new=":0,\"initial\":1"),
      "not-json",
    ] {
    guard! request(bad, "solve", "") is { "error": "invalid", .. }
  }
}
