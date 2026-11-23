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
test "path icons distinguish note kinds" {
  assert_eq(path_icon("notes/设计.md"), "file-text")
  assert_eq(path_icon("src/main.mbt"), "code")
  assert_eq(path_icon("assets/cover.png"), "image")
  assert_eq(path_icon("README"), "file")
  // Every name handed to the icon layer must exist in the vendored set.
  for path in ["notes/设计.md", "src/main.mbt", "assets/cover.png", "README"] {
    assert_true(@views.lucide_has(path_icon(path)))
  }
  assert_true(@views.lucide_has("folder"))
  assert_true(@views.lucide_has("folder-open"))
  assert_true(@views.lucide_has("map-pin"))
  assert_true(@views.lucide_has("eye"))
}

///|
test "system palette follows host scheme without changing explicit modes" {
  let prefs : @domain.ThemePrefs = {
    mode: @domain.SystemMode,
    accent: "#2D6A5A",
  }
  let light = palette_for(prefs)
  let dark = palette_for(prefs, system_dark=true)
  assert_false(light.is_dark)
  assert_true(dark.is_dark)
  assert_true(dark.background.not_equal(light.background))
  assert_true(dark.surface.not_equal(light.surface))
  // An explicit choice stays put even when the host reports the other scheme.
  assert_false(
    palette_for({ ..prefs, mode: @domain.LightMode, }, system_dark=true).is_dark,
  )
  assert_true(
    palette_for({ ..prefs, mode: @domain.DarkMode, }, system_dark=false).is_dark,
  )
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

///|
test "byte sizes keep warnings readable" {
  assert_eq(format_byte_size(512L), "512 B")
  assert_eq(format_byte_size(1_024L), "1 KB")
  assert_eq(format_byte_size(10_880L), "10.6 KB")
  assert_eq(format_byte_size(1_048_576L), "1 MB")
}
