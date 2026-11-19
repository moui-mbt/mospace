///|
test "fit budget turns points into width units" {
  // One unit is a tenth of the font size: 220pt at 11pt holds 200 units.
  assert_eq(fit_budget(220.0, 11.0), 200)
  assert_eq(fit_budget(110.0, 11.0), 100)
  assert_eq(fit_budget(0.0, 11.0), 0)
}

///|
test "fit text keeps raw markers unless asked to clean" {
  assert_eq(fit_text("## 标题", 48, clean=false), "## 标题")
  assert_eq(fit_text("## 标题", 48, clean=true), "标题")
  assert_eq(fit_text("a".repeat(10), 24, clean=false), "aa…")
  assert_eq(file_name_of("notes/2026/设计.md"), "设计.md")
}
