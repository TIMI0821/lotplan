///|
fn cycle(n : Int32) -> Problem {
  let p = base()
  {
    initial: 40,
    periods: Array::makei(n, fn(i) {
      {
        ..p,
        demand: 40 + 4 * (i % 6),
        minimum: 20,
        limit: 120,
        pack: 4,
        safety: 20,
        capacity: 1000,
        setup: 300,
        holding: 2,
        price: 100 + 17 * i % 31,
      }
    }),
  }
}

///|
test "365-day horizon: balance, total, outages and replay" {
  let problem = cycle(365)
  let a = analyze(problem)
  assert_eq(a.plan.total, 2038660L)
  assert_eq(a.plan, solve(problem))
  assert_eq(evaluate(problem, a.plan.entries.map(fn(e) { e.order })), a.plan)
  assert_eq(a.impacts[0].skip, None)
  for day in [182, 364] {
    let locks = Array::make(365, None)
    locks[day] = Some(0)
    let alternative = replan(problem, locks)
    assert_eq(a.impacts[day].skip, Some(alternative.total - a.plan.total))
  }
}

///|
test "52-week frontier is strictly improving and reaches unrestricted optimum" {
  let problem = cycle(52)
  let choices = frontier(problem, 52)
  assert_eq(choices.length(), 3)
  for i, c in choices {
    let orders = c.plan.entries.map(fn(e) { e.order })
    assert_eq(orders.filter(fn(q) { q > 0 }).length(), c.count)
    assert_eq(evaluate(problem, orders), c.plan)
    if i > 0 {
      assert_true(choices[i - 1].count < c.count)
      assert_true(choices[i - 1].plan.total > c.plan.total)
    }
  }
  assert_eq(choices[2].plan.total, 287188L)
  assert_eq(choices[2].plan.total, solve(problem).total)
}

///|
test "consecutive blackouts require prebuying exactly enough for clearance" {
  let p = base()
  let off = { ..p, limit: 0, }
  let a = solve({ initial: 0, periods: [p, off, off, { ..off, capacity: 0, }], })
  assert_eq(a.entries.map(fn(e) { e.order }), [8, 0, 0, 0])
}

///|
test "committed purchases survive joint shutdowns without changing inputs" {
  let p = base()
  let problem : Problem = { initial: 0, periods: [p, p, p, p, p], }
  let original = solve(problem)
  let fixed = replan(problem, [Some(4), Some(0), Some(6), None, Some(0)])
  assert_eq(fixed.entries.map(fn(e) { e.order }), [4, 0, 6, 0, 0])
  assert_eq(solve(problem), original)
}

///|
test "a forced lot can make a later warehouse cap impossible" {
  let p = base()
  guard! (Ok(
      replan({ initial: 0, periods: [p, { ..p, capacity: 0, }], }, [
        Some(8),
        None,
      ]),
    ) catch {
      e => Err(e)
    })
    is Err(Blocked(1, 6, 6))
}

///|
test "early free delivery covers demand without any new purchase" {
  let p = { ..base(), receipts: 6, }
  let problem : Problem = { initial: 0, periods: [p, base(), base()], }
  let a = frontier(problem, 0)
  assert_eq(a[0].plan.total, 6L)
  assert_eq(a[0].count, 0)
}

///|
test "extreme price spread outweighs an extra holding charge" {
  let p = { ..base(), price: 0, holding: 1000000, }
  let a = solve({ initial: 0, periods: [p, { ..p, price: 100000000, }], })
  assert_eq(a.entries[0].order, 4)
  assert_eq(a.total, 2000005L)
}

///|
test "setup at the break-even point admits both schedules" {
  let p = { ..base(), setup: 2, }
  let a = analyze({ initial: 0, periods: [p, p], })
  assert_eq(a.impacts[1], { buy: Some(0L), skip: Some(0L), })
  assert_eq(frontier({ initial: 0, periods: [p, p], }, 2).length(), 1)
}

///|
test "pack alignment changes with the period and incoming receipts" {
  let p = base()
  let a = solve({
    initial: 0,
    periods: [
      { ..p, pack: 3, minimum: 4, limit: 6, },
      { ..p, receipts: 1, pack: 5, demand: 10, capacity: 0, },
    ],
  })
  assert_eq(a.entries.map(fn(e) { e.order }), [6, 5])
}

///|
test "ignored mandatory receipts cannot be discarded to force clearance" {
  let p = { ..base(), capacity: 0, receipts: 3, }
  guard! (Ok(solve({ initial: 0, periods: [p], })) catch { e => Err(e) })
    is Err(Blocked(0, 0, 0))
}

///|
test "frontier budget zero and an invalid horizon budget differ" {
  let problem : Problem = { initial: 0, periods: [base()], }
  assert_eq(frontier(problem, 0).length(), 0)
  guard! (Ok(frontier(problem, 2)) catch { e => Err(e) }) is Err(Invalid(-1, _))
}

///|
test "lock array must cover every period" {
  let problem : Problem = { initial: 0, periods: [base()], }
  guard! (Ok(replan(problem, [])) catch { e => Err(e) }) is Err(Invalid(-1, _))
}

///|
test "all-free replan matches solve across different horizons" {
  for n in 1..<=20 {
    let problem = cycle(n)
    assert_eq(replan(problem, Array::make(n, None)), solve(problem))
  }
}

///|
test "replanning every possible single closure agrees with suffix analysis" {
  for seed in 0..<40 {
    let p = base()
    let problem : Problem = {
      initial: seed % 4,
      periods: Array::makei(5, fn(i) {
        {
          ..p,
          demand: 1 + (seed + i) % 3,
          price: (seed * 13 + i * 7) % 19,
          setup: seed % 7,
          holding: i % 3,
          pack: 1 + i % 3,
        }
      }),
    }
    let a = analyze(problem)
    for i in 0..<5 {
      let locks = Array::make(5, None)
      locks[i] = Some(0)
      let delta = Some(replan(problem, locks).total - a.plan.total) catch {
        Blocked(_, _, _) => None
        e => raise e
      }
      assert_eq(delta, a.impacts[i].skip)
    }
  }
}
