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
  id : String
  label : String
  group : String
  shortcut : ShortcutSpec?
  message : Msg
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
      id: "focus-mode",
      label: if model.focus_mode {
        "退出专注模式"
      } else {
        "专注模式"
      },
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
      id: "maximize-pane",
      label: if model.maximized_pane >= 0 {
        "还原分区布局"
      } else {
        "最大化当前分区"
      },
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
      id: "inspector-trash",
      label: "显示回收站",
      group: "视图",
      shortcut: None,
      message: SetInspectorTab(InspectorTab::Trash),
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
/// Fuzzy-filter the command catalog by label and group. Empty queries keep the
/// catalog order; non-empty queries rank label matches above group matches.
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
    let label_score = fuzzy_command_score(trimmed, command.label)
    let group_score = fuzzy_command_score(trimmed, command.group)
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
) -> @moui.ProgramCommand[Msg] {
  @moui.ProgramCommand::new(
    command=@views.ActionCommand::new(
      intent=@views.CommandIntent::Activate,
      label=command.label,
      shortcut=Some(
        @views.KeyboardShortcut::new(
          key~,
          modifiers=@views.KeyModifiers::new(shift~, control~, alt~, meta~),
        ),
      ),
      group=command.group,
      context_menu=false,
    ),
    message=command.message,
  )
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
) -> Unit {
  if shortcut.primary {
    match primary_modifier {
      PrimaryModifier::Meta =>
        commands.push(
          app_program_command(
            command,
            key,
            meta=true,
            control=false,
            shift=shortcut.shift,
            alt=shortcut.alt,
          ),
        )
      PrimaryModifier::Control =>
        commands.push(
          app_program_command(
            command,
            key,
            meta=false,
            control=true,
            shift=shortcut.shift,
            alt=shortcut.alt,
          ),
        )
    }
  } else if shortcut.control_only {
    commands.push(
      app_program_command(
        command,
        key,
        meta=false,
        control=true,
        shift=shortcut.shift,
        alt=false,
      ),
    )
  } else {
    commands.push(
      app_program_command(
        command,
        key,
        meta=false,
        control=false,
        shift=shortcut.shift,
        alt=shortcut.alt,
      ),
    )
  }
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
              )
            None => ()
          }
        }
      }
      None => ()
    }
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
  commands
}
