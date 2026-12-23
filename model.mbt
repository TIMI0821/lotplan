///|
/// One period. All amounts are nonnegative integers in a common unit.
#derive(Eq, Debug, ToJson, @json.FromJson)
pub(all) struct Period {
  demand : Int32
  receipts : Int32
  minimum : Int32
  limit : Int32
  pack : Int32
  safety : Int32
  capacity : Int32
  price : Int32
  setup : Int32
  holding : Int32
}

///|
/// The final period's safety and capacity also constrain terminal inventory.
#derive(Debug, ToJson, @json.FromJson)
pub(all) struct Problem {
  initial : Int32
  periods : Array[Period]
}

///|
#derive(Debug, ToJson)
pub(all) suberror PlanError {
  Invalid(Int32, String)
  Blocked(Int32, Int32, Int32)
}

///|
/// Validate before allocating state tables. Returns largest stock index.
pub fn validate(problem : Problem) -> Int32 raise PlanError {
  let n = problem.periods.length()
  if n == 0 || n > 5000 {
    raise Invalid(-1, "period count outside 1..5000")
  }
  if problem.initial < 0 || problem.initial > 1000000 {
    raise Invalid(-1, "initial outside 0..1000000")
  }
  let mut bound = problem.initial
  for t, p in problem.periods {
    for x in [p.demand, p.receipts, p.minimum, p.limit, p.safety, p.capacity] {
      if x < 0 || x > 1000000 {
        raise Invalid(t, "quantity outside 0..1000000")
      }
    }
    if p.pack <= 0 || p.pack > 1000000 {
      raise Invalid(t, "pack outside 1..1000000")
    }
    if p.safety > p.capacity {
      raise Invalid(t, "safety exceeds capacity")
    }
    for c in [p.price, p.setup, p.holding] {
      if c < 0 || c > 100000000 {
        raise Invalid(t, "cost outside 0..100000000")
      }
    }
    bound = bound.max(p.capacity)
  }
  if bound + 1 > 4000000 / n {
    raise Invalid(-1, "state budget exceeded")
  }
  bound
}
