///|
test "interventions reoptimize earlier decisions" {
  let p = base()
  let a = analyze({ initial: 0, periods: [p, p], })
  assert_eq(a.impacts[0], { skip: None, buy: Some(0L), })
  assert_eq(a.impacts[1], { skip: Some(0L), buy: Some(3L), })
  let b = analyze({ initial: 0, periods: [{ ..p, price: 8, }, p], })
  assert_eq(b.impacts[1].skip, Some(7L))
}
