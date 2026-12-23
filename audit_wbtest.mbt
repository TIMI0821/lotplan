///|
test "manual plan with fixed receipt and integer costs" {
  let p = base()
  let problem : Problem = {
    initial: 0,
    periods: [{ ..p, minimum: 3, pack: 2, }, { ..p, receipts: 1, }],
  }
  let plan = evaluate(problem, [4, 0])
  assert_eq(plan.total, 20L)
  assert_eq(plan.entries[1].closing, 1)
  for orders in [[2, 0], [3, 0], [4], [0, 0], [10, 0], [4, -1]] {
    guard! (Some(evaluate(problem, orders)) catch { _ => None }) is None
  }
}
