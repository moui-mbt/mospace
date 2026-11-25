///|
/// How many rows above and below the viewport the transcript builds. The
/// scroll view keeps the full content height via spacers, so history stays
/// scrollable without building a view for every retained line.
const TERMINAL_WINDOW_MARGIN : Int32 = 12

///|
const TERMINAL_HEADER_HEIGHT : Double = 30.0

///|
/// Inset that keeps the content inside the card's border without recreating a
/// visible gutter around the terminal. The header and grid sit on the card's
/// edge; only this hairline and their own padding separate them.
const TERMINAL_CARD_INSET : Double = 2.0

///|
const TERMINAL_HEADER_INSET : Double = 8.0

///|
const TERMINAL_BODY_PADDING : Double = 8.0

///|
const TERMINAL_COLUMN_SPACING : Double = 6.0

///|
/// Monospace advance as a fraction of the font size. The common terminal faces
/// (Menlo, SF Mono, JetBrains Mono) are 0.6em; using the same number for every
/// glyph is what keeps the colour runs on the shell's column grid.
fn terminal_cell_width(font_size : Double) -> Double {
  (font_size.max(10.0) * 0.6).max(5.0)
}

///|
fn terminal_row_height(font_size : Double) -> Double {
  (font_size.max(10.0) * 1.45).max(14.0)
}

///|
/// The pane's cell grid and the matching point geometry. The body height is
/// snapped to whole rows so the scroll container never shows a half row.
fn terminal_geometry(
  width : Double,
  height : Double,
  font_size : Double,
) -> (Double, Double, Int32, Int32, Double) {
  let cell_width = terminal_cell_width(font_size)
  let line_height = terminal_row_height(font_size)
  let available_width = (width -
  TERMINAL_CARD_INSET * 2.0 -
  TERMINAL_BODY_PADDING * 2.0).max(80.0)
  let cols = (available_width / cell_width).to_int().max(8)
  // The header sits on the card's top edge and the grid reaches its side
  // edges; only the border inset, the header and the body padding consume room.
  let available_height = (height -
  TERMINAL_CARD_INSET * 2.0 -
  TERMINAL_HEADER_HEIGHT -
  TERMINAL_COLUMN_SPACING -
  TERMINAL_BODY_PADDING * 2.0).max(line_height * 2.0)
  let rows = (available_height / line_height).to_int().max(2)
  (
    cols.to_double() * cell_width,
    rows.to_double() * line_height,
    cols,
    rows,
    line_height,
  )
}

///|
/// The last path segment of the shell, e.g. "zsh" for "/bin/zsh". The pane
/// header is narrow and the absolute path told the user nothing the icon did
/// not; VS Code shows just the shell name there too.
fn terminal_shell_name(label : String) -> String {
  if label == "" {
    return ""
  }
  let parts = label.split("/").to_array()
  if parts.length() == 0 {
    label
  } else {
    parts[parts.length() - 1].to_owned()
  }
}

///|
/// The terminal whose geometry drives the one shared PTY: the focused terminal
/// pane when there is one, otherwise the first terminal leaf in layout order.
fn terminal_primary_pane(model : AppModel) -> Int32 {
  let mut first = -1
  for id in model.layout.panes.leaf_order() {
    match model.layout.panes.node(id) {
      Some(@workbench.Leaf(leaf)) =>
        if leaf.kind is @workbench.Terminal {
          if first < 0 {
            first = id
          }
          if id == model.layout.active_pane {
            return id
          }
        }
      _ => ()
    }
  }
  first
}

///|
/// The terminal pane that currently owns the workspace's active leaf, or -1.
/// Standard Edit actions must stay inert while a document pane is active: the
/// menu belongs to whatever the user is looking at, not to a background shell.
fn terminal_focused_pane(model : AppModel) -> Int32 {
  let active = model.layout.active_pane
  match model.layout.panes.node(active) {
    Some(@workbench.Leaf(leaf)) =>
      if leaf.kind is @workbench.Terminal {
        active
      } else {
        -1
      }
    _ => -1
  }
}

///|
/// Keep the screen grid, the scrollbar maths and the PTY's winsize in step with
/// the pane. Height can change without crossing a row boundary; the exact
/// viewport height still updates so "follow output" lands on the last row.
fn sync_terminal_geometry(
  model : AppModel,
  pane_id : Int32,
  width : Double,
  height : Double,
) -> (Double, Double, Int32, Double) {
  let font_size = model.settings.terminal.font_size.max(10.0)
  let (text_width, viewport_height, cols, rows, line_height) = terminal_geometry(
    width, height, font_size,
  )
  let state = model.terminal_state(pane_id)
  state.pane_width = text_width
  state.pane_height = viewport_height
  if cols != state.cols || rows != state.rows {
    state.cols = cols
    state.rows = rows
    state.transcript.resize(cols, rows)
    if state.session != 0 {
      ignore(@terminal.resize(id=state.session, cols~, rows~))
    }
  }
  (text_width, viewport_height, cols, line_height)
}

///|
/// Resolve an ANSI/xterm colour against the app theme. The indexed cube and

///|
/// greys follow the xterm 256-colour table; truecolour values pass through
/// unchanged.
fn terminal_palette_color(value : Int32) -> @core.Color {
  let dark = palette_state.val.is_dark
  match value {
    0 => if dark { rgb(43, 47, 52) } else { rgb(36, 41, 47) }
    1 => if dark { rgb(255, 107, 107) } else { rgb(190, 48, 48) }
    2 => if dark { rgb(123, 216, 143) } else { rgb(40, 122, 72) }
    3 => if dark { rgb(255, 209, 102) } else { rgb(154, 103, 0) }
    4 => if dark { rgb(110, 168, 254) } else { rgb(47, 94, 168) }
    5 => if dark { rgb(199, 146, 234) } else { rgb(139, 74, 156) }
    6 => if dark { rgb(86, 212, 221) } else { rgb(13, 122, 134) }
    7 => if dark { rgb(215, 218, 224) } else { rgb(82, 89, 98) }
    8 => if dark { rgb(107, 112, 120) } else { rgb(132, 139, 148) }
    9 => if dark { rgb(255, 135, 135) } else { rgb(210, 66, 66) }
    10 => if dark { rgb(155, 233, 168) } else { rgb(54, 145, 86) }
    11 => if dark { rgb(255, 224, 138) } else { rgb(174, 120, 0) }
    12 => if dark { rgb(143, 184, 255) } else { rgb(63, 112, 189) }
    13 => if dark { rgb(215, 165, 255) } else { rgb(158, 90, 178) }
    14 => if dark { rgb(126, 231, 238) } else { rgb(24, 140, 152) }
    15 => if dark { rgb(255, 255, 255) } else { rgb(24, 28, 33) }
    _ => {
      let index = value.max(0).min(255)
      if index < 232 {
        let cube = index - 16
        let levels : Array[Int32] = [0, 95, 135, 175, 215, 255]
        let r = levels[cube / 36]
        let g = levels[cube / 6 % 6]
        let b = levels[cube % 6]
        rgb(r, g, b)
      } else {
        let level = 8 + (index - 232) * 10
        rgb(level, level, level)
      }
    }
  }
}

///|
/// Resolve a packed terminal colour, with an explicit default for the terminal
/// default slot. Default foreground/background are theme colours, not ANSI 7/0.
fn terminal_color_or(value : Int32, fallback : @core.Color) -> @core.Color {
  if value == @terminal.DEFAULT_TERMINAL_COLOR {
    fallback
  } else if value >= @terminal.TRUE_COLOR_BASE {
    rgb((value >> 16) & 255, (value >> 8) & 255, value & 255)
  } else {
    terminal_palette_color(value)
  }
}

///|
fn terminal_run_colors(
  style : @terminal.TerminalStyle,
) -> (@core.Color, @core.Color, Bool) {
  let mut fg_value = style.fg
  let mut bg_value = style.bg
  if style.bold && fg_value >= 0 && fg_value <= 7 {
    fg_value = fg_value + 8
  }
  if style.inverse {
    let swap = fg_value
    fg_value = bg_value
    bg_value = swap
  }
  let fg = terminal_color_or(fg_value, ui_text())
  let bg = terminal_color_or(bg_value, ui_code_bg())
  (fg, bg, bg_value != @terminal.DEFAULT_TERMINAL_COLOR || style.inverse)
}

///|
fn terminal_run_font(
  font_size : Double,
  style : @terminal.TerminalStyle,
) -> @core.FontSpec {
  @core.FontSpec::new(
    families=@core.FontFamilyStack::monospace(),
    size=font_size.max(10.0),
    weight=if style.bold { 600 } else { 400 },
    style=if style.italic {
      @core.FontStyle::Italic
    } else {
      @core.FontStyle::Normal
    },
  )
}

///|
/// One terminal row painted as a run of glyphs on the shell's cell grid. A
/// custom paint node keeps colour spans, background blocks, underline and the
/// caret aligned to columns instead of letting text views re-measure and drift.
fn terminal_line_view(
  model : AppModel,
  line : @terminal.TerminalLine,
  text_width : Double,
  cell_width : Double,
  line_height : Double,
  font_size : Double,
  cursor_col : Int32?,
  active : Bool,
  selection : (Int32, Int32)?,
) -> @core.View[Msg] {
  ignore(model)
  let runs = line.runs
  @views.custom_layout(
    measure=fn(_constraints) {
      @core.Size::new(width=text_width, height=line_height)
    },
    paint=fn(context, frame) {
      @views.push_clip(context, frame)
      // Background blocks first: a selection wash has to sit above an ANSI
      // background but below the glyphs. Painting it per run also left blank
      // cells inside the selection unhighlighted, which reads as a broken
      // drag when the user selects past the end of a short output line.
      let mut column = 0
      for run in runs {
        let cells = @terminal.terminal_text_cells(run.text)
        if cells > 0 {
          let (_, bg, fill_bg) = terminal_run_colors(run.style)
          if fill_bg {
            @views.fill_rect(
              context,
              @core.Rect::new(
                x=frame.origin.x + column.to_double() * cell_width,
                y=frame.origin.y,
                width=cells.to_double() * cell_width,
                height=line_height,
              ),
              bg,
            )
          }
          column = column + cells
        }
      }
      match selection {
        Some((sel_start, sel_end)) => {
          let columns = (text_width / cell_width).to_int().max(0)
          let from = sel_start.max(0).min(columns)
          let to = sel_end.max(0).min(columns)
          if from < to {
            @views.fill_rect(
              context,
              @core.Rect::new(
                x=frame.origin.x + from.to_double() * cell_width,
                y=frame.origin.y,
                width=(to - from).to_double() * cell_width,
                height=line_height,
              ),
              ui_terminal_selection(),
            )
          }
        }
        None => ()
      }
      column = 0
      for run in runs {
        let cells = @terminal.terminal_text_cells(run.text)
        if cells > 0 {
          let x = frame.origin.x + column.to_double() * cell_width
          let width = cells.to_double() * cell_width
          let (fg, _, _) = terminal_run_colors(run.style)
          @views.draw_text(
            context,
            @core.TextRun::new(
              text=run.text,
              frame=@core.Rect::new(
                x~,
                y=frame.origin.y,
                width~,
                height=line_height,
              ),
              font=terminal_run_font(font_size, run.style),
              color=fg,
              align=@core.TextAlign::TextStart,
            ),
          )
          if run.style.underline {
            @views.fill_rect(
              context,
              @core.Rect::new(
                x~,
                y=frame.origin.y + line_height - 1.5,
                width~,
                height=1.0,
              ),
              fg,
            )
          }
          column = column + cells
        }
      }
      match cursor_col {
        Some(col) => {
          // A cursor parked just past the last column (wrap pending) belongs
          // on the final cell, not outside the clipped row where it vanishes.
          let last_col = (text_width / cell_width).to_int() - 1
          let visible_col = col.max(0).min(last_col.max(0))
          let x = frame.origin.x + visible_col.to_double() * cell_width + 1.0
          @views.fill_rect(
            context,
            @core.Rect::new(
              x~,
              y=frame.origin.y + 2.0,
              width=2.0,
              height=(line_height - 4.0).max(6.0),
            ),
            if active {
              ui_accent()
            } else {
              ui_faint()
            },
          )
        }
        None => ()
      }
      @views.pop_clip(context)
    },
  )
}

///|
/// The selection as an ordered (start_row, start_col, end_row, end_col) box.
/// Dragging upward or leftward flips the anchor, and a box is always expressed
/// with the start before the end so painting and copying share one rule.
fn terminal_selection_box(
  state : TerminalPaneState,
) -> (Int32, Int32, Int32, Int32)? {
  if !state.sel_active {
    return None
  }
  let (ar, ac, fr, fc) = (
    state.sel_anchor_row,
    state.sel_anchor_col,
    state.sel_focus_row,
    state.sel_focus_col,
  )
  let before = ar < fr || (ar == fr && ac <= fc)
  if before {
    Some((ar, ac, fr, fc + 1))
  } else {
    Some((fr, fc, ar, ac + 1))
  }
}

///|
/// The selected column span of one transcript row, or `None` when the row is
/// outside the selection. `end` is exclusive.
fn terminal_selection_for_row(
  state : TerminalPaneState,
  row : Int32,
) -> (Int32, Int32)? {
  match terminal_selection_box(state) {
    Some((start_row, start_col, end_row, end_col)) =>
      if row < start_row || row > end_row {
        None
      } else if start_row == end_row {
        Some((start_col, end_col))
      } else if row == start_row {
        Some((start_col, state.cols))
      } else if row == end_row {
        Some((0, end_col))
      } else {
        Some((0, state.cols))
      }
    None => None
  }
}

///|
/// One row's characters inside a column span. Wide glyphs count two cells, so
/// the slice follows the shell's grid instead of UTF-8 character offsets.
fn terminal_line_cells_text(
  line : @terminal.TerminalLine,
  from : Int32,
  to : Int32,
) -> String {
  let out = StringBuilder::StringBuilder(capacity=32)
  let mut cell = 0
  for run in line.runs {
    for character in run.text {
      let char_text = character.to_string()
      let cells = @terminal.terminal_text_cells(char_text).max(1)
      if cell >= from && cell < to {
        out.write_string(char_text)
      }
      cell = cell + cells
    }
  }
  out.to_string().trim_end(chars=" ").to_owned()
}

///|
/// Copy text for the pane's current selection. Rows keep their line breaks and
/// trailing blanks are trimmed, which is what a terminal copy is expected to
/// put on the clipboard.
fn terminal_selection_text(state : TerminalPaneState) -> String {
  match terminal_selection_box(state) {
    None => ""
    Some((start_row, start_col, end_row, end_col)) => {
      let out = StringBuilder::StringBuilder(capacity=256)
      let total = state.transcript.line_count()
      let mut row = start_row
      while row <= end_row && row < total {
        let line = state.transcript.line_at(row)
        let from = if row == start_row { start_col } else { 0 }
        let to = if row == end_row { end_col } else { state.cols }
        if row > start_row {
          out.write_string("\n")
        }
        out.write_string(terminal_line_cells_text(line, from, to))
        row = row + 1
      }
      out.to_string()
    }
  }
}

///|
/// The focusable keyboard surface around the terminal grid. It deliberately
/// does not advertise a text-input/IME session: with one, macOS turns plain
/// letters into composition updates that the fake terminal buffer never
/// commits, so the shell only received Enter and navigation keys. Without it
/// the host delivers each printable key as a key event, and `terminal_key_bytes`
/// writes the character straight to the PTY. The panel paints its own cursor.
priv struct TerminalKeyboardSurface {
  child : @core.View[Msg]
  pane_id : Int32
}

///|
impl @core.ViewNode for TerminalKeyboardSurface with fn identity(self) {
  @core.ViewIdentity::new(
    kind="TerminalKeyboardSurface",
    key=Some("terminal-input-\{self.pane_id}"),
  )
}

///|
impl @core.ViewNode for TerminalKeyboardSurface with fn declaration(_self) {
  @core.ViewDeclaration::uncacheable()
}

///|
impl @core.ViewNode for TerminalKeyboardSurface with fn layout(_self, ctx) {
  let child_size = match ctx.child_sizes {
    [size, ..] => size
    [] => @core.Size::new(width=0.0, height=0.0)
  }
  let size = ctx.constraints.constrain(child_size)
  @core.ViewLayoutResult::new(size~, child_frames=[
    @core.Rect::new(x=0.0, y=0.0, width=size.width, height=size.height),
  ])
}

///|
impl @core.ViewNode for TerminalKeyboardSurface with fn focusable(_self) {
  true
}

///|
fn terminal_keyboard_surface(
  child : @core.View[Msg],
  pane_id : Int32,
) -> @core.View[Msg] {
  @core.View::from_node(
    TerminalKeyboardSurface::{ child, pane_id, },
    children=node => [node.child],
    event=(_node, ctx) => {
      match ctx.event {
        // Claim focus from the press itself instead of trusting the focus
        // hit-test. The terminal card contains a scroll view and several
        // pointer controls, and any of them can become the hit target; the
        // surface must still own the keyboard afterwards or the next typed
        // character goes nowhere. Returning `focused: true` makes the runtime
        // commit this element, while leaving capture off keeps the play/stop
        // and hide buttons' own taps working.
        @core.Pointer(event) if event.button == 0 && event.phase is @core.Down =>
          @core.ViewEventResult::{
            changed: true,
            activated: false,
            focused: true,
            captured: false,
            state: None,
            text_control: None,
            dirty: @core.ViewPaintDirty,
            messages: [FocusPane(pane_id)],
          }
        _ => {
          if !ctx.focused {
            return @core.ViewEventResult::ignored()
          }
          match ctx.event {
            @core.Keyboard(event) =>
              @core.ViewEventResult::{
                changed: true,
                activated: false,
                focused: false,
                captured: true,
                state: None,
                text_control: None,
                dirty: @core.ViewPaintDirty,
                messages: [TerminalKey(pane_id, event)],
              }
            @core.TextInput(event) =>
              @core.ViewEventResult::{
                changed: true,
                activated: false,
                focused: false,
                captured: true,
                state: None,
                text_control: None,
                dirty: @core.ViewPaintDirty,
                messages: [
                  TerminalTextInput(pane_id, terminal_text_input(event)),
                ],
              }
            _ => @core.ViewEventResult::ignored()
          }
        }
      }
    },
  )
}

///|
/// Terminal header controls are pointer-first: clicking play/stop/clear must
/// act, but the terminal grid keeps keyboard focus so the next typed character
/// reaches the shell. `focusable=false` gives the tap without becoming the key
/// target.
fn terminal_header_icon(
  model : AppModel,
  pane_id : Int32,
  icon : String,
  message : Msg,
  label : String,
) -> @core.View[Msg] {
  // Two terminal panes on screen carry the same verbs ("Hide terminal"), so
  // the pane id scopes their hover state and tooltip.
  icon_button(
    model,
    icon,
    message,
    label,
    26.0,
    24.0,
    focusable=false,
    scope="terminal:" + pane_id.to_string(),
  )
}

///|
/// The terminal as a pane: a status header and a scrolling screen grid. It can
/// sit in any split, be maximized to the editor area, and owns its own shell —
/// two terminal panes never share a PTY or a transcript.
///
/// There is no command input row: the grid is the keyboard surface. Click the
/// panel to focus it, then every key press is encoded to the bytes a real
/// terminal would send (`\r` for Enter, `\u{7F}` for Backspace, `\u{1B}[A` for
/// arrows, SOH..SUB for Ctrl+letter) and written to this pane's PTY. Shell
/// colour, cursor placement, erase and full-screen redraws are interpreted by
/// `TerminalScreen`. Dragging over the grid selects cells, and ⌘C copies the
/// selection.
fn terminal_pane(
  model : AppModel,
  pane_id : Int32,
  width : Double,
  height : Double,
) -> @core.View[Msg] {
  let font_size = model.settings.terminal.font_size.max(10.0)
  let (text_width, viewport_height, _cols, line_height) = sync_terminal_geometry(
    model, pane_id, width, height,
  )
  let state = model.terminal_state(pane_id)
  let cell_width = terminal_cell_width(font_size)
  let card_width = (width - TERMINAL_CARD_INSET * 2.0).max(120.0)
  let header_width = (card_width - TERMINAL_HEADER_INSET * 2.0).max(120.0)
  let running = state.session != 0 && state.running
  let active = model.layout.active_pane == pane_id
  let maximized = model.maximized_pane == pane_id
  let shell_name = terminal_shell_name(state.shell_label)
  let status = if state.start_pending {
    trm(model, "启动中… · ", "Starting… · ") + shell_name
  } else if state.session == 0 {
    trm(model, "未运行", "Not running")
  } else if state.running {
    trm(model, "运行中 · ", "Running · ") + shell_name
  } else {
    trm(model, "连接中… · ", "Connecting… · ") + shell_name
  }
  // A docked terminal can be 300pt wide; text buttons wrapped or clipped the
  // header there. Icon slots keep the same verbs in a fraction of the width.
  let compact = header_width < 460.0
  let trailing : Array[@core.View[Msg]] = []
  if !state.stick && state.session != 0 {
    trailing.push(
      terminal_header_icon(
        model,
        pane_id,
        "download",
        TerminalFollow(pane_id),
        trm(model, "回到底部", "Scroll to bottom"),
      ),
    )
  }
  if running && !compact {
    trailing.push(
      terminal_header_icon(
        model,
        pane_id,
        "square",
        TerminalInterrupt(pane_id),
        trm(model, "中断当前进程", "Interrupt current process"),
      ),
    )
  }
  if !compact {
    trailing.push(
      terminal_header_icon(
        model,
        pane_id,
        "trash-2",
        TerminalClear(pane_id),
        trm(model, "清空终端", "Clear terminal"),
      ),
    )
  }
  trailing.push(
    if state.session == 0 {
      terminal_header_icon(
        model,
        pane_id,
        "play",
        TerminalStartRequested(pane_id),
        trm(model, "启动终端会话", "Start terminal session"),
      )
    } else {
      terminal_header_icon(
        model,
        pane_id,
        "log-out",
        TerminalStopRequested(pane_id),
        trm(model, "结束终端会话", "Stop terminal session"),
      )
    },
  )
  // A fresh terminal is a fresh pane: the button splits right and starts its
  // own shell instead of replacing this one.
  trailing.push(
    terminal_header_icon(
      model,
      pane_id,
      "plus",
      NewTerminalRequested,
      trm(model, "新建终端分区", "New terminal pane"),
    ),
  )
  trailing.push(
    terminal_header_icon(
      model,
      pane_id,
      if maximized {
        "minimize"
      } else {
        "maximize"
      },
      MaximizePane(pane_id),
      if maximized {
        trm(model, "还原分区", "Restore pane")
      } else {
        trm(model, "最大化终端分区", "Maximize terminal pane")
      },
    ),
  )
  trailing.push(
    terminal_header_icon(
      model,
      pane_id,
      "x",
      TerminalToggle,
      trm(model, "隐藏终端", "Hide terminal"),
    ),
  )
  let trailing_width = trailing.length().to_double() * 26.0 +
    (trailing.length() - 1).to_double() * 4.0
  let show_grip = model.layout.panes.leaf_count() > 1
  // The shell name already identifies the pane; a second "终端" label crowded
  // the status out of docked panes. The icon carries the identity, the status
  // line carries the live session state.
  let grip_width = if show_grip { 20.0 } else { 0.0 }
  let leading_width = grip_width + 18.0
  let base_items = (if show_grip { 1 } else { 0 }) + 1 + 1 + trailing.length()
  let base_gaps = (base_items - 1).to_double()
  let base_fixed = leading_width + trailing_width + 4.0 + base_gaps * 4.0
  let status_available = (header_width - base_fixed - 4.0).max(0.0)
  let status_width = if status_available >= 56.0 {
    status_available
  } else {
    0.0
  }
  let header_items : Array[@core.View[Msg]] = []
  if show_grip {
    header_items.push(pane_grip(model, pane_id))
  }
  header_items.push(
    app_icon(
      "terminal",
      18.0,
      if active {
        ui_accent()
      } else {
        ui_muted()
      },
      trm(model, "终端", "Terminal"),
    ),
  )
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
      .foreground(ui_faint()),
    )
  }
  header_items.push(@views.spacer(min_length=4.0, weight=1.0))
  for item in trailing {
    header_items.push(item)
  }
  let header = @views.row(header_items, spacing=4.0, align=Center)
    .frame(width=header_width, height=TERMINAL_HEADER_HEIGHT)
    .on_drag(event => PaneDrag(pane_id, event.phase, event.position))
    .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorGrab))
  let total = state.transcript.line_count()
  let viewport_rows = (viewport_height / line_height).to_int().max(1)
  let max_first = (total - viewport_rows).max(0)
  let first_visible = if state.stick {
    max_first
  } else {
    (state.scroll / line_height).to_int().max(0).min(max_first)
  }
  let first = (first_visible - TERMINAL_WINDOW_MARGIN).max(0)
  let last = (first_visible + viewport_rows + TERMINAL_WINDOW_MARGIN).min(total)
  let empty = state.transcript.is_empty()
  let body = if empty {
    let hint = if state.session == 0 {
      trm(
        model, "终端尚未启动。点播放按钮会在当前工作空间目录打开一个 shell；启动后点击此区域即可直接用键盘输入。",
        "Terminal not started. Press play to open a shell in the workspace folder; click the grid to type once it starts.",
      )
    } else {
      trm(
        model, "等待 shell 输出…点击此区域即可输入命令。", "Waiting for shell output… click the grid to type a command.",
      )
    }
    @views.container(
      @views.text(
        hint,
        role=Caption,
        width=text_width,
        height=line_height * 3.0,
        align=TextStart,
        wrap=true,
      )
      .font(ui_font(11.0))
      .foreground(ui_muted()),
      width=text_width,
      height=viewport_height,
      padding=TERMINAL_BODY_PADDING,
    )
  } else {
    let lines : Array[@core.View[Msg]] = []
    if first > 0 {
      lines.push(
        @views.spacer(min_length=first.to_double() * line_height, weight=0.0),
      )
    }
    let cursor_line = state.transcript.cursor_line()
    let cursor_col = state.transcript.cursor_col()
    let cursor_visible = state.transcript.cursor_visible()
    for index in first..<last {
      let line = state.transcript.line_at(index)
      let show_cursor : Int32? = if cursor_visible && index == cursor_line {
        Some(cursor_col)
      } else {
        None
      }
      lines.push(
        terminal_line_view(
          model,
          line,
          text_width,
          cell_width,
          line_height,
          font_size,
          show_cursor,
          active,
          terminal_selection_for_row(state, index),
        ),
      )
    }
    if last < total {
      lines.push(
        @views.spacer(
          min_length=(total - last).to_double() * line_height,
          weight=0.0,
        ),
      )
    }
    // A terminal selection must own vertical drags. The scroll container is
    // therefore driven by this pane's offset instead of drag scrolling: a
    // down-and-across drag would otherwise be recognized as a pan and cancel
    // the selection after its first move. Wheel scrolling stays available and
    // is applied through `TerminalWheel`.
    let grid = @views.column(lines, spacing=0.0, justify=@style.Start)
    @views.scroll_view(
      grid,
      offset=@core.Point::new(x=0.0, y=state.scroll),
      width=text_width,
      height=viewport_height,
      request=state.scroll_request,
      shows_indicator=!model.settings_open,
    )
  }
  // The grid surface reaches the card's side edges; the 8pt body padding is
  // all the gutter a terminal needs. `.expanded()` lets the dark sheet fill
  // the few points row rounding leaves at the bottom instead of exposing a
  // card-coloured strip below the last row.
  let body_panel = @views.container(
      body,
      width=card_width,
      height=viewport_height + TERMINAL_BODY_PADDING * 2.0,
      background=ui_code_bg(),
      corner_radius=0.0,
      padding=TERMINAL_BODY_PADDING,
    )
    .expanded()
    .cursor(@core.CursorStyle::Icon(@core.CursorIcon::CursorText))
    // The observer sits on the body panel instead of a grid row: the panel is
    // the stable viewport frame, while a row's frame moves with the transcript
    // offset. Captured moves bubble back here even while the content is
    // scrolled, so selection coordinates stay in one space.
    .on_pointer((event, frame) => {
      if event.wheel_delta.x != 0.0 || event.wheel_delta.y != 0.0 {
        TerminalWheel(pane_id, event.wheel_delta.y)
      } else {
        let local_y = event.position.y - frame.origin.y + state.scroll
        let row = (local_y / line_height).to_int()
        let col = ((event.position.x - frame.origin.x) / cell_width).to_int()
        TerminalSelected(pane_id, event.phase, row, col)
      }
    })
  // The whole card is the keyboard surface, not just the grid. A click on the
  // header, the status line or the empty margin around the text must focus the
  // PTY; header controls use non-focusable taps, so clicking play keeps focus
  // on this surface and the next typed character goes straight to the shell.
  // Header and grid sit on the card's top and side edges: a 12pt outer inset
  // read as a dead band above and left of the terminal, unlike an editor's tab
  // strip. The header keeps a small inset of its own for the grip and icons.
  let header_row = @views.padding_edges(
    header,
    top=0.0,
    right=TERMINAL_HEADER_INSET,
    bottom=0.0,
    left=TERMINAL_HEADER_INSET,
  )
  let card_body = @views.column(
    [header_row, body_panel],
    spacing=TERMINAL_COLUMN_SPACING,
    justify=@style.Start,
  ).frame(
    width=card_width,
    height=(height - TERMINAL_CARD_INSET * 2.0).max(120.0),
  )
  let keyboard_surface = terminal_keyboard_surface(
      @views.rounded_clip(card_body, radius=9.0),
      pane_id,
    )
    .semantics_role(@core.SemanticsRole::Group)
    .accessibility_label(
      trm(model, "终端输入区，", "Terminal input, ") +
      status +
      trm(
        model, "。点按后可直接输入命令。", ". Click to type commands directly.",
      ),
    )
  let card = @views.container(
    keyboard_surface,
    width~,
    height~,
    background=ui_surface(),
    corner_radius=10.0,
    border=Some(
      @core.BorderStyle::new(
        brush=@core.Brush::solid(if active { ui_accent() } else { ui_border() }),
        width=if active && model.layout.panes.leaf_count() > 1 {
          1.5
        } else {
          1.0
        },
      ),
    ),
    padding=TERMINAL_CARD_INSET,
  )
  // An observer-style tap focuses the pane without turning the card into a
  // second focus target that would shadow the keyboard surface.
  card.on_tap_with_frame((_, _) => FocusPane(pane_id))
}
