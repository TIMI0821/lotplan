///|
/// Keep the browser and Node benchmarks on the same JSON contract as the CLI.
extern "js" fn install(f : (String, String, String) -> String) -> Unit =
  #| f => { globalThis.lotplanRequest = f }

///|
fn main {
  install(fn(input, mode, arg) {
    @planner.request(input, mode, arg).stringify()
  })
}
