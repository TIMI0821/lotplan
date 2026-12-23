///|
/// Extra cost when the period is forced closed or forced to order.
/// None means the corresponding policy is infeasible.
#derive(Debug, Eq)
pub(all) struct Impact {
  skip : Int64?
  buy : Int64?
}

///|
#derive(Debug, ToJson)
pub(all) struct Analysis {
  plan : Plan
  impacts : Array[Impact]
}

///|
fn penalty(cost : Int64, total : Int64) -> Int64? {
  if cost == Inf {
    None
  } else {
    Some(cost - total)
  }
}

///|
/// Compute all single-period interventions with one backward sweep.
pub fn analyze(problem : Problem) -> Analysis raise PlanError {
  let history = []
  let plan = forward(problem, Some(history))
  let n = history[0].length()
  let b = n - 1
  let impacts : Array[Impact] = Array::make(history.length(), {
    skip: None,
    buy: None,
  })
  let future = Array::make(n, 0L)
  for t = history.length() - 1; t >= 0; t = t - 1 {
    let p = problem.periods[t]
    // Reflect y and x so (B-x)+shift-(B-y) is again q.
    let reversed = Array::make(n, Inf)
    for y in p.safety..<=p.capacity {
      if future[y] != Inf {
        reversed[b - y] = future[y] + p.holding.to_int64() * y.to_int64()
      }
    }
    let (buy, _) = transition(reversed, p, positive_only=true)
    let mut closed = Inf
    let mut open_cost = Inf
    for x, prior in history[t] {
      let y = x + p.receipts - p.demand
      let skip = if y >= 0 && y < n { reversed[b - y] } else { Inf }
      future[x] = skip.min(buy[b - x])
      if prior != Inf {
        closed = closed.min(prior + skip)
        open_cost = open_cost.min(prior + buy[b - x])
      }
    }
    impacts[t] = {
      skip: penalty(closed, plan.total),
      buy: penalty(open_cost, plan.total),
    }
  }
  { plan, impacts, }
}

///|
pub impl ToJson for Impact with fn to_json(self) {
  {
    "skip": if self.skip is Some(v) {
      ToJson::to_json(v)
    } else {
      Json::null()
    },
    "buy": if self.buy is Some(v) {
      ToJson::to_json(v)
    } else {
      Json::null()
    },
  }
}
