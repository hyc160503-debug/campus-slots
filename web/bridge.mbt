///|
#export_name("plan")
pub fn plan(lo : Int32, hi : Int32, duration : Int32, busy : String) -> String {
  @lib.solve(lo, hi, duration, busy)
}

///|
#export_name("importTimes")
pub fn import_times(source : String) -> String {
  match @lib.read_schedule(source) {
    Err(n) => "error " + n.to_string()
    Ok(busy) => {
      let entries = []
      for s in busy {
        entries.push(s.start.to_string() + "-" + s.end.to_string())
      }
      entries.join(",")
    }
  }
}
