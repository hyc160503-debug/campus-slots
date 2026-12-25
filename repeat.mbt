///|
/// One local weekday (1 = Monday through 5 = Friday). Bounds and busy
/// spans are half-open minute ranges, as in available.
#derive(Eq, Debug)
pub(all) struct WeekdaySchedule {
  weekday : Int32
  bounds : Span
  busy : Array[Span]
}

///|
/// Maximal inclusive range of starts with the same eligible weekdays,
/// listed in ascending order regardless of the input order.
#derive(Eq, Debug)
pub(all) struct RepeatWindow {
  earliest : Int32
  latest : Int32
  weekdays : Array[Int32]
}

///|
/// Find a recurring meeting at the same local time on every supplied day,
/// or on at least min_days of them (1 through the number supplied).
/// Supply one schedule per distinct day and a duration of 1 to 1440 minutes.
/// min_starts (1..=1440) counts distinct qualifying start minutes across
/// all windows. These are alternatives and can overlap.
/// Returns None for invalid inputs, Some([]) if too few starts qualify.
pub fn repeat_available(
  days : Array[WeekdaySchedule],
  duration : Int32,
  min_days? : Int32,
  min_starts~ : Int32 = 1,
) -> Array[RepeatWindow]? {
  let required = min_days.unwrap_or(days.length())
  if required < 1 ||
    required > days.length() ||
    min_starts < 1 ||
    min_starts > 1440 {
    return None
  }
  // Record a weekday only at starts where the entire meeting fits.
  // Minute 1440 stays empty to close the final range at day end.
  let masks = Array::make(1441, 0)
  let mut seen = 0
  for day in days {
    if day.weekday < 1 || day.weekday > 5 {
      return None
    }
    let bit = 1 << day.weekday
    if (seen & bit) != 0 {
      return None
    }
    seen = seen | bit
    guard available(day.bounds, day.busy, duration) is Some(plan) else {
      return None
    }
    for w in plan.windows {
      for start in w.earliest..<=w.latest {
        masks[start] = masks[start] | bit
      }
    }
  }
  let windows : Array[RepeatWindow] = []
  let mut count = 0
  let mut earliest = 0
  for minute in 1..<=1440 {
    let mask = masks[earliest]
    if masks[minute] == mask {
      continue
    }
    if mask.popcnt() >= required {
      let weekdays = []
      for weekday in 1..<=5 {
        if (mask & (1 << weekday)) != 0 {
          weekdays.push(weekday)
        }
      }
      windows.push({ earliest, latest: minute - 1, weekdays, })
      count += minute - earliest
    }
    earliest = minute
  }
  if count >= min_starts {
    Some(windows)
  } else {
    Some([])
  }
}
