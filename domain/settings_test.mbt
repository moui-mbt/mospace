///|
test "app settings round trip" {
  let settings : @domain.AppSettings = {
    version: 1,
    language: @domain.En,
    open_mode: @domain.ReadNote,
    reading_width: 760.0,
    terminal: { shell: "/bin/zsh", font_size: 15.0, scrollback: 5_000, },
    remote: {
      host: "me@buildbox",
      port: 2_222,
      identity: "~/.ssh/id_ed25519",
      timeout_seconds: 30,
    },
    ai: { endpoint: "http://127.0.0.1:8080/v1", model: "local-model", },
    theme: { mode: @domain.DarkMode, accent: "#B35A2F", },
  }
  let encoded = @domain.app_settings_to_json_string(settings)
  let decoded = @domain.app_settings_from_json_string(encoded).unwrap()
  assert_eq(decoded, settings)
}

///|
test "app settings fall back per field on damaged records" {
  let decoded = @domain.app_settings_from_json_string(
    "{\"version\":1,\"reading_width\":\"wide\",\"terminal\":{\"shell\":\"/bin/fish\"}}",
  ).unwrap()
  let base = @domain.AppSettings::default()
  assert_eq(decoded.reading_width, base.reading_width)
  assert_eq(decoded.terminal.shell, "/bin/fish")
  assert_eq(decoded.terminal.font_size, base.terminal.font_size)
  assert_eq(decoded.open_mode, base.open_mode)
  assert_eq(decoded.language, @domain.Zh)
  assert_true(@domain.app_settings_from_json_string("{") is None)
}

///|
test "interface language persists and defaults to Chinese" {
  let encoded = @domain.app_settings_to_json_string({
    ..@domain.AppSettings::default(),
    language: @domain.En,
  })
  assert_true(encoded.contains("\"language\": \"en\""))
  let decoded = @domain.app_settings_from_json_string(encoded).unwrap()
  assert_eq(decoded.language, @domain.En)
  assert_eq(@domain.language_from_label("en"), @domain.En)
  assert_eq(@domain.language_from_label("zh"), @domain.Zh)
  assert_eq(@domain.language_from_label("bogus"), @domain.Zh)
}

///|
test "app settings clamp out-of-range values" {
  let decoded = @domain.app_settings_from_json_string(
    "{\"version\":1,\"reading_width\":2000,\"terminal\":{\"font_size\":40,\"scrollback\":1},\"remote\":{\"host\":\"  me@buildbox  \",\"port\":70000,\"timeout_seconds\":0}}",
  ).unwrap()
  assert_eq(decoded.reading_width, 900.0)
  assert_eq(decoded.terminal.font_size, 20.0)
  assert_eq(decoded.terminal.scrollback, 200)
  assert_eq(decoded.remote.host, "me@buildbox")
  assert_eq(decoded.remote.port, 65_535)
  assert_eq(decoded.remote.timeout_seconds, 3)
}

///|
test "accent colors normalize to canonical hex" {
  assert_eq(@domain.normalize_accent_color("#2d6a5a"), Some("#2D6A5A"))
  assert_eq(@domain.normalize_accent_color("2D6A5A"), Some("#2D6A5A"))
  assert_eq(@domain.normalize_accent_color("#abc"), Some("#AABBCC"))
  assert_eq(@domain.normalize_accent_color("  #fff  "), Some("#FFFFFF"))
  assert_true(@domain.normalize_accent_color("#12") is None)
  assert_true(@domain.normalize_accent_color("teal") is None)
}

///|
test "system theme mode persists and resolves against host appearance" {
  let decoded = @domain.app_settings_from_json_string(
    "{\"version\":1,\"theme\":{\"mode\":\"system\",\"accent\":\"#2D6A5A\"}}",
  ).unwrap()
  assert_eq(decoded.theme.mode, @domain.SystemMode)
  assert_eq(@domain.theme_mode_from_label("system"), @domain.SystemMode)
  assert_eq(@domain.theme_mode_from_label("light"), @domain.LightMode)
  assert_eq(@domain.theme_mode_from_label("bogus"), @domain.LightMode)
  assert_eq(@domain.SystemMode.resolve(true), @domain.DarkMode)
  assert_eq(@domain.SystemMode.resolve(false), @domain.LightMode)
  // Explicit choices always win; the host scheme only feeds SystemMode.
  assert_eq(@domain.LightMode.resolve(true), @domain.LightMode)
  assert_eq(@domain.DarkMode.resolve(false), @domain.DarkMode)
}

///|
test "theme falls back to the default accent when damaged" {
  let decoded = @domain.app_settings_from_json_string(
    "{\"version\":1,\"theme\":{\"mode\":\"dark\",\"accent\":\"nope\"}}",
  ).unwrap()
  assert_eq(decoded.theme.mode, @domain.DarkMode)
  assert_eq(decoded.theme.accent, @domain.ThemePrefs::default().accent)
}

///|
test "workspace config round trip" {
  let config : @domain.WorkspaceConfig = {
    ..@domain.WorkspaceConfig::default(),
    ignore: ["node_modules", "*.tmp"],
    follow_symlinks: true,
    max_text_bytes: 4_096,
  }
  let encoded = @domain.workspace_config_to_json_string(config)
  let decoded = @domain.workspace_config_from_json_string(encoded).unwrap()
  assert_eq(decoded, config)
}

///|
test "workspace config ignores malformed entries and missing fields" {
  let decoded = @domain.workspace_config_from_json_string(
    "{\"version\":1,\"ignore\":[\"vendor\",3],\"future\":true}",
  ).unwrap()
  assert_eq(decoded.ignore, ["vendor"])
  assert_false(decoded.follow_symlinks)
  assert_true(@domain.workspace_config_from_json_string("[]") is None)
}
