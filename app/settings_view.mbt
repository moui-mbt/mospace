///|
/// The workspace's display name: its last path segment. The full path is
/// already the row's caption, so the control only needs the folder's own name.
fn workspace_display_name(root : String, language : @domain.Language) -> String {
  let mut name = ""
  for part in root.split("/") {
    let owned = part.trim().to_owned()
    if owned != "" {
      name = owned
    }
  }
  if name == "" {
    tr(language, "未打开工作空间", "No workspace open")
  } else {
    name
  }
}

///|
/// One settings line: a title with an explanatory caption on the left and a
/// control pinned to the right edge of the content column.
fn settings_row(
  title : String,
  detail : String,
  control : @core.View[Msg],
  width : Double,
  control_width~ : Double = 160.0,
) -> @core.View[Msg] {
  // Row math: text column + spacing + spacer minimum + spacing + control must
  // fit exactly in the content width. Deriving the text column from the real
  // control width keeps wide fields and button groups inside the dialog instead
  // of letting them clip at its trailing padding.
  let text_width = (width - control_width - 36.0).max(140.0)
  let items : Array[@core.View[Msg]] = [
    @views.text(
      title,
      role=Body,
      width=text_width,
      height=20.0,
      align=TextStart,
    )
    .font(ui_font(13.0))
    .foreground(ui_text()),
  ]
  if detail != "" {
    items.push(
      @views.text(
        detail,
        role=Caption,
        width=text_width,
        height=28.0,
        align=TextStart,
        wrap=true,
      )
      .font(ui_font(11.0))
      .foreground(ui_muted()),
    )
  }
  @views.row(
    [
      @views.column(items, spacing=2.0, justify=@style.Center),
      @views.spacer(min_length=12.0, weight=1.0),
      control,
    ],
    spacing=12.0,
    align=Center,
    justify=@style.Start,
  )
}

///|
fn settings_stepper(
  value : String,
  decrement : Msg,
  increment : Msg,
  value_width~ : Double = 64.0,
  language~ : @domain.Language = @domain.Zh,
) -> @core.View[Msg] {
  @views.row(
    [
      @views.button(
        "−",
        on_click=decrement,
        variant=Outline,
        width=28.0,
        height=26.0,
      ).accessibility_label(tr(language, "减小", "Decrease")),
      @views.text(
        value,
        role=Body,
        width=value_width,
        height=22.0,
        align=TextCenter,
      )
      .font(ui_font(12.0))
      .foreground(ui_text()),
      @views.button(
        "+",
        on_click=increment,
        variant=Outline,
        width=28.0,
        height=26.0,
      ).accessibility_label(tr(language, "增大", "Increase")),
    ],
    spacing=4.0,
    align=Center,
    justify=@style.End,
  )
}

///|
fn settings_rail_button(
  section : SettingsSection,
  active : Bool,
  width : Double,
  language : @domain.Language,
) -> @core.View[Msg] {
  let title = section.display_label(language)
  @views.button(
    title,
    on_click=SettingsSectionSelected(section),
    variant=if active { Tonal } else { Ghost },
    style=if active { rail_active_style() } else { quiet_button_style() },
    width~,
    height=28.0,
    label_align=TextStart,
  ).accessibility_label(
    tr(language, "设置分区：", "Settings section: ") + title,
  )
}

///|
fn settings_rail(model : AppModel, height : Double) -> @core.View[Msg] {
  let items : Array[@core.View[Msg]] = []
  for section in settings_sections() {
    items.push(
      settings_rail_button(
        section,
        model.settings_section == section,
        148.0,
        model.settings.language,
      ),
    )
  }
  @views.column(items, spacing=2.0, justify=@style.Start, align=@style.Start).frame(
    width=148.0,
    height~,
  )
}

///|
fn settings_general(model : AppModel, width : Double) -> @core.View[Msg] {
  let language_items = [
    @views.choice_item("zh", "中文"),
    @views.choice_item("en", "English"),
  ]
  let language_row = settings_row(
    trm(model, "界面语言", "Interface language"),
    trm(
      model, "切换整个窗口与菜单栏的显示语言，立即生效。", "Choose the language for the window and menu bar. Applies immediately.",
    ),
    @views.segmented_control(
      language_items,
      selected=model.settings.language.label(),
      on_select=label => SetLanguage(@domain.language_from_label(label)),
      size=Compact,
      width=176.0,
    ),
    width,
    control_width=176.0,
  )
  let mode_items = [
    @views.choice_item("edit", trm(model, "编辑", "Edit")),
    @views.choice_item("read", trm(model, "阅读", "Read")),
  ]
  let mode_row = settings_row(
    trm(model, "Markdown 打开方式", "Markdown open mode"),
    trm(
      model, "新打开的 Markdown 笔记默认进入编辑或阅读视图；已固定的标签保留自己的视图。",
      "New Markdown notes open in edit or read view; pinned tabs keep their own mode.",
    ),
    @views.segmented_control(
      mode_items,
      selected=model.settings.open_mode.label(),
      on_select=label => {
        SetNoteOpenMode(@domain.note_open_mode_from_label(label))
      },
      size=Compact,
      width=160.0,
    ),
    width,
  )
  let root_row = settings_row(
    trm(model, "当前工作空间", "Current workspace"),
    model.root,
    @views.text(
      workspace_display_name(model.root, model.settings.language),
      role=Caption,
      width=160.0,
      height=22.0,
      align=TextEnd,
    )
    .font(ui_font(11.0))
    .foreground(ui_muted()),
    width,
  )
  @views.column(
    [
      section_label(trm(model, "界面", "Interface")),
      language_row,
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      mode_row,
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      root_row,
    ],
    spacing=10.0,
    justify=@style.Start,
  ).frame(width~)
}

///|
/// Accent presets offered by appearance settings. Every entry is a canonical
/// `#RRGGBB` seed; the label only feeds the accessibility name.
fn accent_presets(language : @domain.Language) -> Array[(String, String)] {
  [
    ("#2D6A5A", tr(language, "青绿", "Teal")),
    ("#2F5EA8", tr(language, "靛蓝", "Indigo")),
    ("#6B4FA3", tr(language, "紫罗兰", "Violet")),
    ("#B35A2F", tr(language, "陶土", "Terracotta")),
    ("#A66A1E", tr(language, "琥珀", "Amber")),
    ("#8A3B4A", tr(language, "酒红", "Wine")),
  ]
}

///|
fn settings_appearance(model : AppModel, width : Double) -> @core.View[Msg] {
  let mode_items = [
    @views.choice_item("light", trm(model, "浅色", "Light")),
    @views.choice_item("dark", trm(model, "深色", "Dark")),
    @views.choice_item("system", trm(model, "跟随系统", "System")),
  ]
  let mode_row = settings_row(
    trm(model, "明暗模式", "Appearance"),
    trm(
      model, "浅色是暖纸底色，深色是墨色底；跟随系统会随系统外观即时切换。",
      "Light uses a warm paper canvas, dark uses ink; System follows the OS appearance live.",
    ),
    @views.segmented_control(
      mode_items,
      selected=model.settings.theme.mode.label(),
      on_select=label => SetThemeMode(@domain.theme_mode_from_label(label)),
      size=Compact,
      width=240.0,
    ),
    width,
    control_width=240.0,
  )
  let applied = @domain.normalize_accent_color(model.settings.theme.accent).unwrap_or(
    @domain.ThemePrefs::default().accent,
  )
  let swatches : Array[@core.View[Msg]] = []
  for preset in accent_presets(model.settings.language) {
    let (hex, name) = preset
    let selected = applied == hex
    swatches.push(
      @views.button(
        if selected {
          "✓"
        } else {
          ""
        },
        on_click=ThemeAccentChanged(hex),
        style=swatch_button_style(seed_color(hex), selected),
        width=26.0,
        height=26.0,
      ).accessibility_label(
        trm(model, "强调色：", "Accent color: ") + name + " " + hex,
      ),
    )
  }
  let accent_row = settings_row(
    trm(model, "强调色", "Accent color"),
    trm(
      model,
      "预设只替换强调色，明暗底色保持不变；当前 " +
      applied +
      "。",
      "Presets change only the accent; the light/dark canvas stays. Current " +
      applied +
      ".",
    ),
    @views.row(swatches, spacing=4.0, align=Center, justify=@style.End),
    width,
    control_width=176.0,
  )
  let custom_row = settings_row(
    trm(model, "自定义颜色", "Custom color"),
    trm(
      model, "支持 #RGB 与 #RRGGBB；输入合法时才应用，未完成的草稿不会改变当前主题。",
      "Accepts #RGB or #RRGGBB; only a valid value is applied, so an unfinished draft cannot change the theme.",
    ),
    @views.row(
      [
        @views.container(
          @views.text("", role=Caption, width=1.0, height=1.0),
          width=22.0,
          height=22.0,
          background=ui_accent(),
          corner_radius=6.0,
          border=Some(
            @core.BorderStyle::new(
              brush=@core.Brush::solid(ui_border()),
              width=1.0,
            ),
          ),
          padding=0.0,
        ),
        @views.text_field(
          model.accent_draft,
          on_input=value => ThemeAccentChanged(value),
          placeholder="#2D6A5A",
          width=96.0,
          height=26.0,
        ).accessibility_label(
          trm(model, "强调色十六进制值", "Accent color hex value"),
        ),
        @views.button(
          trm(model, "恢复", "Reset"),
          on_click=ThemeAccentReset,
          variant=Outline,
          width=46.0,
          height=26.0,
        ).accessibility_label(
          trm(model, "恢复默认强调色", "Reset to the default accent"),
        ),
      ],
      spacing=6.0,
      align=Center,
      justify=@style.End,
    ),
    width,
    control_width=176.0,
  )
  @views.column(
    [
      section_label(trm(model, "主题", "Theme")),
      mode_row,
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      accent_row,
      custom_row,
    ],
    spacing=10.0,
    justify=@style.Start,
  ).frame(width~)
}

///|
fn settings_reading(model : AppModel, width : Double) -> @core.View[Msg] {
  let measure = model.settings.reading_width.to_int().to_string() + " pt"
  let width_row = settings_row(
    trm(model, "阅读行宽", "Reading measure"),
    trm(
      model, "阅读视图与只读预览的最大正文宽度；窗口更窄时正文跟随窗口。",
      "Maximum text width in reading view and read-only previews; narrower windows shrink the text column.",
    ),
    settings_stepper(
      measure,
      ReadingWidthStep(-1),
      ReadingWidthStep(1),
      value_width=72.0,
      language=model.settings.language,
    ),
    width,
  )
  let focus_row = settings_row(
    trm(model, "专注模式", "Focus mode"),
    if model.focus_mode {
      trm(
        model, "当前已开启：只保留编辑区。按 Esc 或再次点击左侧图标退出。",
        "Currently on: only the editor remains. Press Esc or click the rail icon again to exit.",
      )
    } else {
      trm(
        model, "隐藏侧栏与检查器，只保留编辑区。", "Hide the sidebar and inspector, leaving just the editor.",
      )
    },
    @views.button(
      if model.focus_mode {
        trm(model, "退出专注模式", "Exit Focus Mode")
      } else {
        trm(model, "进入专注模式", "Enter Focus Mode")
      },
      on_click=ToggleFocusMode,
      variant=Outline,
      width=120.0,
      height=26.0,
    ),
    width,
  )
  @views.column(
    [
      section_label(trm(model, "排版", "Typography")),
      width_row,
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      focus_row,
    ],
    spacing=10.0,
    justify=@style.Start,
  ).frame(width~)
}

///|
fn settings_terminal(model : AppModel, width : Double) -> @core.View[Msg] {
  let shell_row = settings_row(
    trm(model, "Shell 程序", "Shell program"),
    trm(
      model, "留空使用 $SHELL，再回退到 /bin/sh。启动新会话时生效。",
      "Empty uses $SHELL, then falls back to /bin/sh. Applied to new sessions.",
    ),
    @views.text_field(
      model.settings.terminal.shell,
      on_input=value => TerminalShellChanged(value),
      placeholder="/bin/bash",
      width=200.0,
      height=26.0,
    ).accessibility_label(trm(model, "Shell 程序", "Shell program")),
    width,
    control_width=200.0,
  )
  let font_row = settings_row(
    trm(model, "字号", "Font size"),
    trm(
      model, "终端转写区等宽字号。", "Monospaced font size in the terminal transcript.",
    ),
    settings_stepper(
      model.settings.terminal.font_size.to_int().to_string() + " pt",
      TerminalFontStep(-1),
      TerminalFontStep(1),
      value_width=64.0,
      language=model.settings.language,
    ),
    width,
  )
  let scrollback_row = settings_row(
    trm(model, "回滚行数", "Scrollback lines"),
    trm(
      model, "保留的终端输出行数，超出后丢弃最旧的行。", "Terminal output lines kept in the transcript; the oldest are dropped first.",
    ),
    settings_stepper(
      if model.settings.language is @domain.En {
        model.settings.terminal.scrollback.to_string() + " lines"
      } else {
        model.settings.terminal.scrollback.to_string() + " 行"
      },
      TerminalScrollbackStep(-1),
      TerminalScrollbackStep(1),
      value_width=80.0,
      language=model.settings.language,
    ),
    width,
  )
  let primary_terminal = match
    model.terminals.get(terminal_primary_pane(model)) {
    Some(state) => Some(state)
    None => None
  }
  let terminal_live = match primary_terminal {
    Some(state) => state.running
    None => false
  }
  let terminal_label = match primary_terminal {
    Some(state) => state.shell_label
    None => ""
  }
  let open_row = settings_row(
    trm(model, "终端面板", "Terminal panel"),
    if terminal_live {
      trm(
        model,
        "会话运行中（" + terminal_label + "）。",
        "A session is running (" + terminal_label + ").",
      )
    } else if model.terminal_open {
      trm(
        model, "面板已打开，尚未启动会话。", "The panel is open, but no session has started.",
      )
    } else {
      trm(
        model, "在底部打开一个真实 PTY 会话，可在当前工作空间目录下执行命令。",
        "Open a real PTY session at the bottom to run commands in the workspace folder.",
      )
    },
    @views.row(
      [
        @views.button(
          if model.terminal_open {
            trm(model, "聚焦面板", "Focus Panel")
          } else {
            trm(model, "打开终端", "Open Terminal")
          },
          on_click=TerminalToggle,
          variant=Primary,
          width=96.0,
          height=26.0,
        ),
        @views.button(
          trm(model, "结束会话", "End Session"),
          on_click=TerminalStopRequested(terminal_primary_pane(model)),
          variant=Outline,
          width=84.0,
          height=26.0,
        ),
      ],
      spacing=6.0,
      align=Center,
      justify=@style.End,
    ),
    width,
    control_width=186.0,
  )
  @views.column(
    [
      section_label(trm(model, "会话", "Session")),
      shell_row,
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      font_row,
      scrollback_row,
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      open_row,
    ],
    spacing=10.0,
    justify=@style.Start,
  ).frame(width~)
}

///|
fn settings_remote(model : AppModel, width : Double) -> @core.View[Msg] {
  let port_row = settings_row(
    trm(model, "默认端口", "Default port"),
    trm(model, "SSH 连接端口。", "SSH connection port."),
    settings_stepper(
      model.settings.remote.port.to_string(),
      RemotePortStep(-1),
      RemotePortStep(1),
      value_width=56.0,
      language=model.settings.language,
    ),
    width,
  )
  let identity_row = settings_row(
    trm(model, "私钥路径", "Identity file"),
    trm(
      model, "留空则由系统 ssh 配置与 ssh-agent 决定。", "Empty lets the system ssh config and ssh-agent decide.",
    ),
    @views.text_field(
      model.settings.remote.identity,
      on_input=value => RemoteIdentityChanged(value),
      placeholder="~/.ssh/id_ed25519",
      width=200.0,
      height=26.0,
    ).accessibility_label(
      trm(model, "SSH 私钥路径", "SSH identity file path"),
    ),
    width,
    control_width=200.0,
  )
  let timeout_row = settings_row(
    trm(model, "连接超时", "Connection timeout"),
    trm(
      model, "单次远程命令的最长等待时间。", "Longest wait for a single remote command.",
    ),
    settings_stepper(
      model.settings.remote.timeout_seconds.to_string() + " s",
      RemoteTimeoutStep(-1),
      RemoteTimeoutStep(1),
      value_width=64.0,
      language=model.settings.language,
    ),
    width,
  )
  let remote_visible = model.sidebar_tab is Remote &&
    model.layout.show_left &&
    !model.focus_mode
  let host_suffix = if model.remote_host == "" {
    ""
  } else {
    trm(
      model,
      " 当前主机：" + model.remote_host + " " + model.remote_path,
      " Current host: " + model.remote_host + " " + model.remote_path,
    )
  }
  let open_row = settings_row(
    trm(model, "远程浏览器", "Remote browser"),
    trm(
      model,
      "左侧快捷栏的「远程资源管理器」按钮可通过本机 ssh 浏览远端目录，并以只读标签预览文件。" +
      host_suffix,
      "The Remote explorer button on the activity rail browses remote folders over the local ssh client and opens files as read-only tabs." +
      host_suffix,
    ),
    @views.button(
      if remote_visible {
        trm(model, "聚焦远程浏览器", "Focus Remote Browser")
      } else {
        trm(model, "打开远程浏览器", "Open Remote Browser")
      },
      on_click=RemoteToggle,
      variant=Primary,
      width=112.0,
      height=26.0,
    ),
    width,
    control_width=112.0,
  )
  @views.column(
    [
      section_label(trm(model, "连接", "Connection")),
      port_row,
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      identity_row,
      timeout_row,
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      open_row,
    ],
    spacing=10.0,
    justify=@style.Start,
  ).frame(width~)
}

///|
fn settings_ai(model : AppModel, width : Double) -> @core.View[Msg] {
  let endpoint_row = settings_row(
    trm(model, "服务端点", "Service endpoint"),
    trm(
      model, "OpenAI 兼容的 base URL，例如 https://api.deepseek.com。", "OpenAI-compatible base URL, for example https://api.deepseek.com.",
    ),
    @views.text_field(
      model.settings.ai.endpoint,
      on_input=value => ProviderEndpointChanged(value),
      placeholder="https://api.deepseek.com",
      width=220.0,
      height=26.0,
    ).accessibility_label(trm(model, "AI 服务端点", "AI service endpoint")),
    width,
    control_width=220.0,
  )
  let model_row = settings_row(
    trm(model, "模型名称", "Model name"),
    trm(
      model, "请求体里使用的 model 字段。", "The model field sent in the request body.",
    ),
    @views.text_field(
      model.settings.ai.model,
      on_input=value => ProviderModelChanged(value),
      placeholder="deepseek-chat",
      width=220.0,
      height=26.0,
    ).accessibility_label(trm(model, "AI 模型名称", "AI model name")),
    width,
    control_width=220.0,
  )
  let key_row = settings_row(
    trm(model, "API 密钥", "API key"),
    trm(
      model, "只保存在本次会话内存里，不写入平台设置，也不会进入工作空间。",
      "Kept in this session's memory only; never written to platform settings or the workspace.",
    ),
    @views.text_field(
      model.provider.api_key,
      on_input=value => ProviderKeyChanged(value),
      placeholder=trm(
        model, "sk-…（仅本次会话）", "sk-… (this session only)",
      ),
      width=220.0,
      height=26.0,
    ).accessibility_label(
      trm(
        model, "AI API 密钥，仅本次会话", "AI API key, this session only",
      ),
    ),
    width,
    control_width=220.0,
  )
  @views.column(
    [
      section_label(trm(model, "提供方", "Provider")),
      endpoint_row,
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      model_row,
      key_row,
    ],
    spacing=10.0,
    justify=@style.Start,
  ).frame(width~)
}

///|
fn settings_shortcuts(model : AppModel, width : Double) -> @core.View[Msg] {
  let rows : Array[@core.View[Msg]] = []
  for command in app_commands(model) {
    let keys = match command.shortcut {
      Some(spec) => spec.display()
      None => "—"
    }
    rows.push(
      @views.row(
        [
          @views.text(
            command_display_label(command, model.settings.language),
            role=Body,
            width=180.0,
            height=20.0,
            align=TextStart,
          )
          .font(ui_font(12.0))
          .foreground(ui_text()),
          @views.spacer(min_length=8.0, weight=1.0),
          @views.text(
            command_display_group(command, model.settings.language),
            role=Caption,
            width=80.0,
            height=20.0,
            align=TextEnd,
          )
          .font(ui_font(11.0))
          .foreground(ui_faint()),
          @views.text(
            keys,
            role=Caption,
            width=88.0,
            height=20.0,
            align=TextEnd,
          )
          .font(mono_font(11.0))
          .foreground(ui_muted()),
        ],
        spacing=8.0,
        align=Center,
        justify=@style.Start,
      ),
    )
  }
  @views.scroll_view(
    @views.column(rows, spacing=2.0, justify=@style.Start).frame(width~),
    width~,
    height=300.0,
  )
}

///|
fn settings_workspace(model : AppModel, width : Double) -> @core.View[Msg] {
  let ignore_text = ignore_patterns_to_text(model.workspace_config.ignore)
  let ignore_row = @views.column(
    [
      @views.text(
        trm(model, "忽略规则", "Ignore rules"),
        role=Body,
        width~,
        height=20.0,
        align=TextStart,
      )
      .font(ui_font(13.0))
      .foreground(ui_text()),
      @views.text(
        trm(
          model, "每行一个 glob，写入 .mospace/workspace.json，重新扫描工作空间时生效。",
          "One glob per line, saved to .mospace/workspace.json and applied on the next workspace rescan.",
        ),
        role=Caption,
        width~,
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(11.0))
      .foreground(ui_muted()),
      @views.text_area(
        ignore_text,
        on_input=value => WorkspaceIgnoreChanged(value),
        placeholder="target/\n*.log",
        lines=5,
        width~,
        line_height=18.0,
      ),
    ],
    spacing=4.0,
    justify=@style.Start,
  )
  let follow_row = settings_row(
    trm(model, "跟随符号链接", "Follow symbolic links"),
    trm(
      model, "关闭时目录扫描跳过符号链接，避免循环与越界。",
      "When off, directory scans skip symbolic links to avoid cycles and escapes.",
    ),
    @views.checkbox(
      trm(model, "跟随符号链接", "Follow symbolic links"),
      checked=model.workspace_config.follow_symlinks,
      on_change=flag => WorkspaceFollowSymlinksChanged(flag),
      height=24.0,
    ),
    width,
    control_width=180.0,
  )
  let path_row = settings_row(
    trm(model, "工作空间配置", "Workspace config"),
    ".mospace/workspace.json · " +
    trm(model, "版本 ", "version ") +
    model.workspace_config.version.to_string(),
    @views.button(
      trm(model, "保存规则", "Save Rules"),
      on_click=WorkspaceConfigSaveRequested,
      variant=Primary,
      width=88.0,
      height=26.0,
    ),
    width,
  )
  @views.column(
    [
      section_label(trm(model, "作用域", "Scope")),
      ignore_row,
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      follow_row,
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      path_row,
    ],
    spacing=10.0,
    justify=@style.Start,
  ).frame(width~)
}

///|
fn settings_about(model : AppModel, width : Double) -> @core.View[Msg] {
  let root_row = settings_row(
    trm(model, "工作空间目录", "Workspace folder"),
    model.root,
    @views.button(
      trm(model, "打开文件夹", "Open Folder"),
      on_click=OpenFolderRequested,
      variant=Outline,
      width=104.0,
      height=26.0,
    ),
    width,
    control_width=104.0,
  )
  let settings_row_value = settings_row(
    trm(model, "设置存储", "Settings storage"),
    app_settings_key() +
    trm(
      model, "（平台设置，不含密钥与笔记内容）", " (platform settings; no keys or note content)",
    ),
    @views.text(
      model.settings.version.to_string(),
      role=Caption,
      width=64.0,
      height=22.0,
      align=TextEnd,
    )
    .font(ui_font(11.0))
    .foreground(ui_muted()),
    width,
  )
  @views.column(
    [
      section_label("MoSpace"),
      @views.text(
        trm(
          model, "本地知识工作台 · MoonBit + MoUI", "Local knowledge workspace · MoonBit + MoUI",
        ),
        role=Body,
        width~,
        height=22.0,
        align=TextStart,
      )
      .font(ui_font(13.0))
      .foreground(ui_text()),
      @views.text(
        trm(
          model, "笔记、代码阅读、双向链接、AI 助手、终端与远程浏览共用一套工作空间。",
          "Notes, code reading, backlinks, the AI assistant, terminals and remote browsing share one workspace.",
        ),
        role=Caption,
        width~,
        height=34.0,
        align=TextStart,
        wrap=true,
      )
      .font(ui_font(11.0))
      .foreground(ui_muted()),
      @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
      root_row,
      settings_row_value,
    ],
    spacing=10.0,
    justify=@style.Start,
  ).frame(width~)
}

///|
fn settings_content(model : AppModel, width : Double) -> @core.View[Msg] {
  match model.settings_section {
    GeneralSettings => settings_general(model, width)
    AppearanceSettings => settings_appearance(model, width)
    ReadingSettings => settings_reading(model, width)
    TerminalSettings => settings_terminal(model, width)
    RemoteSettings => settings_remote(model, width)
    AiSettings => settings_ai(model, width)
    ShortcutSettings => settings_shortcuts(model, width)
    WorkspaceSettings => settings_workspace(model, width)
    AboutSettings => settings_about(model, width)
  }
}

///|
/// The settings page. One rail, one section at a time: values save on change,
/// so there is no apply/cancel step to get wrong. It is a modal dialog because
/// every control here changes application state that the workspace behind it
/// reads back immediately.
pub fn settings_view(model : AppModel) -> @core.View[Msg] {
  let sheet_width = 880.0
  let sheet_height = 600.0
  let sheet_padding = 20.0
  // The sheet body is exactly the padded inner width. Deriving the content
  // column from the real rail width, row gaps and divider width keeps the
  // scroll viewport flush with the body's trailing edge, so its scroll
  // indicator is drawn inside the dialog instead of past the padding.
  let body_width = sheet_width - sheet_padding * 2.0
  let body_gap = 16.0
  let rail_width = 148.0
  let body_divider_width = 1.0
  // The scroll indicator is painted over the viewport's trailing edge, so
  // controls stop short of it by a gutter while the viewport itself still
  // ends at the body's edge. That keeps the indicator inside the dialog and
  // clear of right-aligned controls.
  let scroll_gutter = 10.0
  let content_width = (body_width -
  rail_width -
  body_gap * 2.0 -
  body_divider_width -
  scroll_gutter).max(320.0)
  let scroll_width = content_width + scroll_gutter
  let header = @views.row(
    [
      @views.text(
        trm(model, "设置", "Settings"),
        role=Body,
        width=120.0,
        height=28.0,
        align=TextStart,
      )
      .font(ui_font(18.0))
      .foreground(ui_text()),
      @views.spacer(min_length=8.0, weight=1.0),
      @views.button(
        trm(model, "完成", "Done"),
        on_click=SettingsClose,
        variant=Primary,
        width=72.0,
        height=28.0,
      ),
    ],
    spacing=8.0,
    align=Center,
    justify=@style.Start,
  ).frame(width=body_width, height=32.0)
  let body = @views.row(
    [
      settings_rail(model, sheet_height - 150.0),
      @views.divider(axis=Vertical, color=ui_border_soft(), inset=0.0),
      @views.scroll_view(
        @views.column(
          [
            @views.text(
              model.settings_section.display_label(model.settings.language),
              role=Body,
              width=content_width,
              height=26.0,
              align=TextStart,
            )
            .font(ui_font(15.0))
            .foreground(ui_text()),
            settings_content(model, content_width),
          ],
          spacing=12.0,
          justify=@style.Start,
        ).frame(width=content_width),
        width=scroll_width,
        height=sheet_height - 150.0,
        shows_indicator=true,
      ).key("settings-scroll-" + model.settings_section.label()),
    ],
    spacing=body_gap,
    align=@style.Start,
    justify=@style.Start,
  ).frame(width=body_width, height=sheet_height - 150.0)
  // One close action is enough: the header's primary button. The footer keeps
  // the persistence note as a quiet status line instead of repeating the
  // dismissal as a second, equally prominent control.
  let footer = @views.text(
      trm(
        model, "设置保存到平台设置存储，立即生效。", "Settings are saved to platform settings and applied immediately.",
      ),
      role=Caption,
      width=body_width,
      height=18.0,
      align=TextStart,
    )
    .font(ui_font(11.0))
    .foreground(ui_faint())
    .frame(width=body_width, height=26.0)
  @views.container(
    @views.column(
      [
        header,
        @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
        body,
        @views.divider(axis=Horizontal, color=ui_border_soft(), inset=0.0),
        footer,
      ],
      spacing=12.0,
      justify=@style.Start,
    ),
    width=sheet_width,
    height=sheet_height,
    background=ui_surface(),
    corner_radius=12.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
    padding=sheet_padding,
  ).accessibility_label(trm(model, "设置", "Settings"))
}
