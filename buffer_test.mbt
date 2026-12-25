///|
test "setup and walking time can close an otherwise feasible window" {
  let events : Array[@campus_slots.Span] = [
    { start: 0, end: 600, },
    { start: 665, end: 1440, },
  ]
  let padded = @campus_slots.padded(events, before=5, after=10).unwrap()
  assert_eq(padded, [{ start: 0, end: 610, }, { start: 660, end: 1440, }])
  let bounds : @campus_slots.Span = { start: 540, end: 750, }
  assert_eq(@campus_slots.available(bounds, events, 60).unwrap().longest, 65)
  assert_eq(@campus_slots.available(bounds, padded, 60).unwrap().windows, [])
  assert_eq(@campus_slots.available(bounds, padded, 50).unwrap().windows, [
    { earliest: 610, latest: 610, },
  ])
}

///|
test "reject malformed source and out-of-day padding before addition" {
  assert_eq(@campus_slots.padded([], before=2147483647, after=0), None)
  assert_eq(@campus_slots.padded([], before=0, after=-1), None)
  assert_eq(
    @campus_slots.padded([{ start: 50, end: 50, }], before=5, after=5),
    None,
  )
}
