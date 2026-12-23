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

///|
test "replan with locked purchases and shutdowns" {
  let p = base()
  let problem : Problem = { initial: 0, periods: [p, p, p], }
  let result = replan(problem, [Some(2), None, Some(0)])
  assert_eq(result.entries.map(fn(e) { e.order }), [2, 4, 0])
  guard! (Ok(replan(problem, [Some(0), None, None])) catch { e => Err(e) })
    is Err(Blocked(0, _, _))
  guard! (Ok(replan(problem, [Some(9), None, None])) catch { e => Err(e) })
    is Err(Invalid(0, _))
}
