///|
test "order budget removes dominated schedules" {
  let p = { ..base(), setup: 0, }
  let problem : Problem = { initial: 0, periods: [p, p, p], }
  let options = frontier(problem, 3)
  assert_eq(options.map(fn(x) { x.plan.total }), [24L, 20L, 18L])
  assert_eq(frontier(problem, 0).length(), 0)
  assert_eq(frontier({ ..problem, initial: 6, }, 3).length(), 1)
  assert_eq(frontier({ ..problem, initial: 6, }, 0)[0].count, 0)
}
