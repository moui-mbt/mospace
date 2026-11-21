///|
/// How many transcript rows the panel builds per frame. The transcript keeps
/// thousands of lines for history, but a view tree of thousands of text runs
/// costs more than a terminal panel is worth; the newest window is what a
/// reader is looking at.
const TERMINAL_RENDERED_ROWS : Int32 = 320

///|
/// The terminal as a pane: a status header and the scrolling transcript. It can
/// sit in any split, be maximized to the editor area, or share a PTY with a
/// second terminal leaf.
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
fn terminal_pane(
  model : AppModel,
  pane_id : Int32,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let font_size = model.settings.terminal.font_size.max(10.0)
  let line_height = (font_size * 1.45).max(14.0)
  let inner_width = (width - 28.0).max(120.0)
  let header_height = 30.0
  // Header 30 + spacing 6 + outer padding 24 = 60; the transcript gets the rest.
  let transcript_height = (height - 60.0).max(40.0)
  let running = model.terminal_session != 0 && model.terminal_running
  let active = model.layout.active_pane == pane_id
  let maximized = model.maximized_pane == pane_id
  let status = if model.terminal_session == 0 {
    "未运行"
  } else if model.terminal_running {
    "运行中 · " + model.terminal_shell_label
  } else {
    "启动中… · " + model.terminal_shell_label
  }
  // A docked terminal can be 300pt wide; text buttons wrapped or clipped the
  // header there. Icon slots keep the same verbs in a fraction of the width.
  let compact = inner_width < 420.0
  let trailing : Array[@core.View[Msg]] = []
  if !model.terminal_stick && model.terminal_session != 0 {
    trailing.push(
      icon_button(model, "download", TerminalFollow, "回到底部", 26.0, 24.0),
    )
  }
  if running && !compact {
    trailing.push(
      icon_button(
        model,
        "square",
        TerminalInterrupt,
        "中断当前进程",
        26.0,
        24.0,
      ),
    )
  }
  if !compact {
    trailing.push(
      icon_button(model, "trash-2", TerminalClear, "清空终端", 26.0, 24.0),
    )
  }
  trailing.push(
    if model.terminal_session == 0 {
      icon_button(
        model,
        "play",
        TerminalStartRequested,
        "启动终端会话",
        26.0,
        24.0,
      )
    } else {
      icon_button(
        model,
        "square",
        TerminalStopRequested,
        "结束终端会话",
        26.0,
        24.0,
      )
    },
  )
  trailing.push(
    icon_button(
      model,
      if maximized {
        "minimize"
      } else {
        "maximize"
      },
      MaximizePane(pane_id),
      if maximized {
        "还原分区"
      } else {
        "最大化终端分区"
      },
      26.0,
      24.0,
    ),
  )
  trailing.push(
    icon_button(model, "x", TerminalToggle, "隐藏终端", 26.0, 24.0),
  )
  let mut trailing_width = 0.0
  for item in trailing {
    ignore(item)
    trailing_width = trailing_width + 26.0
  }
  trailing_width = trailing_width + (trailing.length() - 1).to_double() * 4.0
  let title_width = if inner_width >= 300.0 { 30.0 } else { 22.0 }
  let status_width = (inner_width - title_width - trailing_width - 18.0).max(
    0.0,
  )
  let header_items : Array[@core.View[Msg]] = [
    @views.lucide_icon(
      "terminal",
      size=15.0,
      color=if active { ui_accent() } else { ui_muted() },
      label="终端",
    ),
  ]
  if inner_width >= 300.0 {
    header_items.push(
      @views.text("终端", role=Body, width=30.0, height=20.0, align=TextStart)
      .font(ui_font(12.0))
      .foreground(if active { ui_text() } else { ui_muted() }),
    )
  }
  if status_width >= 56.0 {
    header_items.push(
      @views.text(
        status,
        role=Caption,
        width=status_width,
        height=18.0,
        align=TextStart,
      )
      .font(mono_font(10.0))
      .foreground(if running { ui_faint() } else { ui_faint() }),
    )
  }
  header_items.push(@views.spacer(min_length=4.0, weight=1.0))
  for item in trailing {
    header_items.push(item)
  }
  let header = @views.row(header_items, spacing=4.0, align=Center).frame(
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
      "终端尚未启动。点播放按钮会在当前工作空间目录打开一个 shell；启动后点击此区域即可直接用键盘输入。"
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
      @core.BorderStyle::new(
        brush=@core.Brush::solid(if active { ui_accent() } else { ui_border() }),
        width=1.0,
      ),
    ),
  ).on_tap(FocusPane(pane_id))
}
