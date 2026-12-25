///|
/// Half-open minute range on a single local day. The day ends at 1440.
#derive(Eq, Debug)
pub(all) struct Span {
  start : Int32
  end : Int32
}

///|
/// Every integer minute in [earliest, latest] is a feasible start time.
#derive(Eq, Debug)
pub(all) struct Window {
  earliest : Int32
  latest : Int32
}

///|
#derive(Eq, Debug)
pub(all) struct Plan {
  longest : Int32
  windows : Array[Window]
}

///|
fn valid(s : Span) -> Bool {
  s.start >= 0 && s.start < s.end && s.end <= 1440
}

///|
/// Find all starts for a continuous session. Occupied spans need not be
/// ordered or disjoint. Gaps smaller than duration still count toward longest.
/// Invalid input yields None. A valid but infeasible request has zero windows.
pub fn available(bounds : Span, busy : Array[Span], duration : Int32) -> Plan? {
  if !valid(bounds) || duration < 1 || duration > 1440 {
    return None
  }
  let change = Array::make(1441, 0)
  for s in busy {
    if !valid(s) {
      return None
    }
    if s.start < bounds.end && s.end > bounds.start {
      change[s.start.max(bounds.start)] += 1
      change[s.end.min(bounds.end)] -= 1
    }
  }
  let windows = []
  let mut occupied = 0
  let mut start = bounds.start
  let mut longest = 0
  for minute in bounds.start..<=bounds.end {
    occupied += change[minute]
    if minute == bounds.end || occupied > 0 {
      let gap = minute - start
      if gap >= duration {
        windows.push({ earliest: start, latest: minute - duration, })
      }
      longest = longest.max(gap)
      start = minute + 1
    }
  }
  Some({ longest, windows, })
}

///|
/// Compact text adapter for the UI. The library handles all time arithmetic.
pub fn solve(
  lo : Int32,
  hi : Int32,
  length : Int32,
  blocks : String,
  before~ : Int32 = 0,
  after~ : Int32 = 0,
) -> String {
  let items : Array[Span] = []
  if blocks != "" {
    for row in blocks.split(",") {
      let fields = row.split("-").to_array()
      if fields.length() != 2 {
        return "invalid"
      }
      let start = decimal(fields[0].to_owned())
      let end = decimal(fields[1].to_owned())
      items.push({ start, end, })
    }
  }
  guard padded(items, before~, after~) is Some(occupied) else {
    return "invalid"
  }
  guard available({ start: lo, end: hi, }, occupied, length) is Some(plan) else {
    return "invalid"
  }
  let out = StringBuilder()
  out.write_string(plan.longest.to_string())
  for w in plan.windows {
    out.write_string("|" + w.earliest.to_string() + "-" + w.latest.to_string())
  }
  out.to_string()
}

///|
fn decimal(s : String) -> Int32 {
  if s.length() < 1 || s.length() > 4 {
    return -1
  }
  let mut n = 0
  for c in s {
    if c < '0' || c > '9' {
      return -1
    }
    n = n * 10 + c.to_int() - 48
  }
  n
}
