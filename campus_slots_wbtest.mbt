///|
/// Exhaustive small-day oracle independent of the difference array.
/// Test every pattern of occupied minutes, including isolated holes.
test "all 256 schedules of length 8, nine requested durations" {
  for mask in 0..<256 {
    let spans = []
    for m in 0..<8 {
      if (mask & (1 << m)) != 0 {
        spans.push(Span::{ start: m, end: m + 1, })
      }
    }
    for k in 1..<=9 {
      let candidate = available({ start: 0, end: 8, }, spans, k).unwrap()
      let mut maximum = 0
      for m in 0..<8 {
        let mut j = m
        while j < 8 && (mask & (1 << j)) == 0 {
          j += 1
        }
        maximum = maximum.max(j - m)
        let mut count = 0
        for w in candidate.windows {
          if w.earliest <= m && w.latest >= m {
            count += 1
          }
        }
        assert_eq(count, if j - m >= k { 1 } else { 0 })
      }
      assert_eq(candidate.longest, maximum)
    }
  }
}
