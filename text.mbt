///|
fn parse_clock(t : StringView) -> Int32? {
  let pair = t.trim().split(":").to_array()
  if pair.length() != 2 || pair[0].length() > 2 || pair[1].length() != 2 {
    return None
  }
  let h = decimal(pair[0].to_owned())
  let m = decimal(pair[1].to_owned())
  if h < 0 || h > 24 || m < 0 || m > 59 || (h == 24 && m != 0) {
    return None
  }
  Some(h * 60 + m)
}

///|
/// Parse a multi-line list of local clock intervals. Reject the whole list at
/// the first bad line and report its one-based index. Ignore empty lines.
pub fn read_schedule(source : String) -> Result[Array[Span], Int32] {
  let normalized = StringBuilder()
  for c in source {
    normalized.write_char(
      match c {
        '：' => ':'
        '–' | '—' | '至' | '～' | '~' | '－' => '-'
        _ => c
      },
    )
  }
  let out = []
  let mut line_number = 0
  for line in normalized.to_string().split("\n") {
    line_number += 1
    if line.trim().is_empty() {
      continue
    }
    let halves = line.split("-").to_array()
    guard halves.length() == 2 else { return Err(line_number) }
    guard parse_clock(halves[0]) is Some(start) else { return Err(line_number) }
    guard parse_clock(halves[1]) is Some(end) else { return Err(line_number) }
    if start >= end {
      return Err(line_number)
    }
    out.push(Span::{ start, end, })
  }
  Ok(out)
}
