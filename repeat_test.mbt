///|
test "recurring meeting intersects different bounds and busy lists" {
  let days : Array[@campus_slots.WeekdaySchedule] = [
    {
      weekday: 5,
      bounds: { start: 560, end: 710, },
      busy: [{ start: 690, end: 720, }, { start: 0, end: 568, }],
    },
    {
      weekday: 1,
      bounds: { start: 540, end: 750, },
      busy: [
        { start: 630, end: 645, },
        { start: 610, end: 635, },
        { start: 610, end: 635, },
      ],
    },
    {
      weekday: 3,
      bounds: { start: 565, end: 740, },
      busy: [{ start: 600, end: 660, }],
    },
  ]
  let expected : Array[@campus_slots.RepeatWindow] = [
    { earliest: 568, latest: 570, weekdays: [1, 3, 5], },
    { earliest: 660, latest: 660, weekdays: [1, 3, 5], },
  ]
  assert_eq(@campus_slots.repeat_available(days, 30), Some(expected))
  assert_eq(
    @campus_slots.repeat_available(days, 30, min_starts=4),
    Some(expected),
  )
  assert_eq(@campus_slots.repeat_available(days, 30, min_starts=5), Some([]))
}

///|
test "one start shared by all five weekdays counts once" {
  let days : Array[@campus_slots.WeekdaySchedule] = []
  for weekday in 1..<=5 {
    days.push({ weekday, bounds: { start: 720, end: 750, }, busy: [], })
  }
  assert_eq(
    @campus_slots.repeat_available(days, 30),
    Some([{ earliest: 720, latest: 720, weekdays: [1, 2, 3, 4, 5], }]),
  )
  assert_eq(
    @campus_slots.repeat_available(days, 30, min_days=2, min_starts=2),
    Some([]),
  )
}

///|
test "two weekdays suffice but the pair changes on adjacent starts" {
  let days : Array[@campus_slots.WeekdaySchedule] = [
    { weekday: 5, bounds: { start: 540, end: 620, }, busy: [], },
    { weekday: 1, bounds: { start: 540, end: 589, }, busy: [], },
    { weekday: 3, bounds: { start: 560, end: 620, }, busy: [], },
  ]
  assert_eq(@campus_slots.repeat_available(days, 30), Some([]))
  assert_eq(
    @campus_slots.repeat_available(days, 30, min_days=2),
    Some([
      { earliest: 540, latest: 559, weekdays: [1, 5], },
      { earliest: 560, latest: 590, weekdays: [3, 5], },
    ]),
  )
  assert_eq(@campus_slots.repeat_available(days, 80, min_days=2), Some([]))
}

///|
test "exact fits at midnight and the final minute" {
  let bounds : @campus_slots.Span = { start: 0, end: 1440, }
  let tuesday : @campus_slots.WeekdaySchedule = {
    weekday: 2,
    bounds,
    busy: [],
  }
  let thursday : @campus_slots.WeekdaySchedule = {
    weekday: 4,
    bounds,
    busy: [{ start: 1, end: 1439, }],
  }
  assert_eq(
    @campus_slots.repeat_available([tuesday], 1440),
    Some([{ earliest: 0, latest: 0, weekdays: [2], }]),
  )
  assert_eq(
    @campus_slots.repeat_available([thursday, tuesday], 1),
    Some([
      { earliest: 0, latest: 0, weekdays: [2, 4], },
      { earliest: 1439, latest: 1439, weekdays: [2, 4], },
    ]),
  )
  assert_eq(@campus_slots.repeat_available([tuesday, thursday], 2), Some([]))
}

///|
test "reject invalid days, thresholds, durations and even unused constraints" {
  let bounds : @campus_slots.Span = { start: 10, end: 20, }
  let day : @campus_slots.WeekdaySchedule = { weekday: 1, bounds, busy: [], }
  assert_eq(@campus_slots.repeat_available([], 1), None)
  for weekday in [-1, 0, 1, 6, 33] {
    let days = [day, { weekday, bounds, busy: [], }]
    assert_eq(@campus_slots.repeat_available(days, 1, min_days=1), None)
  }
  for n in [-1, 0, 2] {
    assert_eq(@campus_slots.repeat_available([day], 1, min_days=n), None)
  }
  for n in [-1, 0, 1441] {
    assert_eq(@campus_slots.repeat_available([day], n), None)
    assert_eq(@campus_slots.repeat_available([day], 1, min_starts=n), None)
  }
  let invalid : Array[@campus_slots.Span] = [
    { start: -1, end: 5, },
    { start: 9, end: 9, },
    { start: 20, end: 10, },
    { start: 1440, end: 1441, },
  ]
  for span in invalid {
    let bad_bounds = [day, { weekday: 2, bounds: span, busy: [], }]
    let bad_busy = [day, { weekday: 3, bounds, busy: [span], }]
    assert_eq(@campus_slots.repeat_available(bad_bounds, 1, min_days=1), None)
    assert_eq(@campus_slots.repeat_available(bad_busy, 1, min_days=1), None)
    assert_eq(@campus_slots.repeat_available(bad_busy, 11), None)
  }
}

///|
/// Compare every pair of four-minute schedules with a direct minute scan.
test "recurring starts match all 256 two-day busy patterns" {
  let bounds : @campus_slots.Span = { start: 0, end: 4, }
  for pattern in 0..<256 {
    let days : Array[@campus_slots.WeekdaySchedule] = []
    for i in 0..<2 {
      let busy : Array[@campus_slots.Span] = []
      for m in 0..<4 {
        if (pattern & (1 << (4 * i + m))) != 0 {
          busy.push({ start: m, end: m + 1, })
        }
      }
      days.push({ weekday: i + 2, bounds, busy, })
    }
    for duration in 1..<=4 {
      for minimum in 1..<=2 {
        let windows = @campus_slots.repeat_available(
          days,
          duration,
          min_days=minimum,
        ).unwrap()
        for i, w in windows {
          assert_true(
            0 <= w.earliest &&
            w.earliest <= w.latest &&
            w.latest + duration <= 4,
          )
          if i > 0 {
            let prev = windows[i - 1]
            assert_true(prev.latest < w.earliest)
            assert_true(
              prev.latest + 1 < w.earliest || prev.weekdays != w.weekdays,
            )
          }
        }
        for start in 0..<=(4 - duration) {
          let expected = []
          for day in days {
            if !day.busy.any(s => s.start < start + duration && start < s.end) {
              expected.push(day.weekday)
            }
          }
          let mut found = false
          for w in windows {
            if w.earliest <= start && start <= w.latest {
              assert_eq(w.weekdays, expected)
              found = true
            }
          }
          assert_eq(found, expected.length() >= minimum)
        }
      }
    }
  }
}
