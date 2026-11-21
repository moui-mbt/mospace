///|
test "workspace theme reuses the paper palette" {
  let theme = app_theme()
  assert_true(theme.palette.background.equal(ui_background()))
  assert_true(theme.palette.surface.equal(ui_surface()))
  assert_true(theme.palette.foreground.equal(ui_text()))
  assert_true(theme.palette.outline.equal(ui_border()))
  assert_true(theme.palette.primary.equal(ui_accent()))
  assert_true(window_background_color().equal(ui_background()))
  assert_true(ui_accent().not_equal(ui_text()))
  assert_true(ui_border().not_equal(ui_border_soft()))
}

///|
test "path glyphs distinguish note kinds" {
  assert_eq(path_glyph("notes/设计.md"), "¶")
  assert_eq(path_glyph("src/main.mbt"), "‹›")
  assert_eq(path_glyph("assets/cover.png"), "▧")
  assert_eq(path_glyph("README"), "·")
}

///|
test "presented overlays snap in instead of fading through" {
  let theme = app_theme()
  // The overlay enter fade samples `normal_ms`; zeroing it is what keeps a
  // dialog opaque on its first painted frame at any frame rate.
  assert_eq(theme.motion.normal_ms, 0.0)
  // Press/hover feedback still uses the fast tier.
  assert_eq(theme.motion.fast_ms, @core.MotionScale::default().fast_ms)
}
