///|
test "free time around a commute" {
  assert_eq(
    @campus_slots.solve(840, 1020, 60, "860-900,900-925,990-1020"),
    "65|925-930",
  )
  assert_eq(
    @campus_slots.solve(840, 1020, 60, "860-900,900-931,990-1020"),
    "59",
  )
}

///|
test "empty, full, and equal duration" {
  assert_eq(@campus_slots.solve(0, 1440, 1440, ""), "1440|0-0")
  assert_eq(@campus_slots.solve(0, 1440, 1, "0-1440"), "0")
  assert_eq(@campus_slots.solve(80, 100, 20, "0-80,100-130"), "20|80-80")
}

///|
test "clipping, overlaps, nested, duplicates and several feasible gaps" {
  assert_eq(
    @campus_slots.solve(
      50, 300, 30, "180-220,200-215,160-190,10-60,160-190,290-310",
    ),
    "100|60-130|220-260",
  )
}

///|
test "invalid ranges, unsupported overnight and malformed data" {
  for sample in ["157-", "1--6", "03-2", "5-5", "5-9999", "a-10", "3-6,"] {
    assert_eq(@campus_slots.solve(0, 300, 60, sample), "invalid")
  }
  assert_eq(@campus_slots.solve(0, 1441, 60, ""), "invalid")
  assert_eq(@campus_slots.solve(1400, 1, 5, ""), "invalid")
  assert_eq(@campus_slots.solve(0, 10, 0, ""), "invalid")
}
