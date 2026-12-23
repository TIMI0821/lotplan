///|
const Inf : Int64 = 4000000000000000000L

///|
/// Minimize prev[x] + price*q + setup*[q>0] with q=y+demand-receipts-x.
/// For each residue of y, the eligible x window moves by exactly one pack.
fn transition(
  prev : Array[Int64],
  p : Period,
  positive_only~ : Bool = false,
) -> (Array[Int64], Array[Int32]) {
  let n = prev.length()
  let cost = Array::make(n, Inf)
  let parent = Array::make(n, -1)
  let price = p.price.to_int64()
  let shift = p.demand - p.receipts
  let step = p.pack
  let low = (p.minimum.max(1) + step - 1) / step * step
  let queue = Array::make(n, 0)
  let key = Array::makei(n, fn(i) { prev[i] - price * i.to_int64() })
  for r in 0..<step.min(n) {
    let mut head = 0
    let mut tail = 0
    let mut x = ((r + shift) % step + step) % step
    for y = r; y < n; y = y + step {
      let z = y + shift
      if !positive_only && z >= 0 && z < n && prev[z] != Inf {
        cost[y] = prev[z]
        parent[y] = z
      }
      while x < n && x <= z - low {
        if prev[x] != Inf {
          while tail > head && key[queue[tail - 1]] >= key[x] {
            tail -= 1
          }
          queue[tail] = x
          tail += 1
        }
        x += step
      }
      while head < tail && queue[head] < z - p.limit {
        head += 1
      }
      if head < tail {
        let i = queue[head]
        let value = key[i] + price * z.to_int64() + p.setup.to_int64()
        if value < cost[y] {
          cost[y] = value
          parent[y] = i
        }
      }
    }
  }
  (cost, parent)
}

///|
fn forward(
  problem : Problem,
  history : Array[Array[Int64]]?,
  locks~ : Array[Int32?] = [],
) -> Plan raise PlanError {
  let n = validate(problem) + 1
  let mut prev = Array::make(n, Inf)
  prev[problem.initial] = 0L
  let parents = []
  let mut best = problem.initial
  for t, p in problem.periods {
    if history is Some(rows) {
      rows.push(prev)
    }
    let fixed = if locks.is_empty() { None } else { locks[t] }
    let (cost, parent) = match fixed {
      None => transition(prev, p)
      Some(q) =>
        transition(prev, { ..p, minimum: q, limit: q, }, positive_only=q > 0)
    }
    best = -1
    for y in 0..<n {
      if y < p.safety || y > p.capacity {
        cost[y] = Inf
      }
      if cost[y] != Inf {
        cost[y] += p.holding.to_int64() * y.to_int64()
        if best < 0 || cost[y] < cost[best] {
          best = y
        }
      }
    }
    if best < 0 {
      let mut lo = n
      let mut hi = 0
      for i, v in prev {
        if v != Inf {
          lo = lo.min(i)
          hi = i
        }
      }
      raise Blocked(t, lo, hi)
    }
    parents.push(parent)
    prev = cost
  }
  let orders = Array::make(parents.length(), 0)
  for t = parents.length() - 1; t >= 0; t = t - 1 {
    let p = problem.periods[t]
    let x = parents[t][best]
    orders[t] = best + p.demand - p.receipts - x
    best = x
  }
  evaluate(problem, orders)
}

///|
/// Find the globally cheapest feasible plan, or report the first dead period.
pub fn solve(problem : Problem) -> Plan raise PlanError {
  forward(problem, None)
}

///|
/// Reoptimize with exact committed quantities. None leaves a period free.
pub fn replan(problem : Problem, locks : Array[Int32?]) -> Plan raise PlanError {
  ignore(validate(problem))
  if locks.length() != problem.periods.length() {
    raise Invalid(-1, "lock count mismatch")
  }
  for t, p in problem.periods {
    if locks[t] is Some(q) {
      if q < 0 || q > p.limit || (q > 0 && q < p.minimum) || q % p.pack != 0 {
        raise Invalid(t, "invalid locked lot")
      }
    }
  }
  forward(problem, None, locks~)
}
