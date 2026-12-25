///|
fn ical_month_days(year : Int32, month : Int32) -> Int32 {
  match month {
    2 =>
      if year % 400 == 0 || (year % 4 == 0 && year % 100 != 0) {
        29
      } else {
        28
      }
    4 | 6 | 9 | 11 => 30
    _ => 31
  }
}

///|
/// Parse the eight digits common to the event date and UTC stamp.
fn ical_date(s : StringView) -> (Int32, Int32, Int32)? {
  if s.length() != 8 {
    return None
  }
  let year = decimal(s[:4].to_owned())
  let month = decimal(s[4:6].to_owned())
  let day = decimal(s[6:].to_owned())
  if year < 1 ||
    month < 1 ||
    month > 12 ||
    day < 1 ||
    day > ical_month_days(year, month) {
    return None
  }
  Some((year, month, day))
}

///|
fn ical_stamp_valid(stamp : String) -> Bool {
  if stamp.length() != 16 ||
    stamp[8] != 'T' ||
    stamp[15] != 'Z' ||
    ical_date(stamp[:8]) is None {
    return false
  }
  let h = decimal(stamp[9:11].to_owned())
  let m = decimal(stamp[11:13].to_owned())
  let s = decimal(stamp[13:15].to_owned())
  h >= 0 && h < 24 && m >= 0 && m < 60 && s >= 0 && s < 60
}

///|
fn ical_pair(n : Int32) -> String {
  if n < 10 {
    "0\{n}"
  } else {
    n.to_string()
  }
}

///|
fn ical_next_day(year : Int32, month : Int32, day : Int32) -> String? {
  let (y, m, d) = if day < ical_month_days(year, month) {
    (year, month, day + 1)
  } else if month < 12 {
    (year, month + 1, 1)
  } else if year < 9999 {
    (year + 1, 1, 1)
  } else {
    return None
  }
  Some(ical_pair(y / 100) + ical_pair(y % 100) + ical_pair(m) + ical_pair(d))
}

///|
fn ical_time(minute : Int32) -> String {
  "T" + ical_pair(minute / 60) + ical_pair(minute % 60) + "00"
}

///|
/// The ASCII property prefix and continuation space count toward 75 octets.
/// Write each Unicode scalar or TEXT escape as a unit.
fn ical_text(out : StringBuilder, prefix : String, value : String) -> Bool {
  out.write_string(prefix)
  let mut used = prefix.length()
  let mut after_cr = false
  for c in value {
    if after_cr && c == '\n' {
      after_cr = false
      continue
    }
    after_cr = c == '\r'
    let code = c.to_int()
    let escape = match c {
      '\r' | '\n' => Some('n')
      '\\' | ',' | ';' => Some(c)
      _ => None
    }
    let width = if escape is Some(_) {
      2
    } else if (code < 32 && c != '\t') || code == 127 {
      return false
    } else if code < 0x80 {
      1
    } else if code < 0x800 {
      2
    } else if code < 0x10000 {
      3
    } else {
      4
    }
    if used + width > 75 {
      out.write_string("\r\n ")
      used = 1
    }
    match escape {
      Some(ch) => {
        out.write_char('\\')
        out.write_char(ch)
      }
      None => out.write_char(c)
    }
    used += width
  }
  out.write_string("\r\n")
  true
}

///|
/// Export one floating local event on YYYY-MM-DD. Supply a stable, globally
/// unique UID and a UTC creation stamp in YYYYMMDDTHHMMSSZ form. The span
/// ends exclusively, with 1440 denoting midnight on the following date.
/// Invalid inputs and rollovers beyond year 9999 return None.
pub fn export_ical(
  date : String,
  slot : Span,
  summary : String,
  uid~ : String,
  dtstamp~ : String,
  description~ : String = "",
  location~ : String = "",
) -> String? {
  if !valid(slot) ||
    date.length() != 10 ||
    date[4] != '-' ||
    date[7] != '-' ||
    !ical_stamp_valid(dtstamp) ||
    summary.trim().is_empty() ||
    uid == "" {
    return None
  }
  for c in uid {
    if c <= ' ' {
      return None
    }
  }
  let start_date = date[:4].to_owned() +
    date[5:7].to_owned() +
    date[8:].to_owned()
  guard ical_date(start_date[:]) is Some((year, month, day)) else {
    return None
  }
  let finish = if slot.end == 1440 {
    guard ical_next_day(year, month, day) is Some(next) else { return None }
    next + "T000000"
  } else {
    start_date + ical_time(slot.end)
  }
  let out = StringBuilder()
  out.write_string("BEGIN:VCALENDAR\r\nVERSION:2.0\r\n")
  out.write_string(
    "PRODID:-//Campus Slots//iCalendar Export//EN\r\nBEGIN:VEVENT\r\n",
  )
  if !ical_text(out, "UID:", uid) {
    return None
  }
  out.write_string("DTSTAMP:\{dtstamp}\r\n")
  out.write_string("DTSTART:\{start_date}\{ical_time(slot.start)}\r\n")
  out.write_string("DTEND:\{finish}\r\n")
  if !ical_text(out, "SUMMARY:", summary) ||
    (description != "" && !ical_text(out, "DESCRIPTION:", description)) ||
    (location != "" && !ical_text(out, "LOCATION:", location)) {
    return None
  }
  out.write_string("END:VEVENT\r\nEND:VCALENDAR\r\n")
  Some(out.to_string())
}
