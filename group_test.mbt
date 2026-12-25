///|
test "two people free every minute cannot hand off a one-hour meeting" {
  let bounds : @campus_slots.Span = { start: 540, end: 600, }
  let busy : Array[Array[@campus_slots.Span]] = [
    [],
    [{ start: 570, end: 600, }],
    [{ start: 540, end: 570, }],
  ]
  assert_eq(@campus_slots.group_available(bounds, busy, 60, 2), Some([]))
  assert_eq(@campus_slots.group_available(bounds, busy, 31, 2), Some([]))
  assert_eq(
    @campus_slots.group_available(bounds, busy, 30, 2),
    Some([
      { earliest: 540, latest: 540, members: [0, 1], },
      { earliest: 570, latest: 570, members: [0, 2], },
    ]),
  )
}

///|
test "split when membership changes even above quorum or at equal headcount" {
  let bounds : @campus_slots.Span = { start: 100, end: 120, }
  let busy : Array[Array[@campus_slots.Span]] = [
    [],
    [{ start: 112, end: 125, }],
    [{ start: 90, end: 108, }],
    [],
  ]
  assert_eq(
    @campus_slots.group_available(bounds, busy, 5, 2),
    Some([
      { earliest: 100, latest: 107, members: [0, 1, 3], },
      { earliest: 108, latest: 115, members: [0, 2, 3], },
    ]),
  )
  assert_eq(
    @campus_slots.group_available(bounds, busy, 4, 4),
    Some([{ earliest: 108, latest: 108, members: [0, 1, 2, 3], }]),
  )
}

///|
test "unsorted overlapping and duplicate spans, clipping and day end" {
  let bounds : @campus_slots.Span = { start: 1400, end: 1440, }
  let busy : Array[Array[@campus_slots.Span]] = [
    [
      { start: 1424, end: 1430, },
      { start: 1390, end: 1405, },
      { start: 1420, end: 1425, },
      { start: 1420, end: 1425, },
    ],
    [{ start: 0, end: 1400, }],
  ]
  assert_eq(
    @campus_slots.group_available(bounds, busy, 10, 2),
    Some([
      { earliest: 1405, latest: 1410, members: [0, 1], },
      { earliest: 1430, latest: 1430, members: [0, 1], },
    ]),
  )
  assert_eq(@campus_slots.group_available(bounds, busy, 41, 1), Some([]))
}

///|
test "reject invalid bounds, duration, quorum and even unused busy spans" {
  let bounds : @campus_slots.Span = { start: 10, end: 20, }
  for q in [-1, 0, 3] {
    assert_eq(@campus_slots.group_available(bounds, [[], []], 5, q), None)
  }
  assert_eq(@campus_slots.group_available(bounds, [], 5, 1), None)
  for d in [-1, 0, 1441] {
    assert_eq(@campus_slots.group_available(bounds, [[]], d, 1), None)
  }
  let invalid : Array[@campus_slots.Span] = [
    { start: -1, end: 5, },
    { start: 4, end: 4, },
    { start: 7, end: 1, },
    { start: 100, end: 1441, },
  ]
  for span in invalid {
    assert_eq(@campus_slots.group_available(span, [[]], 1, 1), None)
    assert_eq(@campus_slots.group_available(bounds, [[], [span]], 5, 1), None)
    assert_eq(@campus_slots.group_available(bounds, [[], [span]], 11, 1), None)
  }
}

///|
/// Each of nine bits marks one busy minute for one of three people.
/// Check every start directly against the bits, independently of available.
test "all 512 three-person schedules over three minutes" {
  let bounds : @campus_slots.Span = { start: 0, end: 3, }
  for mask in 0..<512 {
    let busy : Array[Array[@campus_slots.Span]] = [[], [], []]
    for i in 0..<3 {
      for m in 0..<3 {
        if (mask & (1 << (3 * i + m))) != 0 {
          busy[i].push({ start: m, end: m + 1, })
        }
      }
    }
    for duration in 1..<=3 {
      for quorum in 1..<=3 {
        let actual = @campus_slots.group_available(
          bounds, busy, duration, quorum,
        ).unwrap()
        for i, w in actual {
          assert_true(
            0 <= w.earliest &&
            w.earliest <= w.latest &&
            w.latest + duration <= 3,
          )
          assert_true(w.members.length() >= quorum)
          if i > 0 {
            let prev = actual[i - 1]
            assert_true(prev.latest < w.earliest)
            assert_true(
              prev.latest + 1 < w.earliest || prev.members != w.members,
            )
          }
        }
        for start in 0..<=(3 - duration) {
          let expected = []
          for i in 0..<3 {
            let session = ((1 << duration) - 1) << (3 * i + start)
            if (mask & session) == 0 {
              expected.push(i)
            }
          }
          let mut found = false
          for w in actual {
            if w.earliest <= start && start <= w.latest {
              assert_eq(w.members, expected)
              found = true
            }
          }
          assert_eq(found, expected.length() >= quorum)
        }
      }
    }
  }
}
