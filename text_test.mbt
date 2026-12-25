///|
test "paste Chinese and English time intervals, preserving order" {
  assert_eq(
    @campus_slots.read_schedule(
      " 8：05 至 9:45\r\n\n20:05–21:30\n23:20～24:00",
    ),
    Ok([
      { start: 485, end: 585, },
      { start: 1205, end: 1290, },
      { start: 1400, end: 1440, },
    ]),
  )
  assert_eq(@campus_slots.read_schedule("\n \t\n"), Ok([]))
}

///|
test "reject partial imports with exact line number" {
  for
    problem in [
      "1:3-2:10", "20:00-24:01", "10:00-9:30", "12:00", "8:60-10:00", "6:00-8:00-9:00",
      "07:00-a:10", "8:00-8:00",
    ] {
    assert_eq(
      @campus_slots.read_schedule("8:30-8:55\n\n" + problem + "\n16:00-18:00"),
      Err(3),
    )
  }
}
