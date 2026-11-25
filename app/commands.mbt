///|
/// A platform-neutral shortcut declaration. `primary` binds the host's primary
/// accelerator: Meta on macOS, Control on Windows/Linux.
pub(all) struct ShortcutSpec {
  key : String
  shift : Bool
  alt : Bool
  primary : Bool
  control_only : Bool
}

///|
/// Which modifier the host treats as its primary accelerator. Registering a
/// primary shortcut under both Meta and Control would make Control
/// combinations (Ctrl+R, Ctrl+W, Ctrl+P, Ctrl+I, …) unreachable by the focused
/// terminal and the editor, so each entry point picks exactly one.
pub(all) enum PrimaryModifier {
  Meta
  Control
}

///|
fn primary_shortcut(key : String, shift~ : Bool = false) -> ShortcutSpec {
  { key, shift, alt: false, primary: true, control_only: false, }
}

///|
fn control_shortcut(key : String, shift~ : Bool = false) -> ShortcutSpec {
  { key, shift, alt: false, primary: false, control_only: true, }
}

///|
fn primary_alt_shortcut(key : String) -> ShortcutSpec {
  { key, shift: false, alt: true, primary: true, control_only: false, }
}

///|
fn alt_shortcut(key : String) -> ShortcutSpec {
  { key, shift: false, alt: true, primary: false, control_only: false, }
}

///|
fn key_display(key : String) -> String {
  match key {
    "ArrowLeft" => "←"
    "ArrowRight" => "→"
    "ArrowUp" => "↑"
    "ArrowDown" => "↓"
    "\\" => "\\"
    _ => key
  }
}

///|
pub fn ShortcutSpec::display(self : ShortcutSpec) -> String {
  let key = key_display(self.key)
  if self.primary {
    "⌘" +
    (if self.shift { "⇧" } else { "" }) +
    (if self.alt { "⌥" } else { "" }) +
    key.to_upper()
  } else if self.control_only {
    "Ctrl+" + (if self.shift { "Shift+" } else { "" }) + key
  } else if self.alt {
    "Alt+" + key
  } else {
    key
  }
}

///|
/// One discoverable action. The catalog feeds both the command palette and the
/// global shortcut table, so labels, keys and behavior cannot drift apart.
pub(all) struct AppCommand {
  /// Stable identity. Internal keys and tests use the canonical Chinese
  /// `label`, which never changes with the interface language.
  id : String
  /// Canonical label shared by the runtime shortcut table and the installed
  /// native menu. Changing it at runtime would break menu dispatch, which
  /// compares the whole ActionCommand, so localized text is a separate view.
  label : String
  group : String
  shortcut : ShortcutSpec?
  message : Msg
}

///|
fn command_english_label(command : AppCommand) -> String {
  match command.id {
    "quick-open" => "Quick Open"
    "command-palette" => "Command Palette"
    "search-workspace" => "Search Workspace"
    "back" => "Back"
    "forward" => "Forward"
    "next-tab" => "Next Tab"
    "previous-tab" => "Previous Tab"
    "toggle-terminal" => "Terminal Panel"
    "new-terminal" => "New Terminal Pane"
    "copy-terminal-selection" => "Copy Terminal Selection"
    "toggle-remote" => "Remote Folder"
    "open-settings" => "Settings"
    "save" => "Save Current File"
    "new-note" => "New Note"
    "new-file" => "New File"
    "new-folder" => "New Folder"
    "rename-file" => "Rename Current File"
    "move-file" => "Move to Folder"
    "reveal-folder" => "Reveal Folder"
    "new-window" => "New Window"
    "close-window" => "Close Window"
    "import-file" => "Import Files…"
    "open-folder" => "Open Workspace Folder"
    "close-tab" => "Close Current Tab"
    "reopen-tab" => "Reopen Closed Tab"
    "refresh" => "Refresh Workspace"
    "toggle-sidebar" => "Show / Hide File Sidebar"
    "toggle-inspector" => "Show / Hide Inspector"
    "toggle-source" => "Toggle Source / Preview"
    "reading-mode" => "Toggle Reading Mode"
    "code-edit" => "Toggle Code Edit / Preview"
    "focus-mode" => "Focus Mode"
    "split" => "Split Current Pane Right"
    "split-left" => "Split Current Pane Left"
    "split-down" => "Split Current Pane Down"
    "split-up" => "Split Current Pane Up"
    "layout-presets" => "Layout Presets…"
    "pane-focus-next" => "Focus Next Pane"
    "pane-focus-prev" => "Focus Previous Pane"
    "maximize-pane" => "Maximize Pane"
    "pane-close" => "Close Current Pane"
    "split-close" => "Close Current Split (Merge Tabs)"
    "inspector-outline" => "Show Outline"
    "inspector-links" => "Show Links & Tags"
    "inspector-trash" => "Show Trash"
    "sidebar-files" => "Browse Files"
    "sidebar-tags" => "Browse Tags"
    "file-view-toggle" =>
      if command.label == "切换文件列表视图" {
        "Switch File View to List"
      } else {
        "Switch File View to Grid"
      }
    "copy-wikilink" => "Copy Current Note Link"
    "copy-code-selection" => "Copy Selected Code Lines"
    "undo" => "Undo Note Edit"
    "redo" => "Redo Note Edit"
    _ => command.label
  }
}

///|
fn command_english_group(group : String) -> String {
  match group {
    "导航" => "Navigation"
    "文件" => "File"
    "视图" => "View"
    "编辑" => "Edit"
    "标签" => "Tab"
    "工作空间" => "Workspace"
    "其它" => "Other"
    _ => group
  }
}

///|
pub fn command_display_label(
  command : AppCommand,
  language : @domain.Language,
) -> String {
  match language {
    @domain.Zh => command.label
    @domain.En => command_english_label(command)
  }
}

///|
pub fn command_display_group(
  command : AppCommand,
  language : @domain.Language,
) -> String {
  match language {
    @domain.Zh => command.group
    @domain.En => command_english_group(command.group)
  }
}

///|
/// The single command catalog. Dynamic messages (save, close, copy link) are
/// derived from the current model at catalog-build time.
pub fn app_commands(model : AppModel) -> Array[AppCommand] {
  [
    {
      id: "quick-open",
      label: "快速打开文件",
      group: "导航",
      shortcut: Some(primary_shortcut("p")),
      message: PaletteOpen(PaletteMode::Files),
    },
    {
      id: "command-palette",
      label: "命令面板",
      group: "导航",
      shortcut: Some(primary_shortcut("p", shift=true)),
      message: PaletteOpen(PaletteMode::Commands),
    },
    {
      id: "search-workspace",
      label: "搜索工作空间",
      group: "导航",
      shortcut: Some(primary_shortcut("f", shift=true)),
      message: PaletteOpen(PaletteMode::Search),
    },
    {
      id: "find-in-note",
      label: "在笔记中查找",
      group: "编辑",
      shortcut: Some(primary_shortcut("f")),
      message: NoteFindOpened,
    },
    {
      id: "replace-in-note",
      label: "在笔记中替换",
      group: "编辑",
      shortcut: Some(primary_shortcut("h")),
      message: NoteReplaceOpened,
    },
    {
      id: "go-to-line",
      label: "跳转到行",
      group: "导航",
      shortcut: Some(primary_shortcut("g")),
      message: PaletteOpen(PaletteMode::Line),
    },
    {
      id: "format-bold",
      label: "粗体",
      group: "编辑",
      shortcut: Some(primary_shortcut("b")),
      message: FormatCommandRequested(
        @moui_richtext.MarkdownEditorCommand::Bold,
      ),
    },
    {
      id: "format-italic",
      label: "斜体",
      group: "编辑",
      shortcut: Some(primary_shortcut("i")),
      message: FormatCommandRequested(
        @moui_richtext.MarkdownEditorCommand::Italic,
      ),
    },
    {
      id: "format-code",
      label: "行内代码",
      group: "编辑",
      shortcut: Some(primary_shortcut("e")),
      message: FormatCommandRequested(
        @moui_richtext.MarkdownEditorCommand::Code,
      ),
    },
    {
      id: "format-link",
      label: "插入链接",
      group: "编辑",
      shortcut: Some(primary_shortcut("k")),
      message: FormatCommandRequested(
        @moui_richtext.MarkdownEditorCommand::Link,
      ),
    },
    {
      id: "back",
      label: "后退",
      group: "导航",
      shortcut: Some(alt_shortcut("ArrowLeft")),
      message: BackRequested,
    },
    {
      id: "forward",
      label: "前进",
      group: "导航",
      shortcut: Some(alt_shortcut("ArrowRight")),
      message: ForwardRequested,
    },
    {
      id: "next-tab",
      label: "下一个标签",
      group: "导航",
      shortcut: Some(control_shortcut("Tab")),
      message: NextTabRequested,
    },
    {
      id: "previous-tab",
      label: "上一个标签",
      group: "导航",
      shortcut: Some(control_shortcut("Tab", shift=true)),
      message: PrevTabRequested,
    },
    {
      id: "toggle-terminal",
      label: "终端面板",
      group: "视图",
      shortcut: Some(primary_shortcut("j")),
      message: TerminalToggle,
    },
    {
      id: "new-terminal",
      label: "新建终端分区",
      group: "视图",
      shortcut: Some(primary_shortcut("j", shift=true)),
      message: NewTerminalRequested,
    },
    {
      id: "copy-terminal-selection",
      label: "复制终端选中内容",
      group: "编辑",
      shortcut: None,
      message: TerminalCopy(-1),
    },
    {
      id: "toggle-remote",
      label: "远程文件夹",
      group: "视图",
      shortcut: None,
      message: RemoteToggle,
    },
    {
      id: "open-settings",
      label: "设置",
      group: "视图",
      shortcut: Some(primary_shortcut(",")),
      message: SettingsOpen,
    },
    {
      id: "save",
      label: "保存当前文件",
      group: "文件",
      shortcut: Some(primary_shortcut("s")),
      message: SaveRequested(model.active_path()),
    },
    {
      id: "new-note",
      label: "新建笔记",
      group: "文件",
      shortcut: Some(primary_shortcut("n")),
      message: NewNoteRequested,
    },
    {
      id: "new-file",
      label: "新建文件…",
      group: "文件",
      shortcut: None,
      message: NewFileInFolderRequested(
        match model.active_path() {
          "" => ""
          path => @domain.parent_rel(path) catch { _ => "" }
        },
      ),
    },
    {
      id: "new-folder",
      label: "新建文件夹…",
      group: "文件",
      shortcut: None,
      message: NewFolderInFolderRequested(
        match model.active_path() {
          "" => ""
          path => @domain.parent_rel(path) catch { _ => "" }
        },
      ),
    },
    {
      id: "rename-file",
      label: "重命名当前文件…",
      group: "文件",
      shortcut: None,
      message: RenamePathRequested(model.active_path()),
    },
    {
      id: "move-file",
      label: "移动到文件夹…",
      group: "文件",
      shortcut: None,
      message: MovePathRequested(model.active_path()),
    },
    {
      id: "reveal-folder",
      label: "打开所在目录",
      group: "文件",
      shortcut: None,
      message: RevealPathRequested(
        match model.active_path() {
          "" => ""
          path => @domain.parent_rel(path) catch { _ => "" }
        },
      ),
    },
    {
      id: "new-window",
      label: "新建窗口",
      group: "文件",
      shortcut: Some(primary_shortcut("n", shift=true)),
      message: NewWindowRequested,
    },
    {
      id: "import-file",
      label: "导入文件…",
      group: "文件",
      shortcut: Some(primary_shortcut("i")),
      message: ImportFileRequested,
    },
    {
      id: "open-folder",
      label: "打开工作空间目录",
      group: "文件",
      shortcut: Some(primary_shortcut("o")),
      message: OpenFolderRequested,
    },
    {
      id: "close-tab",
      label: "关闭当前标签",
      group: "文件",
      shortcut: Some(primary_shortcut("w")),
      message: CloseTabRequested(model.active_path()),
    },
    {
      id: "close-window",
      label: "关闭窗口",
      group: "文件",
      shortcut: Some(primary_shortcut("w", shift=true)),
      message: CloseWindowRequested,
    },
    {
      id: "reopen-tab",
      label: "重新打开关闭的标签",
      group: "文件",
      shortcut: Some(primary_shortcut("t", shift=true)),
      message: UndoCloseTabRequested,
    },
    {
      id: "refresh",
      label: "刷新工作空间",
      group: "文件",
      shortcut: Some(primary_shortcut("r")),
      message: RefreshRequested,
    },
    {
      id: "toggle-sidebar",
      label: "显示 / 隐藏文件栏",
      group: "视图",
      shortcut: Some(primary_shortcut("b")),
      message: ToggleSidebar,
    },
    {
      id: "toggle-inspector",
      label: "显示 / 隐藏检查器",
      group: "视图",
      shortcut: Some(primary_alt_shortcut("i")),
      message: ToggleInspector,
    },
    {
      id: "toggle-source",
      label: "切换源码 / 预览",
      group: "视图",
      shortcut: Some(primary_shortcut("/")),
      message: ToggleSourceMode,
    },
    {
      id: "reading-mode",
      label: "切换阅读模式",
      group: "视图",
      shortcut: Some(primary_shortcut("r", shift=true)),
      message: ToggleReadMode,
    },
    {
      id: "code-edit",
      label: "切换代码编辑 / 预览",
      group: "视图",
      shortcut: Some(primary_shortcut("e")),
      message: ToggleCodeMode,
    },
    {
      // Stable label: the native menu bar is installed once at launch and
      // dispatches by exact ActionCommand equality, so a label that flipped
      // with the mode would silently stop matching after the first toggle.
      id: "focus-mode",
      label: "专注模式",
      group: "视图",
      shortcut: Some(primary_shortcut("d", shift=true)),
      message: ToggleFocusMode,
    },
    {
      id: "split",
      label: "向右拆分当前分区",
      group: "视图",
      shortcut: Some(primary_shortcut("\\")),
      message: SplitRequested,
    },
    {
      id: "split-left",
      label: "向左拆分当前分区",
      group: "视图",
      shortcut: Some(primary_alt_shortcut("ArrowLeft")),
      message: SplitPane(@workbench.Left),
    },
    {
      id: "split-down",
      label: "向下拆分当前分区",
      group: "视图",
      shortcut: Some(primary_shortcut("ArrowDown", shift=true)),
      message: SplitPane(@workbench.Down),
    },
    {
      id: "split-up",
      label: "向上拆分当前分区",
      group: "视图",
      shortcut: Some(primary_alt_shortcut("ArrowUp")),
      message: SplitPane(@workbench.Up),
    },
    {
      id: "layout-presets",
      label: "布局预设…",
      group: "视图",
      shortcut: Some(primary_shortcut("l", shift=true)),
      message: PaletteOpen(PaletteMode::Layout),
    },
    {
      id: "pane-focus-next",
      label: "聚焦下一个分区",
      group: "视图",
      shortcut: Some(primary_alt_shortcut("]")),
      message: FocusPaneStep(1),
    },
    {
      id: "pane-focus-prev",
      label: "聚焦上一个分区",
      group: "视图",
      shortcut: Some(primary_alt_shortcut("[")),
      message: FocusPaneStep(-1),
    },
    {
      // Same stable-label rule as focus-mode: the menu bar cannot re-derive
      // model-dependent titles after launch.
      id: "maximize-pane",
      label: "最大化分区",
      group: "视图",
      shortcut: Some(primary_shortcut("m", shift=true)),
      message: ToggleMaximizePane,
    },
    {
      id: "pane-close",
      label: "关闭当前分区",
      group: "视图",
      shortcut: None,
      message: ClosePaneRequested,
    },
    {
      id: "split-close",
      label: "关闭当前分栏（合并标签）",
      group: "视图",
      shortcut: None,
      message: CloseSplitRequested,
    },
    {
      id: "inspector-outline",
      label: "显示大纲",
      group: "视图",
      shortcut: None,
      message: SetInspectorTab(InspectorTab::Outline),
    },
    {
      id: "inspector-links",
      label: "显示链接与标签",
      group: "视图",
      shortcut: None,
      message: SetInspectorTab(InspectorTab::Links),
    },
    {
      id: "inspector-ai",
      label: "显示 AI 助手",
      group: "视图",
      shortcut: None,
      message: SetInspectorTab(InspectorTab::Ai),
    },
    {
      id: "sidebar-files",
      label: "浏览文件",
      group: "视图",
      shortcut: None,
      message: SetSidebarTab(SidebarTab::Files),
    },
    {
      id: "sidebar-tags",
      label: "浏览标签",
      group: "视图",
      shortcut: None,
      message: SetSidebarTab(SidebarTab::Tags),
    },
    {
      id: "sidebar-trash",
      label: "显示回收站",
      group: "视图",
      shortcut: None,
      message: SetSidebarTab(SidebarTab::Trash),
    },
    {
      id: "file-view-toggle",
      label: if model.file_view_mode is Grid {
        "切换文件列表视图"
      } else {
        "切换文件图标视图"
      },
      group: "视图",
      shortcut: None,
      message: SetFileViewMode(
        if model.file_view_mode is Grid {
          FileViewMode::List
        } else {
          FileViewMode::Grid
        },
      ),
    },
    {
      id: "copy-wikilink",
      label: "复制当前笔记的双链",
      group: "编辑",
      shortcut: None,
      message: CopyWikiLinkRequested,
    },
    {
      id: "copy-code-selection",
      label: "复制选中的代码行",
      group: "编辑",
      shortcut: None,
      message: CodeCopySelectionRequested,
    },
    {
      id: "undo",
      label: "撤销笔记编辑",
      group: "编辑",
      shortcut: None,
      message: UndoRequested,
    },
    {
      id: "redo",
      label: "重做笔记编辑",
      group: "编辑",
      shortcut: None,
      message: RedoRequested,
    },
  ]
}

///|
fn fuzzy_command_score(query : String, target : String) -> Int32? {
  if query == "" {
    return Some(0)
  }
  let q = query.to_lower()
  let lower = target.to_lower()
  if lower.has_prefix(q) {
    return Some(60 + q.length())
  }
  let q_chars = q.to_array()
  let t_chars = lower.to_array()
  let mut qi = 0
  let mut ti = 0
  let mut score = 0
  let mut last = -2
  while qi < q_chars.length() && ti < t_chars.length() {
    if q_chars[qi] == t_chars[ti] {
      score = score + 2
      if ti == last + 1 {
        score = score + 3
      }
      last = ti
      qi = qi + 1
    }
    ti = ti + 1
  }
  if qi < q_chars.length() {
    None
  } else {
    Some(score)
  }
}

///|
priv struct ScoredCommand {
  score : Int32
  command : AppCommand
}

///|
fn higher_fuzzy_score(left : Int32?, right : Int32?) -> Int32? {
  match (left, right) {
    (Some(a), Some(b)) => Some(a.max(b))
    (Some(a), None) => Some(a)
    (None, Some(b)) => Some(b)
    (None, None) => None
  }
}

///|
/// Fuzzy-filter the command catalog by label and group. Both the canonical
/// Chinese and the English display text are searched, so an English query
/// still finds commands while the interface is Chinese (and vice versa). Empty
/// queries keep the catalog order; non-empty queries rank label matches above
/// group matches.
pub fn filter_app_commands(
  commands : Array[AppCommand],
  query : String,
) -> Array[AppCommand] {
  let trimmed = query.trim().to_owned()
  if trimmed == "" {
    return commands.copy()
  }
  let scored : Array[ScoredCommand] = []
  for command in commands {
    let label_score = higher_fuzzy_score(
      fuzzy_command_score(trimmed, command.label),
      fuzzy_command_score(trimmed, command_english_label(command)),
    )
    let group_score = higher_fuzzy_score(
      fuzzy_command_score(trimmed, command.group),
      fuzzy_command_score(trimmed, command_english_group(command.group)),
    )
    match (label_score, group_score) {
      (Some(label), Some(group)) =>
        scored.push({ score: label * 2 + group, command, })
      (Some(label), None) => scored.push({ score: label * 2, command, })
      (None, Some(group)) => scored.push({ score: group, command, })
      (None, None) => ()
    }
  }
  scored.sort_by((a, b) => {
    if a.score != b.score {
      b.score.compare(a.score)
    } else {
      @domain.compare_text(a.command.label, b.command.label)
    }
  })
  scored.map(item => item.command)
}

///|
pub fn find_app_command(
  commands : Array[AppCommand],
  id : String,
) -> AppCommand? {
  for command in commands {
    if command.id == id {
      return Some(command)
    }
  }
  None
}

///|
fn app_program_command(
  command : AppCommand,
  key : String,
  meta~ : Bool,
  control~ : Bool,
  shift~ : Bool,
  alt~ : Bool,
  language~ : @domain.Language,
) -> @moui.ProgramCommand[Msg] {
  @moui.ProgramCommand::new(
    command=app_action_command(
      command,
      key,
      meta~,
      control~,
      shift~,
      alt~,
      language~,
    ),
    message=command.message,
  )
}

///|
/// The single ActionCommand shape shared by the runtime shortcut table and the
/// native menu bar. Menu dispatch compares the whole struct, so both sides must
/// build it here instead of hand-copying labels or modifiers.
fn app_action_command(
  command : AppCommand,
  key : String,
  meta~ : Bool,
  control~ : Bool,
  shift~ : Bool,
  alt~ : Bool,
  language~ : @domain.Language,
) -> @views.ActionCommand {
  // Native menus are installed in the interface language, and a menu click
  // dispatches by whole-struct equality. The runtime table therefore has to
  // use the same localized label and group, while `AppCommand.label` stays
  // canonical for stable keyboard routing and tests.
  @views.ActionCommand::new(
    intent=@views.CommandIntent::Activate,
    label=command_display_label(command, language),
    shortcut=Some(
      @views.KeyboardShortcut::new(
        key~,
        modifiers=@views.KeyModifiers::new(shift~, control~, alt~, meta~),
      ),
    ),
    group=command_display_group(command, language),
    context_menu=false,
  )
}

///|
/// Resolve a catalog shortcut under the platform's primary modifier. The native
/// macOS menu needs the same key/mask pair the runtime table registers.
fn shortcut_accelerator(
  shortcut : ShortcutSpec,
  primary_modifier~ : PrimaryModifier,
) -> (Bool, Bool, Bool, Bool) {
  if shortcut.primary {
    match primary_modifier {
      PrimaryModifier::Meta => (true, false, shortcut.shift, shortcut.alt)
      PrimaryModifier::Control => (false, true, shortcut.shift, shortcut.alt)
    }
  } else if shortcut.control_only {
    (false, true, shortcut.shift, false)
  } else {
    (false, false, shortcut.shift, shortcut.alt)
  }
}

///|
/// Registers one catalog shortcut under the platform's primary modifier.
/// Windows/Linux keep Control; macOS registers Meta only so plain Control
/// combinations stay available for terminal input and editor bindings.
fn push_shortcut_commands(
  commands : Array[@moui.ProgramCommand[Msg]],
  command : AppCommand,
  key : String,
  shortcut : ShortcutSpec,
  primary_modifier~ : PrimaryModifier = Control,
  language~ : @domain.Language,
) -> Unit {
  let (meta, control, shift, alt) = shortcut_accelerator(
    shortcut,
    primary_modifier~,
  )
  commands.push(
    app_program_command(command, key, meta~, control~, shift~, alt~, language~),
  )
}

///|
/// macOS reports the shifted character (`D`) instead of the physical key
/// (`d`) for Shift combinations, so shifted shortcuts also register the
/// uppercase variant. Without this every ⌘⇧… shortcut silently fails.
fn shifted_key_variant(key : String) -> String? {
  if key.length() == 1 && "abcdefghijklmnopqrstuvwxyz".contains(key) {
    Some(key.to_upper())
  } else {
    None
  }
}

///|
/// Host-visible command table. `primary_modifier` picks the accelerator the
/// host reserves for primary shortcuts; arrow commands exist only while the
/// palette is open so they cannot shadow editor navigation.
pub fn app_program_commands(
  model : AppModel,
  primary_modifier~ : PrimaryModifier = Control,
) -> Array[@moui.ProgramCommand[Msg]] {
  let commands : Array[@moui.ProgramCommand[Msg]] = []
  // The palette is modal: keep only its own mode switches while open, so
  // ⌘W/⌘S/⌘N cannot mutate the workspace behind the overlay.
  let catalog = if model.palette_open {
    app_commands(model).filter(command => {
      command.id == "quick-open" ||
      command.id == "command-palette" ||
      command.id == "search-workspace"
    })
  } else {
    app_commands(model)
  }
  for command in catalog {
    match command.shortcut {
      Some(shortcut) => {
        push_shortcut_commands(
          commands,
          command,
          shortcut.key,
          shortcut,
          primary_modifier~,
          language=model.settings.language,
        )
        if shortcut.shift {
          match shifted_key_variant(shortcut.key) {
            Some(upper) =>
              push_shortcut_commands(
                commands,
                command,
                upper,
                shortcut,
                primary_modifier~,
                language=model.settings.language,
              )
            None => ()
          }
        }
      }
      None => ()
    }
  }
  // A focused terminal owns the standard Edit actions. Without a registered
  // Copy/Paste command the native menu click falls through to the canvas first
  // responder and does nothing, because a terminal grid is not a text field.
  if !model.palette_open &&
    !model.settings_open &&
    terminal_focused_pane(model) >= 0 {
    commands.push(
      @moui.ProgramCommand::new(
        command=native_edit_action(
          @views.CommandIntent::Copy,
          trm(model, "复制", "Copy"),
          "c",
        ),
        message=TerminalCopyFocused,
      ),
    )
    commands.push(
      @moui.ProgramCommand::new(
        command=native_edit_action(
          @views.CommandIntent::Paste,
          trm(model, "粘贴", "Paste"),
          "v",
        ),
        message=TerminalPasteRequested(-1),
      ),
    )
  }
  if model.palette_open {
    commands.push(
      @moui.ProgramCommand::new(
        command=@views.ActionCommand::new(
          intent=@views.CommandIntent::Activate,
          label="",
          shortcut=Some(@views.KeyboardShortcut::new(key="ArrowUp")),
        ),
        message=PaletteMove(-1),
      ),
    )
    commands.push(
      @moui.ProgramCommand::new(
        command=@views.ActionCommand::new(
          intent=@views.CommandIntent::Activate,
          label="",
          shortcut=Some(@views.KeyboardShortcut::new(key="ArrowDown")),
        ),
        message=PaletteMove(1),
      ),
    )
    commands.push(
      @moui.ProgramCommand::new(
        command=@views.ActionCommand::new(
          intent=@views.CommandIntent::Activate,
          label="",
          shortcut=Some(@views.KeyboardShortcut::new(key="Enter")),
        ),
        message=PaletteRunSelected,
      ),
    )
  }
  for command in context_menu_commands(model) {
    commands.push(command)
  }
  commands
}

///|
/// Context-menu-only entries. They carry `context_menu=true`, so the host
/// includes them in the native right-click menu; without that flag the same
/// message would be dead weight in every frame's command table.
fn context_command(
  label : String,
  group : String,
  message : Msg,
) -> @moui.ProgramCommand[Msg] {
  @moui.ProgramCommand::new(
    command=@views.ActionCommand::new(
      intent=@views.CommandIntent::Activate,
      label~,
      group~,
      context_menu=true,
    ),
    message~,
  )
}

///|
/// The menu for whatever was secondary-clicked. A hit view records the target
/// through `ContextMenuOpened`, and the host reads the command table right
/// after the event is applied, so the list reflects this slot exactly.
fn context_menu_commands(model : AppModel) -> Array[@moui.ProgramCommand[Msg]] {
  let commands : Array[@moui.ProgramCommand[Msg]] = []
  match model.context_target {
    ContextNone => ()
    ContextTab(group_index, path) => {
      let mut pinned = false
      if group_index >= 0 && group_index < model.layout.groups.length() {
        let group = model.layout.groups[group_index]
        let index = group.find(path)
        if index >= 0 {
          pinned = group.tabs[index].pinned
        }
      }
      commands.push(
        context_command(
          trm(model, "关闭标签", "Close Tab"),
          trm(model, "标签", "Tab"),
          CloseTabRequested(path),
        ),
      )
      commands.push(
        context_command(
          trm(model, "关闭其他标签", "Close Other Tabs"),
          trm(model, "标签", "Tab"),
          CloseOtherTabsRequested(path),
        ),
      )
      commands.push(
        context_command(
          trm(model, "重新打开关闭的标签", "Reopen Closed Tab"),
          trm(model, "标签", "Tab"),
          UndoCloseTabRequested,
        ),
      )
      commands.push(
        context_command(
          if pinned {
            trm(model, "取消固定标签", "Unpin Tab")
          } else {
            trm(model, "固定标签", "Pin Tab")
          },
          trm(model, "标签", "Tab"),
          ToggleTabPinnedRequested(path),
        ),
      )
      commands.push(
        context_command(
          trm(model, "复制文件路径", "Copy File Path"),
          trm(model, "标签", "Tab"),
          ClipboardWriteRequested(path),
        ),
      )
    }
    ContextFile(path, is_dir) => {
      // Creating inside the clicked row is VSCode's rule: a folder is its own
      // target, a file contributes its containing folder.
      let folder = if is_dir {
        path
      } else {
        @domain.parent_rel(path) catch {
          _ => ""
        }
      }
      commands.push(
        context_command(
          trm(model, "新建文件", "New File"),
          trm(model, "文件", "File"),
          NewFileInFolderRequested(folder),
        ),
      )
      commands.push(
        context_command(
          trm(model, "新建文件夹", "New Folder"),
          trm(model, "文件", "File"),
          NewFolderInFolderRequested(folder),
        ),
      )
      commands.push(
        context_command(
          if is_dir {
            trm(model, "展开 / 收起目录", "Expand / Collapse Folder")
          } else {
            trm(model, "打开文件", "Open File")
          },
          trm(model, "文件", "File"),
          if is_dir {
            ToggleDir(path)
          } else {
            SelectFile(path)
          },
        ),
      )
      commands.push(
        context_command(
          trm(model, "重命名", "Rename"),
          trm(model, "文件", "File"),
          RenamePathRequested(path),
        ),
      )
      commands.push(
        context_command(
          trm(model, "移动到文件夹", "Move to Folder"),
          trm(model, "文件", "File"),
          MovePathRequested(path),
        ),
      )
      commands.push(
        context_command(
          trm(model, "打开所在目录", "Reveal Folder"),
          trm(model, "文件", "File"),
          RevealPathRequested(folder),
        ),
      )
      commands.push(
        context_command(
          trm(model, "复制文件路径", "Copy File Path"),
          trm(model, "文件", "File"),
          ClipboardWriteRequested(path),
        ),
      )
      if !is_dir {
        commands.push(
          context_command(
            trm(model, "移到回收站", "Move to Trash"),
            trm(model, "文件", "File"),
            TrashPathRequested(path),
          ),
        )
      }
    }
    ContextEditor(_) => {
      let path = model.active_path()
      if path != "" {
        commands.push(
          context_command(
            trm(model, "保存当前文件", "Save Current File"),
            trm(model, "编辑", "Edit"),
            SaveRequested(path),
          ),
        )
      }
      commands.push(
        context_command(
          trm(model, "撤销", "Undo"),
          trm(model, "编辑", "Edit"),
          UndoRequested,
        ),
      )
      commands.push(
        context_command(
          trm(model, "重做", "Redo"),
          trm(model, "编辑", "Edit"),
          RedoRequested,
        ),
      )
      if model.note_source_mode {
        commands.push(
          context_command(
            trm(model, "复制选中代码", "Copy Selected Code"),
            trm(model, "编辑", "Edit"),
            CodeCopySelectionRequested,
          ),
        )
      }
    }
    ContextTerminal(pane_id) => {
      commands.push(
        context_command(
          trm(model, "复制选中内容", "Copy Selection"),
          trm(model, "终端", "Terminal"),
          TerminalCopy(pane_id),
        ),
      )
      commands.push(
        context_command(
          trm(model, "粘贴剪贴板", "Paste Clipboard"),
          trm(model, "终端", "Terminal"),
          TerminalPasteRequested(pane_id),
        ),
      )
      commands.push(
        context_command(
          trm(model, "清屏", "Clear Terminal"),
          trm(model, "终端", "Terminal"),
          TerminalClear(pane_id),
        ),
      )
      commands.push(
        context_command(
          trm(model, "中断命令", "Interrupt Command"),
          trm(model, "终端", "Terminal"),
          TerminalInterrupt(pane_id),
        ),
      )
      commands.push(
        context_command(
          trm(model, "结束会话", "End Session"),
          trm(model, "终端", "Terminal"),
          TerminalStopRequested(pane_id),
        ),
      )
      commands.push(
        context_command(
          trm(model, "新建终端分区", "New Terminal Pane"),
          trm(model, "终端", "Terminal"),
          NewTerminalRequested,
        ),
      )
      commands.push(
        context_command(
          trm(model, "关闭分区", "Close Pane"),
          trm(model, "终端", "Terminal"),
          ClosePaneById(pane_id),
        ),
      )
    }
  }
  commands
}
