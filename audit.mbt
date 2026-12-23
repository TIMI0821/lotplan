///|
/// Itemized cost and material balance for a single period.
#derive(Debug, Eq, ToJson)
pub(all) struct Entry {
  opening : Int32
  order : Int32
  closing : Int32
  purchase : Int64
  setup : Int64
  holding : Int64
}

///|
#derive(Debug, Eq, ToJson)
pub(all) struct Plan {
  entries : Array[Entry]
  total : Int64
}

///|
/// Replay an external schedule without searching for an optimum.
pub fn evaluate(
  problem : Problem,
  orders : Array[Int32],
) -> Plan raise PlanError {
  ignore(validate(problem))
  if orders.length() != problem.periods.length() {
    raise Invalid(-1, "order count mismatch")
  }
  let entries = []
  let mut stock = problem.initial
  let mut total = 0L
  for t, p in problem.periods {
    let q = orders[t]
    if q < 0 || q > p.limit || (q > 0 && q < p.minimum) || q % p.pack != 0 {
      raise Invalid(t, "order violates lot constraints")
    }
    let closing = stock + p.receipts + q - p.demand
    if closing < p.safety || closing > p.capacity {
      raise Invalid(t, "closing stock outside bounds")
    }
    let purchase = q.to_int64() * p.price.to_int64()
    let setup = if q == 0 { 0L } else { p.setup.to_int64() }
    let holding = closing.to_int64() * p.holding.to_int64()
    total += purchase + setup + holding
    entries.push({
      opening: stock,
      order: q,
      closing,
      purchase,
      setup,
      holding,
    })
    stock = closing
  }
  { entries, total, }
}
