///|
fn base() -> Period {
  {
    demand: 2,
    receipts: 0,
    minimum: 0,
    limit: 8,
    pack: 1,
    safety: 0,
    capacity: 8,
    price: 3,
    setup: 5,
    holding: 1,
  }
}

///|
test "invalid domains and state budget" {
  let p = base()
  for
    bad in [
      { ..p, pack: 0, },
      { ..p, demand: -1, },
      { ..p, safety: 9, },
      { ..p, price: 100000001, },
    ] {
    guard! (Ok(validate({ initial: 0, periods: [bad], })) catch { e => Err(e) })
      is Err(Invalid(0, _))
  }
  guard! (Ok(validate({ initial: 0, periods: [], })) catch { e => Err(e) })
    is Err(Invalid(-1, _))
  guard! (Ok(
      validate({
        initial: 0,
        periods: Array::make(4, { ..p, capacity: 1000000, }),
      }),
    ) catch {
      e => Err(e)
    })
    is Err(Invalid(-1, _))
}
