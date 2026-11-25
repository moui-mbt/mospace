///|
/// MoSpace visual system.
///
/// The palette follows Winc's warm paper tokens (paper / ink / soft / rule /
/// card) in light mode and an ink-dark counterpart in dark mode. The accent is
/// user-selectable: every tinted surface (`accent_soft`, `selected`) is derived
/// from the chosen seed, so a custom color propagates through tabs, rails and
/// focus rings without repainting call sites.
fn rgb(r : Int32, g : Int32, b : Int32) -> @core.Color {
  @core.Color::rgba(
    r=r.to_double() / 255.0,
    g=g.to_double() / 255.0,
    b=b.to_double() / 255.0,
    a=1.0,
  )
}

///|
/// One resolved set of visual tokens. The UI reads these through the `ui_*`
/// accessors below so a theme switch only swaps the `palette_state` cell.
priv struct Palette {
  background : @core.Color
  surface : @core.Color
  surface_alt : @core.Color
  text : @core.Color
  muted : @core.Color
  faint : @core.Color
  accent : @core.Color
  accent_soft : @core.Color
  accent_soft_hover : @core.Color
  on_accent : @core.Color
  hover : @core.Color
  selected : @core.Color
  border : @core.Color
  border_soft : @core.Color
  danger : @core.Color
  warning : @core.Color
  code_bg : @core.Color
  transparent : @core.Color
  is_dark : Bool
}

///|
let palette_state : Ref[Palette] = Ref(
  palette_for(@domain.ThemePrefs::default()),
)

///|
fn digit_value(ch : Char) -> Int32 {
  if ch >= '0' && ch <= '9' {
    ch.to_int() - '0'.to_int()
  } else if ch >= 'a' && ch <= 'f' {
    ch.to_int() - 'a'.to_int() + 10
  } else {
    ch.to_int() - 'A'.to_int() + 10
  }
}

///|
/// Decode the canonical `#RRGGBB` form produced by
/// `@domain.normalize_accent_color`. A malformed value degrades to the default
/// teal instead of panicking, which keeps hand-edited settings harmless.
fn accent_color(prefs : @domain.ThemePrefs) -> @core.Color {
  let hex = @domain.normalize_accent_color(prefs.accent).unwrap_or(
    @domain.ThemePrefs::default().accent,
  )
  let chars = hex.to_array()
  let channel = fn(index : Int32) {
    digit_value(chars[index]) * 16 + digit_value(chars[index + 1])
  }
  rgb(channel(1), channel(3), channel(5))
}

///|
/// Resolve a canonical `#RRGGBB` seed into a paint. Used by the appearance
/// settings to show presets and the live preview before they are applied.
fn seed_color(hex : String) -> @core.Color {
  accent_color({ mode: @domain.LightMode, accent: hex, })
}

///|
/// Readable foreground for an accent fill: white on dark seeds, near-black on
/// light ones (same rule MoUI's palette uses).
fn on_fill(fill : @core.Color) -> @core.Color {
  let lum = fill.r * 0.299 + fill.g * 0.587 + fill.b * 0.114
  if lum < 0.55 {
    @core.Color::white()
  } else {
    @core.Color::rgba(r=0.10, g=0.10, b=0.12)
  }
}

///|
fn palette_for(
  prefs : @domain.ThemePrefs,
  system_dark~ : Bool = false,
) -> Palette {
  let seed = accent_color(prefs)
  if prefs.mode.resolve(system_dark) is @domain.DarkMode {
    // Dark seeds need a lift before they can carry text on an ink surface;
    // the tinted containers are then mixed toward that surface.
    let surface = rgb(35, 38, 41)
    let accent = seed.lighten(0.32)
    {
      background: rgb(24, 26, 28),
      surface,
      surface_alt: rgb(42, 46, 50),
      text: rgb(232, 230, 225),
      muted: rgb(166, 160, 150),
      faint: rgb(116, 111, 103),
      accent,
      accent_soft: accent.mix(surface, 0.78),
      accent_soft_hover: accent.mix(surface, 0.68),
      on_accent: on_fill(accent),
      hover: rgb(31, 34, 37),
      selected: accent.mix(surface, 0.88),
      border: rgb(56, 61, 66),
      border_soft: rgb(47, 52, 56),
      danger: rgb(224, 122, 110),
      warning: rgb(217, 168, 78),
      code_bg: rgb(30, 33, 36),
      transparent: @core.Color::transparent(),
      is_dark: true,
    }
  } else {
    let surface = rgb(255, 255, 255)
    {
      background: rgb(243, 241, 235),
      surface,
      surface_alt: rgb(248, 246, 241),
      text: rgb(36, 34, 31),
      muted: rgb(122, 116, 106),
      faint: rgb(158, 151, 140),
      accent: seed,
      accent_soft: seed.mix(surface, 0.86),
      accent_soft_hover: seed.mix(surface, 0.78),
      on_accent: on_fill(seed),
      hover: rgb(245, 242, 236),
      selected: seed.mix(surface, 0.92),
      border: rgb(224, 218, 208),
      border_soft: rgb(236, 231, 224),
      danger: rgb(176, 64, 55),
      warning: rgb(164, 116, 28),
      code_bg: rgb(251, 250, 246),
      transparent: @core.Color::transparent(),
      is_dark: false,
    }
  }
}

///|
/// Swap the runtime palette. Every view reads the tokens through accessors, so
/// the next painted frame picks up the new mode and accent; note sessions get
/// re-paletted by the settings handler because they own a copy. A system
/// preference is resolved from the host appearance before the palette is built.
pub fn apply_theme(
  prefs : @domain.ThemePrefs,
  system_dark~ : Bool = false,
) -> Unit {
  palette_state.val = palette_for(prefs.clamp(), system_dark~)
}

///|
fn ui_background() -> @core.Color {
  palette_state.val.background
}

///|
fn ui_surface() -> @core.Color {
  palette_state.val.surface
}

///|
fn ui_surface_alt() -> @core.Color {
  palette_state.val.surface_alt
}

///|
fn ui_text() -> @core.Color {
  palette_state.val.text
}

///|
fn ui_muted() -> @core.Color {
  palette_state.val.muted
}

///|
fn ui_faint() -> @core.Color {
  palette_state.val.faint
}

///|
fn ui_accent() -> @core.Color {
  palette_state.val.accent
}

///|
/// Terminal text selection: more saturated than a hover tint so a cell range
/// stays visible against the code background and coloured shell output.
fn ui_terminal_selection() -> @core.Color {
  ui_accent().mix(ui_code_bg(), 0.62)
}

///|
fn ui_accent_soft() -> @core.Color {
  palette_state.val.accent_soft
}

///|
fn ui_accent_soft_hover() -> @core.Color {
  palette_state.val.accent_soft_hover
}

///|
fn ui_on_accent() -> @core.Color {
  palette_state.val.on_accent
}

///|
fn ui_hover() -> @core.Color {
  palette_state.val.hover
}

///|
fn ui_selected() -> @core.Color {
  palette_state.val.selected
}

///|
fn ui_border() -> @core.Color {
  palette_state.val.border
}

///|
fn ui_border_soft() -> @core.Color {
  palette_state.val.border_soft
}

///|
fn ui_danger() -> @core.Color {
  palette_state.val.danger
}

///|
fn ui_warning() -> @core.Color {
  palette_state.val.warning
}

///|
fn ui_code_bg() -> @core.Color {
  palette_state.val.code_bg
}

///|
fn ui_transparent() -> @core.Color {
  palette_state.val.transparent
}

///|
/// Window background used by the macOS transparent-titlebar host so the native
/// titlebar and the app canvas share one color.
pub fn window_background_color() -> @core.Color {
  ui_background()
}

///|
fn ui_font(size : Double) -> @core.FontSpec {
  @core.FontSpec::new(families=@core.FontFamilyStack::system_ui(), size~)
}

///|
/// The font for a field that lives inside a panel rather than in a form. The
/// ambient text-field font is the theme's body face, sized for reading; inside
/// the sidebar and the remote page the box is 34pt tall with a 4pt vertical
/// inset, so the body size overflows the caret and the placeholder. Every panel
/// field goes through here so the two stay in step.
fn panel_field_style(size : Double) -> @style.TextFieldStyle {
  let base = @style.TextFieldStyle::filled()
  { ..base, font: ui_font(size), }
}

///|
fn serif_font(size : Double) -> @core.FontSpec {
  @core.FontSpec::new(families=@core.FontFamilyStack::serif(), size~)
}

///|
fn mono_font(size : Double) -> @core.FontSpec {
  @core.FontSpec::new(families=@core.FontFamilyStack::monospace(), size~)
}

///|
/// Dialogs and sheets must land opaque on their first painted frame.
///
/// MoUI fades a presented overlay subtree in over `motion.normal_ms`, stepped
/// by the animation clock — and on the X11 host the clock advances a fixed
/// 16 ms per *painted* frame, not per wall-clock millisecond. At this app's
/// frame rate that stretches the nominal 180 ms fade into a visible interval
/// of translucent panels (~0.4 s; over a second in a debug build), so the note
/// text underneath reads through the dialog. Zeroing this one tier makes the
/// surface snap to full opacity: `normal_ms` in a subtree's environment is
/// sampled only by the overlay enter fade (the exit ghost samples the runtime
/// environment, so a closing dialog still fades out). Press feedback keeps its
/// `fast_ms` fade.
fn overlay_motion() -> @core.MotionScale {
  { ..@core.MotionScale::default(), normal_ms: 0.0, }
}

///|
/// Hover tooltips ride the `Overlay` surface token, which the desktop preset
/// resolves to a near-white glass — light text on a light chip. Keep the
/// theme's text scale but paint the chip with the app's raised surface so the
/// hint stays readable over any pane in both schemes.
fn tooltip_theme() -> @core.Theme {
  let base = app_theme()
  base.with_surfaces(@core.SurfaceScale::{
    base: base.surfaces.base,
    raised: base.surfaces.raised,
    overlay: @core.Brush::solid(ui_surface_alt()),
  })
}

///|
/// The app palette: paper or ink surfaces, contrast text, one user accent.
/// Seeding MoUI's control tokens from the same colors keeps buttons, focus
/// rings and text fields in step with the hand-painted surfaces.
fn app_theme() -> @core.Theme {
  let palette = palette_state.val
  let base = if palette.is_dark {
    @views.desktop_dark_theme()
  } else {
    @views.desktop_light_theme()
  }
  @views.theme(
    base~,
    palette=@core.ColorPalette::from_seed(
      primary=palette.accent,
      if palette.is_dark {
        Dark
      } else {
        Light
      },
      foreground=palette.text,
      background=palette.background,
      surface=palette.surface,
      surface_variant=palette.surface_alt,
      outline=palette.border,
      muted=palette.muted,
    ),
    motion=overlay_motion(),
  )
}

///|
/// A quiet control style for icon rails, tab bars and document toolbars:
/// transparent at rest, a wash on hover, an accent-tinted wash while pressed.
/// The default Ghost variant would use ink foreground, which is too loud for
/// repeated chrome.
fn quiet_button_style() -> @views.ButtonStyle {
  let clear = @core.Brush::solid(ui_transparent())
  let normal = @views.new_control_state_style(
    foreground=ui_muted(),
    background=clear,
    radius=7.0,
  )
  let hovered = @views.new_control_state_style(
    foreground=ui_text(),
    background=@core.Brush::solid(ui_hover()),
    radius=7.0,
  )
  let pressed = @views.new_control_state_style(
    foreground=ui_text(),
    background=@core.Brush::solid(ui_selected()),
    radius=7.0,
  )
  let disabled = @views.new_control_state_style(
    foreground=ui_faint(),
    background=clear,
    radius=7.0,
  )
  @views.ButtonStyle::new(normal~, hovered~, pressed~, disabled~)
}

///|
/// Selected-state rail control: tinted accent surface, accent label, slightly
/// deeper tint on hover. Reads as a current location, not a pressed button.
fn rail_active_style() -> @views.ButtonStyle {
  let normal = @views.new_control_state_style(
    foreground=ui_accent(),
    background=@core.Brush::solid(ui_accent_soft()),
    radius=7.0,
  )
  let hovered = @views.new_control_state_style(
    foreground=ui_accent(),
    background=@core.Brush::solid(ui_accent_soft_hover()),
    radius=7.0,
  )
  let pressed = @views.new_control_state_style(
    foreground=ui_accent(),
    background=@core.Brush::solid(ui_accent_soft_hover()),
    radius=7.0,
  )
  let disabled = @views.new_control_state_style(
    foreground=ui_accent(),
    background=@core.Brush::solid(ui_accent_soft()),
    radius=7.0,
  )
  @views.ButtonStyle::new(normal~, hovered~, pressed~, disabled~)
}

///|
/// A clickable accent swatch for the appearance settings: filled with the
/// candidate seed, a check mark in the readable foreground while selected, and
/// a two-pixel ink rim on the active choice so close hues stay distinguishable.
fn swatch_button_style(
  color : @core.Color,
  selected : Bool,
) -> @views.ButtonStyle {
  let rim = @core.BorderStyle::new(
    brush=@core.Brush::solid(
      if selected {
        ui_text()
      } else {
        ui_border_soft()
      },
    ),
    width=if selected { 2.0 } else { 1.0 },
  )
  let normal = @views.new_control_state_style(
    foreground=on_fill(color),
    background=@core.Brush::solid(color),
    border=rim,
    radius=8.0,
  )
  let hovered = @views.new_control_state_style(
    foreground=on_fill(color),
    background=@core.Brush::solid(color.lighten(0.06)),
    border=rim,
    radius=8.0,
  )
  let pressed = @views.new_control_state_style(
    foreground=on_fill(color),
    background=@core.Brush::solid(color.darken(0.06)),
    border=rim,
    radius=8.0,
  )
  let disabled = normal
  @views.ButtonStyle::new(normal~, hovered~, pressed~, disabled~)
}

///|
/// Small square brand anchor used by the top bar and the welcome stage.
fn brand_mark(size : Double) -> @core.View[Msg] {
  @views.container(
    @views.text("M", role=Title, width=size, height=size, align=TextCenter)
    .font(serif_font(size * 0.62))
    .foreground(ui_on_accent()),
    width=size,
    height=size,
    background=ui_accent(),
    corner_radius=size * 0.28,
    padding=0.0,
  )
}

///|
/// A keyboard keycap: raised face, hairline edge, monospace legend.
fn keycap(text : String, width : Double) -> @core.View[Msg] {
  @views.container(
    @views.text(text, role=Caption, width~, height=14.0, align=TextCenter)
    .font(mono_font(9.5))
    .foreground(ui_faint()),
    width~,
    height=18.0,
    background=ui_surface(),
    corner_radius=4.0,
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(ui_border_soft()),
        width=1.0,
      ),
    ),
    padding=0.0,
  )
}

///|
fn shortcut_hint(
  keys : String,
  width : Double,
  text : String,
) -> @core.View[Msg] {
  @views.row(
    [
      keycap(keys, width),
      @views.text(text, role=Caption, width=64.0, height=18.0, align=TextStart)
      .font(ui_font(10.5))
      .foreground(ui_faint()),
    ],
    spacing=6.0,
    align=Center,
  )
}

///|
fn count_pill(text : String, active : Bool) -> @core.View[Msg] {
  @views.container(
    @views.text(text, role=Caption, width=28.0, height=16.0, align=TextCenter)
    .font(mono_font(9.5))
    .foreground(if active { ui_accent() } else { ui_faint() }),
    width=28.0,
    height=18.0,
    background=if active { ui_accent_soft() } else { ui_surface_alt() },
    corner_radius=9.0,
    padding=0.0,
  )
}

///|
/// Markdown links and WikiLinks carry the accent instead of the editor
/// library's default blue, so reading and WYSIWYG sheets use the same
/// actionable color as tabs and selected rows. The base sheet follows the
/// light/dark mode.
pub fn rich_text_palette() -> @moui_richtext.MarkdownRichTextPalette {
  let base = if palette_state.val.is_dark {
    @moui_richtext.MarkdownRichTextPalette::dark()
  } else {
    @moui_richtext.MarkdownRichTextPalette::light()
  }
  { ..base, link: ui_accent(), }
}

///|
/// Wikilink parsing is opt-in and the routing scheme stays app-owned: the
/// library only prefixes raw targets with `mospace-wiki:` when they leave it.
fn wiki_link_options() -> @moui_richtext.MarkdownWikiLinkOptions? {
  Some(@moui_richtext.MarkdownWikiLinkOptions::new(WIKI_SCHEME_PREFIX))
}

///|
/// Every note session is created with the MoSpace palette and wikilink syntax,
/// so the first frame already paints links in the app accent, without a
/// re-projection pass.
pub fn note_session(source : String) -> @moui_richtext.MarkdownDocumentSession {
  let session = @moui_richtext.MarkdownDocumentSession::new(source)
  session
  .with_rich_text_palette(Some(rich_text_palette()))
  .with_wiki_links(wiki_link_options())
}

///|
/// Re-apply links and inline styles to every open note session. Sessions own a
/// copy of the palette, so a mode or accent switch must refresh them or open
/// notes keep the previous theme until they are reopened.
pub fn refresh_note_palettes(
  sessions : Map[String, @moui_richtext.MarkdownDocumentSession],
) -> Unit {
  let palette = rich_text_palette()
  let keys : Array[String] = []
  for key, _ in sessions.iter2() {
    keys.push(key)
  }
  for key in keys {
    match sessions.get(key) {
      Some(session) =>
        sessions.set(key, session.with_rich_text_palette(Some(palette)))
      None => ()
    }
  }
}
