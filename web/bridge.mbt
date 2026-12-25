///|
#export_name("plan")
pub fn plan(
  lo : Int32,
  hi : Int32,
  duration : Int32,
  busy : String,
  before : Int32,
  after : Int32,
) -> String {
  @lib.solve(lo, hi, duration, busy, before~, after~)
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

///|
/// A line per person or weekday. A dot denotes an entirely free schedule.
#export_name("collective")
pub fn collective(
  lo : Int32,
  hi : Int32,
  length : Int32,
  people : String,
  minimum : Int32,
  weekdays : Bool,
  preference : Int32,
) -> String {
  let bounds : @lib.Span = { start: lo, end: hi, }
  let schedules : Array[Array[@lib.Span]] = []
  for line in people.split("\n") {
    if line.trim() == "." {
      schedules.push([])
      continue
    }
    if line.trim().is_empty() {
      return "error " + (schedules.length() + 1).to_string()
    }
    let parts = StringBuilder()
    for c in line {
      parts.write_char(if c == ',' || c == '，' { '\n' } else { c })
    }
    guard @lib.read_schedule(parts.to_string()) is Ok(spans) &&
      !spans.is_empty() else {
      return "error " + (schedules.length() + 1).to_string()
    }
    schedules.push(spans)
  }
  if minimum < 1 ||
    minimum > schedules.length() ||
    schedules.length() > (if weekdays { 5 } else { 40 }) {
    return "size"
  }
  let result = StringBuilder()
  if weekdays {
    let days : Array[@lib.WeekdaySchedule] = []
    for i, busy in schedules {
      days.push({ weekday: i + 1, bounds, busy, })
    }
    guard @lib.repeat_available(days, length, min_days=minimum) is Some(windows) else {
      return "invalid"
    }
    result.write_string("week")
    for w in windows {
      result.write_string(
        "|" + w.earliest.to_string() + "-" + w.latest.to_string(),
      )
      for n in w.weekdays {
        result.write_string("," + n.to_string())
      }
    }
  } else {
    guard @lib.group_available(bounds, schedules, length, minimum)
      is Some(windows) else {
      return "invalid"
    }
    if windows.is_empty() {
      return "none"
    }
    guard @lib.rank_group(
        windows,
        Array::make(schedules.length(), 1),
        preference,
      )
      is Some(best) else {
      return "invalid"
    }
    result.write_string(best.start.to_string())
    for w in windows {
      result.write_string(
        "|" + w.earliest.to_string() + "-" + w.latest.to_string(),
      )
      for n in w.members {
        result.write_string("," + (n + 1).to_string())
      }
    }
  }
  result.to_string()
}
