///|
/// A cost-efficient trade-off between receiving events and money.
#derive(Debug, Eq, ToJson)
pub(all) struct Choice {
  count : Int32
  plan : Plan
}

///|
/// Return strictly improving plans in increasing order count up to max_orders.
/// A feasible base problem may have no solution within this budget.
pub fn frontier(
  problem : Problem,
  max_orders : Int32,
) -> Array[Choice] raise PlanError {
  let n = validate(problem) + 1
  let horizon = problem.periods.length()
  if max_orders < 0 || max_orders > horizon {
    raise Invalid(-1, "order budget outside horizon")
  }
  if n * horizon > 4000000 / (max_orders + 1) {
    raise Invalid(-1, "frontier state budget exceeded")
  }
  let mut rows = [Array::make(n, Inf)]
  rows[0][problem.initial] = 0L
  let trace : Array[Array[Array[Int32]]] = []
  for t, p in problem.periods {
    let links = []
    let next = []
    for k in 0..<=(t + 1).min(max_orders) {
      // Buying uses the previous count layer. Skipping stays in this layer.
      let (cost, parent) = if k == 0 {
        (Array::make(n, Inf), Array::make(n, -1))
      } else {
        transition(rows[k - 1], p, positive_only=true)
      }
      for y in 0..<n {
        if y < p.safety || y > p.capacity {
          cost[y] = Inf
          continue
        }
        let x = y + p.demand - p.receipts
        if k < rows.length() && x >= 0 && x < n && rows[k][x] <= cost[y] {
          cost[y] = rows[k][x]
          parent[y] = x
        }
        if cost[y] != Inf {
          cost[y] += y.to_int64() * p.holding.to_int64()
        }
      }
      links.push(parent)
      next.push(cost)
    }
    trace.push(links)
    rows = next
  }
  let out = []
  let mut best = Inf
  for k, row in rows {
    let mut stock = -1
    for y, value in row {
      if value < best {
        stock = y
        best = value
      }
    }
    if stock < 0 {
      continue
    }
    let orders = Array::make(horizon, 0)
    let mut count = k
    for t = horizon - 1; t >= 0; t = t - 1 {
      let p = problem.periods[t]
      let x = trace[t][count][stock]
      orders[t] = stock + p.demand - p.receipts - x
      if orders[t] > 0 {
        count -= 1
      }
      stock = x
    }
    out.push({ count: k, plan: evaluate(problem, orders), })
  }
  out
}
