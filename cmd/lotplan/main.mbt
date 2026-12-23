///|
extern "js" fn input() -> String =
  #| () => require("node:fs").readFileSync(0, "utf8").replace(/^\uFEFF/, "")

///|
extern "js" fn arg(i : Int32) -> String =
  #| i => process.argv[i] ?? ""

///|
extern "js" fn mark_error() -> Unit =
  #| () => { process.exitCode = 2 }

///|
fn main {
  let result = @planner.request(input(), arg(2), arg(3))
  if result is { "error": _, .. } {
    mark_error()
  }
  println(result.stringify())
}
