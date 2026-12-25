///|
/// A maximal inclusive range of start minutes with the same eligible people.
/// Members are all qualifying zero-based participant indices, in input order.
#derive(Eq, Debug)
pub(all) struct GroupWindow {
  earliest : Int32
  latest : Int32
  members : Array[Int32]
}

///|
/// Supply one array of busy spans per consenting participant. A member must
/// be free for the entire half-open session [start, start + duration).
/// Time rules match available. Quorum must be in 1..=busy.length().
/// None means invalid input. Some([]) means no start meets the quorum.
pub fn group_available(
  bounds : Span,
  busy : Array[Array[Span]],
  duration : Int32,
  quorum : Int32,
) -> Array[GroupWindow]? {
  if quorum < 1 || quorum > busy.length() {
    return None
  }
  // Compute full-session starts before counting people so a mid-session
  // handoff cannot satisfy quorum. Validate even schedules we may not need.
  let schedules = []
  for spans in busy {
    guard available(bounds, spans, duration) is Some(plan) else { return None }
    schedules.push(plan.windows)
  }
  let windows : Array[GroupWindow] = []
  let cursor = Array::make(busy.length(), 0)
  let mut earliest = bounds.start
  while earliest <= bounds.end - duration {
    let members = []
    let mut latest = bounds.end - duration
    for i, starts in schedules {
      while cursor[i] < starts.length() && starts[cursor[i]].latest < earliest {
        cursor[i] += 1
      }
      if cursor[i] == starts.length() {
        continue
      }
      // End this range just before the next person joins or leaves.
      let w = starts[cursor[i]]
      if w.earliest <= earliest {
        members.push(i)
        latest = latest.min(w.latest)
      } else {
        latest = latest.min(w.earliest - 1)
      }
    }
    if members.length() >= quorum {
      windows.push({ earliest, latest, members, })
    }
    earliest = latest + 1
  }
  Some(windows)
}
