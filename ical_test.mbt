///|
fn sample_ical(date : String, start : Int32, end : Int32) -> String? {
  @campus_slots.export_ical(
    date,
    { start, end, },
    "Study",
    uid="session-42@example.org",
    dtstamp="20240229T235959Z",
  )
}

///|
test "one floating event with a stable UID, UTC timestamp and CRLF framing" {
  let expected = "BEGIN:VCALENDAR\r\nVERSION:2.0\r\n" +
    "PRODID:-//Campus Slots//iCalendar Export//EN\r\n" +
    "BEGIN:VEVENT\r\nUID:session-42@example.org\r\n" +
    "DTSTAMP:20240229T235959Z\r\n" +
    "DTSTART:20261225T090500\r\nDTEND:20261225T104000\r\n" +
    "SUMMARY:Study\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
  assert_eq(sample_ical("2026-12-25", 545, 640), Some(expected))
}

///|
test "1440 advances the Gregorian date at month, leap and year boundaries" {
  for
    pair in [
      ("2026-12-25", "20261226"),
      ("2026-04-30", "20260501"),
      ("1900-02-28", "19000301"),
      ("2000-02-28", "20000229"),
      ("2024-02-29", "20240301"),
      ("0099-12-31", "01000101"),
      ("2026-12-31", "20270101"),
    ] {
    let (date, tomorrow) = pair
    let event = sample_ical(date, 1439, 1440).unwrap()
    assert_true(event.contains("T235900\r\nDTEND:\{tomorrow}T000000\r\n"))
  }
  let full = sample_ical("0001-01-01", 0, 1440).unwrap()
  assert_true(
    full.contains("DTSTART:00010101T000000\r\nDTEND:00010102T000000\r\n"),
  )
  assert_true(sample_ical("9999-12-31", 0, 1439) is Some(_))
  assert_eq(sample_ical("9999-12-31", 0, 1440), None)
}

///|
test "invalid date or minute range yields no calendar" {
  for
    date in [
      "", "0000-01-01", "2025-00-10", "2025-13-01", "2025-01-00", "2025-01-32", "2025-04-31",
      "2025-02-29", "1900-02-29", "2100-02-29", "2024-02-30", "2025-1-01", "2025-01-1",
      "2025/01/01", "2025-11-0a", "20x5-10-10", "2025-01-01\n",
    ] {
    assert_eq(sample_ical(date, 0, 1), None)
  }
  for pair in [(-1, 30), (0, 0), (100, 99), (0, 1441), (1440, 1440)] {
    let (start, end) = pair
    assert_eq(sample_ical("2024-02-29", start, end), None)
  }
}

///|
test "stamp requires a real date and a complete UTC time" {
  for
    stamp in [
      "", "20230229T090000Z", "00000101T000000Z", "20240431T000000Z", "20241225T240000Z",
      "20241225T126000Z", "20241225T125960Z", "20241225T0x0000Z", "20241225T100000",
      "20241225t100000z", "20241225 100000Z", "20241225T100000Z\r\nX:1",
    ] {
    assert_eq(
      @campus_slots.export_ical(
        "2024-06-30",
        { start: 0, end: 1, },
        "Study",
        uid="a@example.org",
        dtstamp=stamp,
      ),
      None,
    )
  }
}

///|
test "escape TEXT once, preserve colons and normalize line endings" {
  let event = @campus_slots.export_ical(
    "2024-01-01",
    { start: 0, end: 1, },
    "社团: A,B; C\\D\r\nEND:VEVENT",
    uid="team,a;b@example.org",
    dtstamp="20240101T000000Z",
    description="one\rtwo\nthree\r\nfour\\n\nBEGIN:VALARM",
    location="Room 1, West; 2:30",
  ).unwrap()
  assert_true(event.contains("\r\nUID:team\\,a\\;b@example.org\r\n"))
  assert_true(
    event.contains("\r\nSUMMARY:社团: A\\,B\\; C\\\\D\\nEND:VEVENT\r\n"),
  )
  assert_true(
    event.contains(
      "\r\nDESCRIPTION:one\\ntwo\\nthree\\nfour\\\\n\\nBEGIN:VALARM\r\n",
    ),
  )
  assert_true(event.contains("\r\nLOCATION:Room 1\\, West\\; 2:30\r\n"))
}

///|
test "reject missing identifiers, injected UID lines and invalid text" {
  let slot : @campus_slots.Span = { start: 0, end: 1, }
  let dtstamp = "20240101T000000Z"
  for uid in ["", " ", "a\r\nSUMMARY:b", "a\nb", "a\rb", "a\tb"] {
    assert_eq(
      @campus_slots.export_ical("2024-01-01", slot, "Study", uid~, dtstamp~),
      None,
    )
  }
  for summary in ["", "  ", "bad\u{0000}text", "bad\u{007f}text"] {
    assert_eq(
      @campus_slots.export_ical("2024-01-01", slot, summary, uid="a", dtstamp~),
      None,
    )
  }
}

///|
test "fold at 75 UTF-8 bytes including prefix, escapes and continuation space" {
  let first = "a".repeat(67)
  let second = "界".repeat(24) + "é"
  let third = "🎓".repeat(18)
  let id = "x".repeat(71)
  let event = @campus_slots.export_ical(
    "2024-01-01",
    { start: 0, end: 1, },
    first + second + third + ",!",
    uid=id + "@example.org",
    dtstamp="20240101T000000Z",
    description="x".repeat(61) + "界",
    location="y".repeat(65) + ";",
  ).unwrap()
  assert_true(event.contains("\r\nUID:\{id}\r\n @example.org\r\n"))
  assert_true(
    event.contains(
      "\r\nSUMMARY:\{first}\r\n \{second}\r\n \{third}\\,\r\n !\r\n",
    ),
  )
  let desc = "x".repeat(61)
  let room = "y".repeat(65)
  assert_true(event.contains("\r\nDESCRIPTION:\{desc}\r\n 界\r\n"))
  assert_true(event.contains("\r\nLOCATION:\{room}\r\n \\;\r\n"))
}
