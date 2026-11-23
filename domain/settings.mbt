///|
/// How a Markdown note opens: the editing sheet or the reading sheet.
#derive(Eq, Debug)
pub(all) enum NoteOpenMode {
  EditNote
  ReadNote
}

///|
pub fn NoteOpenMode::label(self : NoteOpenMode) -> String {
  match self {
    EditNote => "edit"
    ReadNote => "read"
  }
}

///|
pub fn note_open_mode_from_label(label : String) -> NoteOpenMode {
  if label == "read" {
    ReadNote
  } else {
    EditNote
  }
}

///|
/// Interface language. The app ships with Chinese and English strings; the
/// value is persisted with the rest of the application preferences, while the
/// session-only AI key remains excluded from that record.
#derive(Eq, Debug)
pub(all) enum Language {
  Zh
  En
}

///|
pub fn Language::label(self : Language) -> String {
  match self {
    Zh => "zh"
    En => "en"
  }
}

///|
pub fn Language::display_name(self : Language) -> String {
  match self {
    Zh => "中文"
    En => "English"
  }
}

///|
pub fn language_from_label(label : String) -> Language {
  match label {
    "en" => En
    _ => Zh
  }
}

///|
/// Base appearance. Custom accents apply in both modes; dark mode keeps the
/// same hue but raises its lightness for contrast on dark surfaces.
/// `SystemMode` follows the host's light/dark appearance and resolves to one
/// of the other two modes at paint time.
#derive(Eq, Debug)
pub(all) enum ThemeMode {
  LightMode
  DarkMode
  SystemMode
}

///|
pub fn ThemeMode::label(self : ThemeMode) -> String {
  match self {
    LightMode => "light"
    DarkMode => "dark"
    SystemMode => "system"
  }
}

///|
pub fn theme_mode_from_label(label : String) -> ThemeMode {
  match label {
    "dark" => DarkMode
    "system" => SystemMode
    _ => LightMode
  }
}

///|
/// Resolve a preference against the host appearance. An explicit light or dark
/// choice wins; only `SystemMode` consults the host.
pub fn ThemeMode::resolve(self : ThemeMode, system_dark : Bool) -> ThemeMode {
  match self {
    SystemMode => if system_dark { DarkMode } else { LightMode }
    _ => self
  }
}

///|
/// Appearance preferences. `accent` is a canonical `#RRGGBB` string; malformed
/// values fall back to the default teal when clamped.
#derive(Eq, Debug)
pub(all) struct ThemePrefs {
  mode : ThemeMode
  accent : String
}

///|
pub fn ThemePrefs::default() -> ThemePrefs {
  { mode: LightMode, accent: "#2D6A5A", }
}

///|
pub fn ThemePrefs::clamp(self : ThemePrefs) -> ThemePrefs {
  {
    ..self,
    accent: normalize_accent_color(self.accent).unwrap_or(
      ThemePrefs::default().accent,
    ),
  }
}

///|
fn accent_hex_pair(chars : Array[Char], start : Int32) -> Int32? {
  match (hex_value(chars[start]), hex_value(chars[start + 1])) {
    (Some(high), Some(low)) => Some(high * 16 + low)
    _ => None
  }
}

///|
fn accent_hex_text(value : Int32) -> String {
  let digits = "0123456789ABCDEF"
  let high = match digits.get_char(value / 16) {
    Some(ch) => ch
    None => '0'
  }
  let low = match digits.get_char(value % 16) {
    Some(ch) => ch
    None => '0'
  }
  let out = StringBuilder()
  out.write_char(high)
  out.write_char(low)
  out.to_string()
}

///|
/// Normalize a user-entered accent color to canonical `#RRGGBB`. Accepts
/// `#RGB`, `#RRGGBB`, and the same digits without a leading `#`; anything
/// else is rejected so the UI can keep an in-progress draft without applying
/// a broken palette.
pub fn normalize_accent_color(text : String) -> String? {
  let chars = text.trim().to_array()
  let offset = if chars.length() > 0 && chars[0] == '#' { 1 } else { 0 }
  let count = chars.length() - offset
  let channels : (Int32, Int32, Int32)? = match count {
    3 =>
      match
        (
          hex_value(chars[offset]),
          hex_value(chars[offset + 1]),
          hex_value(chars[offset + 2]),
        ) {
        (Some(r), Some(g), Some(b)) => Some((r * 17, g * 17, b * 17))
        _ => None
      }
    6 =>
      match
        (
          accent_hex_pair(chars, offset),
          accent_hex_pair(chars, offset + 2),
          accent_hex_pair(chars, offset + 4),
        ) {
        (Some(r), Some(g), Some(b)) => Some((r, g, b))
        _ => None
      }
    _ => None
  }
  match channels {
    Some((r, g, b)) =>
      Some("#" + accent_hex_text(r) + accent_hex_text(g) + accent_hex_text(b))
    None => None
  }
}

///|
/// Terminal preferences. `shell` is the program the PTY bridge starts; an
/// empty string means the platform default (`$SHELL`, then `/bin/sh`).
#derive(Eq, Debug)
pub(all) struct TerminalPrefs {
  shell : String
  font_size : Double
  scrollback : Int32
}

///|
pub fn TerminalPrefs::default() -> TerminalPrefs {
  { shell: "", font_size: 13.0, scrollback: 2_000, }
}

///|
pub fn TerminalPrefs::clamp(self : TerminalPrefs) -> TerminalPrefs {
  {
    ..self,
    font_size: self.font_size.max(10.0).min(20.0),
    scrollback: self.scrollback.max(200).min(20_000),
  }
}

///|
/// Remote SSH preferences used by the remote folder browser. `host` is the
/// last host the panel connected to; port, key and timeout are the connection
/// defaults. `identity` is a path to a private key, empty means the system
/// ssh config and agent decide.
#derive(Eq, Debug)
pub(all) struct RemotePrefs {
  host : String
  port : Int32
  identity : String
  timeout_seconds : Int32
}

///|
pub fn RemotePrefs::default() -> RemotePrefs {
  { host: "", port: 22, identity: "", timeout_seconds: 15, }
}

///|
pub fn RemotePrefs::clamp(self : RemotePrefs) -> RemotePrefs {
  {
    ..self,
    host: self.host.trim().to_owned(),
    port: self.port.max(1).min(65_535),
    timeout_seconds: self.timeout_seconds.max(3).min(120),
  }
}

///|
/// AI provider endpoint and model. The API key is deliberately not part of
/// this record: it stays in the session and is never written to disk.
#derive(Eq, Debug)
pub(all) struct AiPrefs {
  endpoint : String
  model : String
}

///|
pub fn AiPrefs::default() -> AiPrefs {
  { endpoint: "", model: "", }
}

///|
/// Application preferences, stored as one versioned JSON record in the
/// platform settings store (never inside the workspace). Workspace policy
/// (ignore rules, size ceiling) is a different record that lives in
/// `.mospace/workspace.json`.
#derive(Eq, Debug)
pub(all) struct AppSettings {
  version : Int32
  language : Language
  open_mode : NoteOpenMode
  reading_width : Double
  terminal : TerminalPrefs
  remote : RemotePrefs
  ai : AiPrefs
  theme : ThemePrefs
}

///|
pub fn AppSettings::default() -> AppSettings {
  {
    version: 1,
    language: Zh,
    open_mode: EditNote,
    reading_width: 680.0,
    terminal: TerminalPrefs::default(),
    remote: RemotePrefs::default(),
    ai: AiPrefs::default(),
    theme: ThemePrefs::default(),
  }
}

///|
pub fn AppSettings::clamp(self : AppSettings) -> AppSettings {
  {
    ..self,
    reading_width: self.reading_width.max(520.0).min(900.0),
    terminal: self.terminal.clamp(),
    remote: self.remote.clamp(),
    theme: self.theme.clamp(),
  }
}

///|
fn settings_string_field(obj : Map[String, Json], name : String) -> String? {
  match obj.get(name) {
    Some(Json::String(value)) => Some(value)
    _ => None
  }
}

///|
fn settings_number_field(obj : Map[String, Json], name : String) -> Double? {
  match obj.get(name) {
    Some(Json::Number(value, ..)) => Some(value)
    _ => None
  }
}

///|
fn settings_bool_field(obj : Map[String, Json], name : String) -> Bool? {
  match obj.get(name) {
    Some(Json::True) => Some(true)
    Some(Json::False) => Some(false)
    _ => None
  }
}

///|
fn settings_string_array_field(
  obj : Map[String, Json],
  name : String,
) -> Array[String]? {
  match obj.get(name) {
    Some(Json::Array(items)) => {
      let values : Array[String] = []
      for item in items {
        match item {
          Json::String(value) => values.push(value)
          _ => ()
        }
      }
      Some(values)
    }
    _ => None
  }
}

///|
fn terminal_prefs_to_json(prefs : TerminalPrefs) -> Json {
  let obj : Map[String, Json] = Map([])
  obj["shell"] = Json::string(prefs.shell)
  obj["font_size"] = Json::number(prefs.font_size)
  obj["scrollback"] = Json::number(prefs.scrollback.to_double())
  Json::object(obj)
}

///|
fn terminal_prefs_from_json(json : Json, base : TerminalPrefs) -> TerminalPrefs {
  match json {
    Json::Object(obj) =>
      {
        shell: settings_string_field(obj, "shell").unwrap_or(base.shell),
        font_size: settings_number_field(obj, "font_size").unwrap_or(
          base.font_size,
        ),
        scrollback: settings_number_field(obj, "scrollback")
        .map(value => value.to_int())
        .unwrap_or(base.scrollback),
      }
    _ => base
  }
}

///|
fn remote_prefs_to_json(prefs : RemotePrefs) -> Json {
  let obj : Map[String, Json] = Map([])
  obj["host"] = Json::string(prefs.host)
  obj["port"] = Json::number(prefs.port.to_double())
  obj["identity"] = Json::string(prefs.identity)
  obj["timeout_seconds"] = Json::number(prefs.timeout_seconds.to_double())
  Json::object(obj)
}

///|
fn remote_prefs_from_json(json : Json, base : RemotePrefs) -> RemotePrefs {
  match json {
    Json::Object(obj) =>
      {
        host: settings_string_field(obj, "host").unwrap_or(base.host),
        port: settings_number_field(obj, "port")
        .map(value => value.to_int())
        .unwrap_or(base.port),
        identity: settings_string_field(obj, "identity").unwrap_or(
          base.identity,
        ),
        timeout_seconds: settings_number_field(obj, "timeout_seconds")
        .map(value => value.to_int())
        .unwrap_or(base.timeout_seconds),
      }
    _ => base
  }
}

///|
fn ai_prefs_to_json(prefs : AiPrefs) -> Json {
  let obj : Map[String, Json] = Map([])
  obj["endpoint"] = Json::string(prefs.endpoint)
  obj["model"] = Json::string(prefs.model)
  Json::object(obj)
}

///|
fn ai_prefs_from_json(json : Json, base : AiPrefs) -> AiPrefs {
  match json {
    Json::Object(obj) =>
      {
        endpoint: settings_string_field(obj, "endpoint").unwrap_or(
          base.endpoint,
        ),
        model: settings_string_field(obj, "model").unwrap_or(base.model),
      }
    _ => base
  }
}

///|
fn theme_prefs_to_json(prefs : ThemePrefs) -> Json {
  let obj : Map[String, Json] = Map([])
  obj["mode"] = Json::string(prefs.mode.label())
  obj["accent"] = Json::string(prefs.accent)
  Json::object(obj)
}

///|
fn theme_prefs_from_json(json : Json, base : ThemePrefs) -> ThemePrefs {
  match json {
    Json::Object(obj) =>
      {
        mode: match settings_string_field(obj, "mode") {
          Some(label) => theme_mode_from_label(label)
          None => base.mode
        },
        accent: match settings_string_field(obj, "accent") {
          Some(value) => normalize_accent_color(value).unwrap_or(base.accent)
          None => base.accent
        },
      }
    _ => base
  }
}

///|
/// Serialize application preferences. Versioned and content-free: it holds
/// window and tool preferences, never note text or credentials.
pub fn app_settings_to_json_string(settings : AppSettings) -> String {
  let obj : Map[String, Json] = Map([])
  obj["version"] = Json::number(settings.version.to_double())
  obj["language"] = Json::string(settings.language.label())
  obj["open_mode"] = Json::string(settings.open_mode.label())
  obj["reading_width"] = Json::number(settings.reading_width)
  obj["terminal"] = terminal_prefs_to_json(settings.terminal)
  obj["remote"] = remote_prefs_to_json(settings.remote)
  obj["ai"] = ai_prefs_to_json(settings.ai)
  obj["theme"] = theme_prefs_to_json(settings.theme)
  Json::object(obj).stringify(indent=2)
}

///|
/// Parse application preferences. Missing or malformed fields fall back to the
/// default for that field so a partial record never blocks startup.
pub fn app_settings_from_json_string(text : String) -> AppSettings? {
  let parsed = Some(@json.parse(text)) catch { _ => None }
  match parsed {
    Some(Json::Object(obj)) => {
      let base = AppSettings::default()
      let language = match settings_string_field(obj, "language") {
        Some(label) => language_from_label(label)
        None => base.language
      }
      let open_mode = match settings_string_field(obj, "open_mode") {
        Some(label) => note_open_mode_from_label(label)
        None => base.open_mode
      }
      let terminal = terminal_prefs_from_json(
        obj.get("terminal").unwrap_or(Json::string("")),
        base.terminal,
      )
      let remote = remote_prefs_from_json(
        obj.get("remote").unwrap_or(Json::string("")),
        base.remote,
      )
      let ai = ai_prefs_from_json(
        obj.get("ai").unwrap_or(Json::string("")),
        base.ai,
      )
      let theme = theme_prefs_from_json(
        obj.get("theme").unwrap_or(Json::string("")),
        base.theme,
      )
      Some(
        {
          version: settings_number_field(obj, "version")
          .map(value => value.to_int())
          .unwrap_or(base.version),
          language,
          open_mode,
          reading_width: settings_number_field(obj, "reading_width").unwrap_or(
            base.reading_width,
          ),
          terminal,
          remote,
          ai,
          theme,
        }.clamp(),
      )
    }
    _ => None
  }
}

///|
/// Serialize workspace policy. `ignore` is kept verbatim so a hand-edited
/// record survives a round trip through the settings page.
pub fn workspace_config_to_json_string(config : WorkspaceConfig) -> String {
  let obj : Map[String, Json] = Map([])
  obj["version"] = Json::number(config.version.to_double())
  let ignore : Array[Json] = []
  for pattern in config.ignore {
    ignore.push(Json::string(pattern))
  }
  obj["ignore"] = Json::array(ignore)
  obj["follow_symlinks"] = Json::boolean(config.follow_symlinks)
  obj["max_text_bytes"] = Json::number(config.max_text_bytes.to_double())
  Json::object(obj).stringify(indent=2)
}

///|
/// Parse workspace policy. Invalid fields fall back to the default so a
/// damaged record degrades to the built-in policy instead of an empty
/// workspace.
pub fn workspace_config_from_json_string(text : String) -> WorkspaceConfig? {
  let parsed = Some(@json.parse(text)) catch { _ => None }
  match parsed {
    Some(Json::Object(obj)) => {
      let base = WorkspaceConfig::default()
      let ignore = match settings_string_array_field(obj, "ignore") {
        Some(values) => values
        None => base.ignore
      }
      Some({
        version: settings_number_field(obj, "version")
        .map(value => value.to_int())
        .unwrap_or(base.version),
        ignore,
        follow_symlinks: settings_bool_field(obj, "follow_symlinks").unwrap_or(
          base.follow_symlinks,
        ),
        max_text_bytes: settings_number_field(obj, "max_text_bytes")
        .map(value => value.to_int64())
        .unwrap_or(base.max_text_bytes),
      })
    }
    _ => None
  }
}
