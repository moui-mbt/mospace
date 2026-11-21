///|
/// MoSpace visual system.
///
/// The palette follows Winc's warm paper tokens (paper / ink / soft / rule /
/// card) and keeps a single teal accent. Motty contributes the dense,
/// grouped navigation rhythm: full-width rows, a quiet rail, and a selected
/// state that reads as a tinted surface rather than a border.
fn rgb(r : Int32, g : Int32, b : Int32) -> @core.Color {
  @core.Color::rgba(
    r=r.to_double() / 255.0,
    g=g.to_double() / 255.0,
    b=b.to_double() / 255.0,
    a=1.0,
  )
}

///|
let ui_background : @core.Color = rgb(243, 241, 235)

///|
let ui_surface : @core.Color = rgb(255, 255, 255)

///|
let ui_surface_alt : @core.Color = rgb(248, 246, 241)

///|
let ui_text : @core.Color = rgb(36, 34, 31)

///|
let ui_muted : @core.Color = rgb(122, 116, 106)

///|
let ui_faint : @core.Color = rgb(158, 151, 140)

///|
let ui_accent : @core.Color = rgb(45, 106, 90)

///|
let ui_accent_soft : @core.Color = rgb(222, 237, 231)

///|
let ui_accent_soft_hover : @core.Color = rgb(210, 230, 223)

///|
let ui_hover : @core.Color = rgb(245, 242, 236)

///|
let ui_selected : @core.Color = rgb(233, 242, 238)

///|
let ui_border : @core.Color = rgb(224, 218, 208)

///|
let ui_border_soft : @core.Color = rgb(236, 231, 224)

///|
let ui_danger : @core.Color = rgb(176, 64, 55)

///|
let ui_warning : @core.Color = rgb(164, 116, 28)

///|
let ui_code_bg : @core.Color = rgb(251, 250, 246)

///|
let ui_transparent : @core.Color = @core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.0)

///|
/// Window background used by the macOS transparent-titlebar host so the native
/// titlebar and the app canvas share one color.
pub fn window_background_color() -> @core.Color {
  ui_background
}

///|
fn ui_font(size : Double) -> @core.FontSpec {
  @core.FontSpec::new(families=@core.FontFamilyStack::system_ui(), size~)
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
/// The app palette: warm paper surfaces, ink text, one teal accent. Seeding
/// MoUI's control tokens from the same colors keeps buttons, focus rings and
/// text fields in step with the hand-painted surfaces.
fn app_theme() -> @core.Theme {
  @views.theme(
    base=@views.desktop_light_theme(),
    palette=@core.ColorPalette::from_seed(
      primary=ui_accent,
      Light,
      foreground=ui_text,
      background=ui_background,
      surface=ui_surface,
      surface_variant=ui_surface_alt,
      outline=ui_border,
      muted=ui_muted,
    ),
    motion=overlay_motion(),
  )
}

///|
/// A quiet control style for icon rails, tab bars and document toolbars:
/// transparent at rest, a warm wash on hover, a teal-tinted wash while
/// pressed. The default Ghost variant would use ink foreground, which is too
/// loud for repeated chrome.
fn quiet_button_style() -> @views.ButtonStyle {
  let clear = @core.Brush::solid(@core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.0))
  let normal = @views.new_control_state_style(
    foreground=ui_muted,
    background=clear,
    radius=7.0,
  )
  let hovered = @views.new_control_state_style(
    foreground=ui_text,
    background=@core.Brush::solid(ui_hover),
    radius=7.0,
  )
  let pressed = @views.new_control_state_style(
    foreground=ui_text,
    background=@core.Brush::solid(ui_selected),
    radius=7.0,
  )
  let disabled = @views.new_control_state_style(
    foreground=ui_faint,
    background=clear,
    radius=7.0,
  )
  @views.ButtonStyle::new(normal~, hovered~, pressed~, disabled~)
}

///|
/// Selected-state rail control: tinted teal surface, accent label, slightly
/// deeper tint on hover. Reads as a current location, not a pressed button.
fn rail_active_style() -> @views.ButtonStyle {
  let normal = @views.new_control_state_style(
    foreground=ui_accent,
    background=@core.Brush::solid(ui_accent_soft),
    radius=7.0,
  )
  let hovered = @views.new_control_state_style(
    foreground=ui_accent,
    background=@core.Brush::solid(ui_accent_soft_hover),
    radius=7.0,
  )
  let pressed = @views.new_control_state_style(
    foreground=ui_accent,
    background=@core.Brush::solid(ui_accent_soft_hover),
    radius=7.0,
  )
  let disabled = @views.new_control_state_style(
    foreground=ui_accent,
    background=@core.Brush::solid(ui_accent_soft),
    radius=7.0,
  )
  @views.ButtonStyle::new(normal~, hovered~, pressed~, disabled~)
}

///|
/// Small square brand anchor used by the top bar and the welcome stage.
fn brand_mark(size : Double) -> @core.View[Msg] {
  @views.container(
    @views.text("M", role=Title, width=size, height=size, align=TextCenter)
    .font(serif_font(size * 0.62))
    .foreground(@core.Color::white()),
    width=size,
    height=size,
    background=ui_accent,
    corner_radius=size * 0.28,
    padding=0.0,
  )
}

///|
/// A keyboard keycap: white face, hairline edge, monospace legend.
fn keycap(text : String, width : Double) -> @core.View[Msg] {
  @views.container(
    @views.text(text, role=Caption, width~, height=14.0, align=TextCenter)
    .font(mono_font(9.5))
    .foreground(ui_faint),
    width~,
    height=18.0,
    background=ui_surface,
    corner_radius=4.0,
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(ui_border_soft),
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
      .foreground(ui_faint),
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
    .foreground(if active { ui_accent } else { ui_faint }),
    width=28.0,
    height=18.0,
    background=if active { ui_accent_soft } else { ui_surface_alt },
    corner_radius=9.0,
    padding=0.0,
  )
}

///|
/// Markdown links and WikiLinks carry the single teal accent instead of the
/// editor library's default blue, so reading and WYSIWYG sheets use the same
/// actionable color as tabs and selected rows.
pub fn rich_text_palette() -> @moui_richtext.MarkdownRichTextPalette {
  let base = @moui_richtext.MarkdownRichTextPalette::light()
  { ..base, link: ui_accent, }
}

///|
/// Every note session is created with the MoSpace palette so the first frame
/// already paints links in the app accent, without a re-projection pass.
pub fn note_session(source : String) -> @moui_richtext.MarkdownDocumentSession {
  @moui_richtext.MarkdownDocumentSession::new(source).with_rich_text_palette(
    Some(rich_text_palette()),
  )
}
