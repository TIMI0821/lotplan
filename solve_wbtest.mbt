///|
test "consolidate to save a setup and prebuy before outage" {
  let p = base()
  let plan = solve({ initial: 0, periods: [p, p], })
  assert_eq(plan.total, 19L)
  assert_eq(plan.entries[0].order, 4)
  let other = solve({
    initial: 1,
    periods: [{ ..p, pack: 3, minimum: 4, }, { ..p, limit: 0, }],
  })
  assert_eq(other.entries[0].order, 6)
}

///|
test "a gap between feasible lots blocks the exact target" {
  let p = base()
  guard! (Ok(
      solve({
        initial: 0,
        periods: [{ ..p, pack: 4, demand: 0, }, { ..p, limit: 0, capacity: 0, }],
      }),
    ) catch {
      e => Err(e)
    })
    is Err(Blocked(1, 0, 8))
}
