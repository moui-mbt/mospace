///|
/// How many transcript rows the panel builds per frame. The transcript keeps
/// thousands of lines for history, but a view tree of thousands of text runs
/// costs more than a terminal panel is worth; the newest window is what a
/// reader is looking at.
const TERMINAL_RENDERED_ROWS : Int32 = 320

///|
/// The bottom terminal panel: a status header and the scrolling transcript.
///
/// There is no command input row: the transcript is the keyboard surface. Click
/// the panel to focus it, then every key press is encoded to the bytes a real
/// terminal would send (`\r` for Enter, `\u{7F}` for Backspace, `\u{1B}[A` for
/// arrows, SOH..SUB for Ctrl+letter) and written to the PTY. The shell echoes
/// what it receives, so the transcript shows the typing exactly like a terminal
/// emulator does.
///
/// The panel is a transcript, not a character grid. Output keeps the shell's
/// own layout but colour, cursor moves and full-screen redraws are stripped by
/// `Transcript`. Every row keeps exactly one line's height and clips at the
/// panel edge instead of reflowing: a uniform row height is what lets the
/// update side compute the content height, and therefore a real "scroll to the
/// bottom" offset for a scroll container that applies offsets verbatim. That is
/// the honest shape for a GUI without per-character terminal emulation, and it
/// keeps the PTY bridge and the view independent: raw bytes in, readable lines
/// out.
fn terminal_panel(
  model : AppModel,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let font_size = model.settings.terminal.font_size.max(10.0)
  let line_height = (font_size * 1.45).max(14.0)
  let inner_width = (width - 28.0).max(160.0)
  let header_height = 30.0
  // Header 30 + spacing 6 + outer padding 24 = 60; the transcript gets the rest.
  let transcript_height = (height - 60.0).max(56.0)
  let running = model.terminal_session != 0 && model.terminal_running
  let status = if model.terminal_session == 0 {
    "未运行"
  } else if model.terminal_running {
    "运行中 · " + model.terminal_shell_label
  } else {
    "启动中… · " + model.terminal_shell_label
  }
  let header_items : Array[@core.View[Msg]] = [
    @views.text("终端", role=Body, width=40.0, height=20.0, align=TextStart)
    .font(ui_font(12.0))
    .foreground(ui_text()),
    @views.text(status, role=Caption, width=220.0, height=18.0, align=TextStart)
    .font(mono_font(10.5))
    .foreground(if running { ui_muted() } else { ui_faint() }),
    @views.spacer(min_length=8.0, weight=1.0),
  ]
  // Like a terminal's "scroll to bottom" affordance: only offered once the
  // reader has scrolled away from the newest output.
  if !model.terminal_stick && model.terminal_session != 0 {
    header_items.push(
      @views.button(
        "回到底部",
        on_click=TerminalFollow,
        variant=Outline,
        width=82.0,
        height=24.0,
      ),
    )
  }
  header_items.push(
    @views.button(
      "中断",
      on_click=TerminalInterrupt,
      variant=Outline,
      width=54.0,
      height=24.0,
    ),
  )
  header_items.push(
    @views.button(
      "清空",
      on_click=TerminalClear,
      variant=Outline,
      width=54.0,
      height=24.0,
    ),
  )
  if model.terminal_session == 0 {
    header_items.push(
      @views.button(
        "启动",
        on_click=TerminalStartRequested,
        variant=Primary,
        width=64.0,
        height=24.0,
      ),
    )
  } else {
    header_items.push(
      @views.button(
        "结束",
        on_click=TerminalStopRequested,
        variant=Outline,
        width=64.0,
        height=24.0,
      ),
    )
  }
  header_items.push(
    @views.button(
      "✕",
      on_click=TerminalToggle,
      variant=Outline,
      width=30.0,
      height=24.0,
    ),
  )
  let header = @views.row(header_items, spacing=6.0, align=Center).frame(
    width=inner_width,
    height=header_height,
  )
  let all_rows = model.terminal_transcript.rows()
  let total = all_rows.length()
  let first = (total - TERMINAL_RENDERED_ROWS).max(0)
  let rows : Array[@core.View[Msg]] = []
  for index in first..<total {
    let line = all_rows[index]
    rows.push(
      @views.text(
        if line == "" {
          " "
        } else {
          line
        },
        role=Body,
        width=inner_width,
        height=line_height,
        align=TextStart,
      )
      .font(mono_font(font_size))
      .foreground(ui_text()),
    )
  }
  let body = if rows.length() == 0 {
    let hint = if model.terminal_session == 0 {
      "终端尚未启动。点「启动」会在当前工作空间目录打开一个 shell；启动后点击此区域即可直接用键盘输入。"
    } else {
      "等待 shell 输出…点击此区域即可输入命令。"
    }
    @views.text(
      hint,
      role=Caption,
      width=inner_width,
      height=line_height * 2.0,
      align=TextStart,
      wrap=true,
    )
    .font(ui_font(11.0))
    .foreground(ui_muted())
  } else {
    @views.scroll_view(
      @views.column(rows, spacing=0.0, justify=@style.Start),
      width=inner_width,
      height=transcript_height,
      on_scroll=Some(offset => TerminalScrolled(offset.y)),
      request=model.terminal_scroll_request,
      shows_indicator=!model.settings_open,
    )
  }
  // The transcript itself is the keyboard surface: focusable, with key and IME
  // events forwarded to the PTY. While focused it captures key events, so
  // terminal keys win over app shortcuts that also register a bare Control
  // modifier on this platform.
  let surface = @views.container(
      body,
      width=inner_width,
      height=transcript_height,
      background=ui_code_bg(),
      corner_radius=6.0,
      padding=0.0,
    )
    .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorText))
    .on_keyboard_input(key_handler=event => TerminalKey(event), text_input_handler=event => {
      TerminalTextInput(terminal_text_input(event))
    })
  @views.container(
    @views.padding(
      @views.column([header, surface], spacing=6.0, justify=@style.Start),
      12.0,
    ),
    width~,
    height~,
    background=ui_surface(),
    corner_radius=10.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
  )
}

///|
/// The drag seam between the workspace and the terminal panel. It mirrors the
/// vertical pane handles: a hover highlight, and a drag translation that
/// `PaneResize` turns into a panel height.
fn terminal_resize_handle(model : AppModel, width : Double) -> @core.View[Msg] {
  let active = model.hovered_resize == ResizeTarget::ResizeTerminal ||
    model.resize_target == ResizeTarget::ResizeTerminal
  @views.container(
    @views.container(
      @views.empty(),
      width~,
      height=1.0,
      background=if active { ui_accent() } else { ui_border() },
      padding=0.0,
    ),
    width~,
    height=8.0,
    background=if active { ui_accent_soft() } else { ui_background() },
    padding=0.0,
  )
  .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorRowResize))
  .on_hover(inside => PaneHover(ResizeTarget::ResizeTerminal, inside))
  .on_drag(event => {
    PaneResize(
      ResizeTarget::ResizeTerminal,
      event.phase,
      event.translation.y,
      1.0,
    )
  })
}
