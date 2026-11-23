///|
/// The native macOS menu bar. AppKit installs the bar after launch completion,
/// so `cmd/macos` hands this table to the backend's `on_ready` hook.
///
/// Every app item duplicates the ActionCommand the runtime shortcut table
/// registers (same label, group, shortcut and modifiers): menu clicks dispatch
/// by whole-struct equality, so a drifted label would make the item a no-op.
/// `application_menu_test.mbt` keeps the two tables in sync.
pub fn application_menus(
  primary_modifier~ : PrimaryModifier = Control,
  language~ : @domain.Language = @domain.Zh,
) -> Array[@services.ApplicationMenu] {
  let edit_items : Array[@services.ApplicationMenuItem] = [
    native_edit_item(
      tr(language, "撤销", "Undo"),
      @views.CommandIntent::Undo,
      "z",
    ),
    native_edit_item(
      tr(language, "重做", "Redo"),
      @views.CommandIntent::Redo,
      "z",
      shift=true,
    ),
    @services.MenuSeparator,
    native_edit_item(
      tr(language, "剪切", "Cut"),
      @views.CommandIntent::Cut,
      "x",
    ),
    native_edit_item(
      tr(language, "复制", "Copy"),
      @views.CommandIntent::Copy,
      "c",
    ),
    native_edit_item(
      tr(language, "粘贴", "Paste"),
      @views.CommandIntent::Paste,
      "v",
    ),
    @services.MenuSeparator,
    native_edit_item(
      tr(language, "全选", "Select All"),
      @views.CommandIntent::SelectAll,
      "a",
    ),
  ]
  let file_items : Array[@services.ApplicationMenuItem] = [
    app_menu_item(
      tr(language, "新建笔记", "New Note"),
      tr(language, "文件", "File"),
      primary_shortcut("n"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "新建窗口", "New Window"),
      tr(language, "文件", "File"),
      primary_shortcut("n", shift=true),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "打开工作空间目录", "Open Workspace Folder"),
      tr(language, "文件", "File"),
      primary_shortcut("o"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "导入文件…", "Import Files…"),
      tr(language, "文件", "File"),
      primary_shortcut("i"),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      tr(language, "保存当前文件", "Save Current File"),
      tr(language, "文件", "File"),
      primary_shortcut("s"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "关闭当前标签", "Close Current Tab"),
      tr(language, "文件", "File"),
      primary_shortcut("w"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "关闭窗口", "Close Window"),
      tr(language, "文件", "File"),
      primary_shortcut("w", shift=true),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "重新打开关闭的标签", "Reopen Closed Tab"),
      tr(language, "文件", "File"),
      primary_shortcut("t", shift=true),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      tr(language, "刷新工作空间", "Refresh Workspace"),
      tr(language, "文件", "File"),
      primary_shortcut("r"),
      primary_modifier,
    ),
  ]
  let view_items : Array[@services.ApplicationMenuItem] = [
    app_menu_item(
      tr(language, "命令面板", "Command Palette"),
      tr(language, "导航", "Navigation"),
      primary_shortcut("p", shift=true),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "快速打开文件", "Quick Open"),
      tr(language, "导航", "Navigation"),
      primary_shortcut("p"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "搜索工作空间", "Search Workspace"),
      tr(language, "导航", "Navigation"),
      primary_shortcut("f", shift=true),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      tr(language, "显示 / 隐藏文件栏", "Show / Hide File Sidebar"),
      tr(language, "视图", "View"),
      primary_shortcut("b"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "显示 / 隐藏检查器", "Show / Hide Inspector"),
      tr(language, "视图", "View"),
      primary_alt_shortcut("i"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "终端面板", "Terminal Panel"),
      tr(language, "视图", "View"),
      primary_shortcut("j"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "新建终端分区", "New Terminal Pane"),
      tr(language, "视图", "View"),
      primary_shortcut("j", shift=true),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      tr(language, "切换源码 / 预览", "Toggle Source / Preview"),
      tr(language, "视图", "View"),
      primary_shortcut("/"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "切换阅读模式", "Toggle Reading Mode"),
      tr(language, "视图", "View"),
      primary_shortcut("r", shift=true),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "切换代码编辑 / 预览", "Toggle Code Edit / Preview"),
      tr(language, "视图", "View"),
      primary_shortcut("e"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "专注模式", "Focus Mode"),
      tr(language, "视图", "View"),
      primary_shortcut("d", shift=true),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      tr(language, "向右拆分当前分区", "Split Current Pane Right"),
      tr(language, "视图", "View"),
      primary_shortcut("\\"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "向左拆分当前分区", "Split Current Pane Left"),
      tr(language, "视图", "View"),
      primary_alt_shortcut("ArrowLeft"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "向下拆分当前分区", "Split Current Pane Down"),
      tr(language, "视图", "View"),
      primary_shortcut("ArrowDown", shift=true),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "向上拆分当前分区", "Split Current Pane Up"),
      tr(language, "视图", "View"),
      primary_alt_shortcut("ArrowUp"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "布局预设…", "Layout Presets…"),
      tr(language, "视图", "View"),
      primary_shortcut("l", shift=true),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "最大化分区", "Maximize Pane"),
      tr(language, "视图", "View"),
      primary_shortcut("m", shift=true),
      primary_modifier,
    ),
  ]
  let window_items : Array[@services.ApplicationMenuItem] = [
    app_menu_item(
      tr(language, "下一个标签", "Next Tab"),
      tr(language, "导航", "Navigation"),
      control_shortcut("Tab"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "上一个标签", "Previous Tab"),
      tr(language, "导航", "Navigation"),
      control_shortcut("Tab", shift=true),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      tr(language, "聚焦下一个分区", "Focus Next Pane"),
      tr(language, "视图", "View"),
      primary_alt_shortcut("]"),
      primary_modifier,
    ),
    app_menu_item(
      tr(language, "聚焦上一个分区", "Focus Previous Pane"),
      tr(language, "视图", "View"),
      primary_alt_shortcut("["),
      primary_modifier,
    ),
  ]
  let application_items : Array[@services.ApplicationMenuItem] = [
    // Preference lives in the app menu, where macOS users look for it.
    app_menu_item(
      tr(language, "设置", "Settings"),
      tr(language, "视图", "View"),
      primary_shortcut(","),
      primary_modifier,
    ),
  ]
  [
    @services.ApplicationMenu::application(items=application_items),
    @services.ApplicationMenu::new(
      title=tr(language, "文件", "File"),
      items=file_items,
    ),
    @services.ApplicationMenu::new(
      title=tr(language, "编辑", "Edit"),
      items=edit_items,
    ),
    @services.ApplicationMenu::new(
      title=tr(language, "视图", "View"),
      items=view_items,
    ),
    @services.ApplicationMenu::new(
      title=tr(language, "窗口", "Window"),
      items=window_items,
    ),
  ]
}

///|
/// One app-catalog item as a native menu entry. The shape matches
/// `app_action_command` exactly so `runtime.dispatch_action_command` can match
/// it against the registered shortcut.
fn app_menu_item(
  label : String,
  group : String,
  shortcut : ShortcutSpec,
  primary_modifier : PrimaryModifier,
) -> @services.ApplicationMenuItem {
  let (meta, control, shift, alt) = shortcut_accelerator(
    shortcut,
    primary_modifier~,
  )
  @services.MenuCommand(
    @views.ActionCommand::new(
      intent=@views.CommandIntent::Activate,
      label~,
      shortcut=Some(
        @views.KeyboardShortcut::new(
          key=shortcut.key,
          modifiers=@views.KeyModifiers::new(shift~, control~, alt~, meta~),
        ),
      ),
      group~,
      context_menu=false,
    ),
  )
}

///|
/// Standard Edit items are not part of the app shortcut catalog: the runtime
/// routes them to focused text fields or the native first responder. A focused
/// terminal registers the same ActionCommand so the menu's Copy/Paste click can
/// fall through to the terminal selection or clipboard.
fn native_edit_action(
  intent : @views.CommandIntent,
  label : String,
  key : String,
  shift~ : Bool = false,
) -> @views.ActionCommand {
  @views.ActionCommand::new(
    intent~,
    label~,
    shortcut=Some(
      @views.KeyboardShortcut::new(
        key~,
        modifiers=@views.KeyModifiers::new(shift~, meta=true),
      ),
    ),
    group="编辑",
    context_menu=false,
  )
}

///|
fn native_edit_item(
  label : String,
  intent : @views.CommandIntent,
  key : String,
  shift~ : Bool = false,
) -> @services.ApplicationMenuItem {
  @services.MenuCommand(native_edit_action(intent, label, key, shift~))
}
