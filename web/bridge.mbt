///|
#export_name("plan")
pub fn plan(lo : Int32, hi : Int32, duration : Int32, busy : String) -> String {
  @lib.solve(lo, hi, duration, busy)
}
