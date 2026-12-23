///|
test "strict exchange and decimal cost serialization" {
  let problem : Problem = { initial: 0, periods: [base()], }
  let s = ToJson::to_json(problem).stringify()
  guard! request(s, "solve", "") is { "result": { "total": "11", .. }, .. }
  for
    bad in [
      "{}",
      s.replace(old=":0", new=":0.0000000000000000001"),
      s.replace(old=":0", new=":4294967296"),
      s.replace(old="{", new="{\"initial\":1,"),
    ] {
    guard! (Some(parse(bad)) catch { _ => None }) is None
  }
}
