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

///|
#export_name("toCalendar")
pub fn to_calendar(
  date : String,
  begin : Int32,
  length : Int32,
  title : String,
  uid : String,
  stamp : String,
) -> String {
  if begin < 0 || begin >= 1440 || length < 1 || length > 1440 {
    return ""
  }
  @lib.export_ical(
    date,
    { start: begin, end: begin + length, },
    title,
    uid~,
    dtstamp=stamp,
  ).unwrap_or("")
}
