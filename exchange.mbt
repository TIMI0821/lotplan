///|
fn check_numbers(value : Json, depth : Int32) -> Unit raise PlanError {
  if depth > 4 {
    raise Invalid(-1, "nested input")
  }
  match value {
    Object(fields) =>
      for _, v in fields {
        check_numbers(v, depth + 1)
      }
    Array(items) =>
      for v in items {
        check_numbers(v, depth + 1)
      }
    Number(x, repr~) => {
      if x < 0.0 || x > 100000000.0 {
        raise Invalid(-1, "number out of range")
      }
      if repr is Some(s) {
        for c in s {
          if c < '0' || c > '9' {
            raise Invalid(-1, "use unsigned integer literals")
          }
        }
      }
    }
    _ => ()
  }
}

///|
fn decode(text : String) -> Json raise PlanError {
  let value = @json.parse(
    text[:],
    reject_duplicate_keys=true,
    preserve_number_repr=true,
  ) catch {
    _ => raise Invalid(-1, "malformed or duplicate-key JSON")
  }
  check_numbers(value, 0)
  value
}

///|
/// Load a strict problem document. All keys are required.
pub fn parse(text : String) -> Problem raise PlanError {
  let value = decode(text)
  guard value is Object(fields) &&
    fields.length() == 2 &&
    fields.get("periods") is Some(Array(items)) else {
    raise Invalid(-1, "expected initial and periods")
  }
  for t, item in items {
    guard item is Object(obj) && obj.length() == 10 else {
      raise Invalid(t, "expected ten period fields")
    }
  }
  let problem : Problem = @json.from_json(value) catch {
    _ => raise Invalid(-1, "missing or mistyped field")
  }
  ignore(validate(problem))
  problem
}

///|
/// JSON boundary for the CLI and embedded hosts. Errors are returned as JSON.
pub fn request(text : String, mode : String, argument : String) -> Json {
  try {
    let problem = parse(text)
    let data : Json = match mode {
      "solve" => ToJson::to_json(solve(problem))
      "analyze" => ToJson::to_json(analyze(problem))
      "frontier" => {
        let k : Int32 = @json.from_json(decode(argument)) catch {
          _ => raise Invalid(-1, "expected order budget")
        }
        ToJson::to_json(frontier(problem, k))
      }
      "replan" => {
        guard decode(argument) is Array(items) else {
          raise Invalid(-1, "expected lock array")
        }
        let locks : Array[Int32?] = []
        for t, item in items {
          match item {
            Null => locks.push(None)
            Number(x, ..) => locks.push(Some(x.to_int()))
            _ => raise Invalid(t, "expected quantity or null")
          }
        }
        ToJson::to_json(replan(problem, locks))
      }
      "evaluate" => {
        let orders : Array[Int32] = @json.from_json(decode(argument)) catch {
          _ => raise Invalid(-1, "expected order array")
        }
        ToJson::to_json(evaluate(problem, orders))
      }
      _ => raise Invalid(-1, "unknown mode")
    }
    { "result": data }
  } catch {
    Invalid(t, message) =>
      { "error": "invalid", "period": t, "message": message }
    Blocked(t, lo, hi) =>
      { "error": "blocked", "period": t, "min_opening": lo, "max_opening": hi }
  }
}
