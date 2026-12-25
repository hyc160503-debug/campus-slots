///|
/// A feasible start minute and a copy of all eligible participant indices.
/// Score is the sum of their priorities.
#derive(Eq, Debug)
pub(all) struct GroupCandidate {
  start : Int32
  members : Array[Int32]
  score : Int64
}

///|
fn GroupCandidate::rank_key(
  self : GroupCandidate,
  preferred_start : Int32,
) -> (Int64, Int32, Int32, Int32) {
  let distance = (self.start - preferred_start).abs()
  (self.score, self.members.length(), -distance, -self.start)
}

///|
/// Choose from group_available windows in any order. Maximize total priority,
/// then headcount, then prefer the closest start and finally the earlier one.
/// Priorities are nonnegative weights indexed by participant, including zero.
/// Return None for no windows or invalid input. Start minutes must be in
/// 0..=1439, ranges disjoint, and member lists nonempty and strictly increasing.
pub fn rank_group(
  windows : Array[GroupWindow],
  priorities : Array[Int32],
  preferred_start : Int32,
) -> GroupCandidate? {
  if windows.is_empty() || preferred_start < 0 || preferred_start >= 1440 {
    return None
  }
  for weight in priorities {
    if weight < 0 {
      return None
    }
  }
  let claimed = Array::make(1440, false)
  let mut best : GroupCandidate? = None
  for w in windows {
    if w.earliest < 0 ||
      w.earliest > w.latest ||
      w.latest >= 1440 ||
      w.members.is_empty() {
      return None
    }
    // Each feasible minute must identify exactly one attendee list.
    for minute in w.earliest..<=w.latest {
      if claimed[minute] {
        return None
      }
      claimed[minute] = true
    }
    let mut score = 0L
    let mut previous = -1
    for index in w.members {
      if index <= previous || index >= priorities.length() {
        return None
      }
      score += priorities[index].to_int64()
      previous = index
    }
    // Membership is constant throughout the window, so only its nearest
    // feasible minute can win.
    let start = preferred_start.clamp(min=w.earliest, max=w.latest)
    let candidate : GroupCandidate = { start, members: w.members, score, }
    if best is Some(current) &&
      current.rank_key(preferred_start) >= candidate.rank_key(preferred_start) {
      continue
    }
    best = Some(candidate)
  }
  best.map(winner => { ..winner, members: winner.members.copy(), })
}
