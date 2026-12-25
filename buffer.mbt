///|
/// Pad occupied intervals with setup and travel time without changing
/// the source calendar. The local day boundary clips excess padding.
pub fn padded(
  busy : Array[Span],
  before~ : Int32,
  after~ : Int32,
) -> Array[Span]? {
  if before < 0 || after < 0 || before > 1440 || after > 1440 {
    return None
  }
  let reserved = []
  for s in busy {
    if !valid(s) {
      return None
    }
    reserved.push(Span::{
      start: (s.start - before).max(0),
      end: (s.end + after).min(1440),
    })
  }
  Some(reserved)
}
