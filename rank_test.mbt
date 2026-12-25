///|
test "total priority outranks attendance, then attendance outranks proximity" {
  let windows = @campus_slots.group_available(
    { start: 540, end: 600, },
    [
      [],
      [{ start: 570, end: 600, }],
      [{ start: 570, end: 600, }],
      [{ start: 540, end: 570, }],
    ],
    10,
    2,
  ).unwrap()
  assert_eq(
    @campus_slots.rank_group(windows, [1, 2, 2, 5], 550),
    Some({ start: 570, members: [0, 3], score: 6L, }),
  )
  assert_eq(
    @campus_slots.rank_group(windows, [1, 2, 2, 4], 580),
    Some({ start: 560, members: [0, 1, 2], score: 5L, }),
  )
}

///|
test "use the nearest feasible minute, breaking equal distances earlier in either order" {
  let early : @campus_slots.GroupWindow = {
    earliest: 0,
    latest: 30,
    members: [0],
  }
  let late : @campus_slots.GroupWindow = {
    earliest: 50,
    latest: 1439,
    members: [1],
  }
  for windows in [[early, late], [late, early]] {
    for
      (preferred, start, index) in [
        (0, 0, 0),
        (15, 15, 0),
        (30, 30, 0),
        (39, 30, 0),
        (40, 30, 0),
        (41, 50, 1),
        (50, 50, 1),
        (1439, 1439, 1),
      ] {
      assert_eq(
        @campus_slots.rank_group(windows, [0, 0], preferred),
        Some({ start, members: [index], score: 0L, }),
      )
    }
  }
}

///|
test "single-minute windows, large priorities and independent result members" {
  let windows : Array[@campus_slots.GroupWindow] = [
    { earliest: 12, latest: 12, members: [0], },
    { earliest: 13, latest: 13, members: [0, 1], },
  ]
  let weights = [2147483647, 2147483647]
  let chosen = @campus_slots.rank_group(windows, weights, 12).unwrap()
  assert_eq(chosen, { start: 13, members: [0, 1], score: 4294967294L, })
  chosen.members[0] = 1
  assert_eq(windows[1].members, [0, 1])
}

///|
test "no candidates, invalid preferred minute, missing or negative priorities" {
  let windows : Array[@campus_slots.GroupWindow] = [
    { earliest: 0, latest: 1, members: [0], },
  ]
  assert_eq(@campus_slots.rank_group([], [1], 0), None)
  for preferred in [-1, 1440, 2147483647] {
    assert_eq(@campus_slots.rank_group(windows, [1], preferred), None)
  }
  for weights in [[], [-1], [1, -1]] {
    assert_eq(@campus_slots.rank_group(windows, weights, 0), None)
  }
}

///|
test "reject invalid windows even after a perfect match" {
  let valid : @campus_slots.GroupWindow = {
    earliest: 10,
    latest: 20,
    members: [0, 1],
  }
  let invalid : Array[@campus_slots.GroupWindow] = [
    { earliest: -1, latest: 0, members: [0], },
    { earliest: 25, latest: 24, members: [0], },
    { earliest: 1439, latest: 1440, members: [0], },
    { earliest: 20, latest: 21, members: [1], },
    { earliest: 21, latest: 25, members: [], },
    { earliest: 21, latest: 25, members: [-1], },
    { earliest: 21, latest: 25, members: [2], },
    { earliest: 21, latest: 25, members: [0, 0], },
    { earliest: 21, latest: 25, members: [1, 0], },
  ]
  for bad in invalid {
    assert_eq(@campus_slots.rank_group([valid, bad], [1, 1], 15), None)
  }
}
