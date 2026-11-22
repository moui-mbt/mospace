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
) -> Array[@services.ApplicationMenu] {
  let edit_items : Array[@services.ApplicationMenuItem] = [
    native_edit_item("撤销", @views.CommandIntent::Undo, "z"),
    native_edit_item("重做", @views.CommandIntent::Redo, "z", shift=true),
    @services.MenuSeparator,
    native_edit_item("剪切", @views.CommandIntent::Cut, "x"),
    native_edit_item("复制", @views.CommandIntent::Copy, "c"),
    native_edit_item("粘贴", @views.CommandIntent::Paste, "v"),
    @services.MenuSeparator,
    native_edit_item("全选", @views.CommandIntent::SelectAll, "a"),
  ]
  let file_items : Array[@services.ApplicationMenuItem] = [
    app_menu_item(
      "新建笔记",
      "文件",
      primary_shortcut("n"),
      primary_modifier,
    ),
    app_menu_item(
      "打开工作空间目录",
      "文件",
      primary_shortcut("o"),
      primary_modifier,
    ),
    app_menu_item(
      "导入文件…",
      "文件",
      primary_shortcut("i"),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      "保存当前文件",
      "文件",
      primary_shortcut("s"),
      primary_modifier,
    ),
    app_menu_item(
      "关闭当前标签",
      "文件",
      primary_shortcut("w"),
      primary_modifier,
    ),
    app_menu_item(
      "重新打开关闭的标签",
      "文件",
      primary_shortcut("t", shift=true),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      "刷新工作空间",
      "文件",
      primary_shortcut("r"),
      primary_modifier,
    ),
  ]
  let view_items : Array[@services.ApplicationMenuItem] = [
    app_menu_item(
      "命令面板",
      "导航",
      primary_shortcut("p", shift=true),
      primary_modifier,
    ),
    app_menu_item(
      "快速打开文件",
      "导航",
      primary_shortcut("p"),
      primary_modifier,
    ),
    app_menu_item(
      "搜索工作空间",
      "导航",
      primary_shortcut("f", shift=true),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      "显示 / 隐藏文件栏",
      "视图",
      primary_shortcut("b"),
      primary_modifier,
    ),
    app_menu_item(
      "显示 / 隐藏检查器",
      "视图",
      primary_alt_shortcut("i"),
      primary_modifier,
    ),
    app_menu_item(
      "终端面板",
      "视图",
      primary_shortcut("j"),
      primary_modifier,
    ),
    app_menu_item(
      "新建终端分区",
      "视图",
      primary_shortcut("j", shift=true),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      "切换源码 / 预览",
      "视图",
      primary_shortcut("/"),
      primary_modifier,
    ),
    app_menu_item(
      "切换阅读模式",
      "视图",
      primary_shortcut("r", shift=true),
      primary_modifier,
    ),
    app_menu_item(
      "切换代码编辑 / 预览",
      "视图",
      primary_shortcut("e"),
      primary_modifier,
    ),
    app_menu_item(
      "专注模式",
      "视图",
      primary_shortcut("d", shift=true),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      "向右拆分当前分区",
      "视图",
      primary_shortcut("\\"),
      primary_modifier,
    ),
    app_menu_item(
      "向左拆分当前分区",
      "视图",
      primary_alt_shortcut("ArrowLeft"),
      primary_modifier,
    ),
    app_menu_item(
      "向下拆分当前分区",
      "视图",
      primary_shortcut("ArrowDown", shift=true),
      primary_modifier,
    ),
    app_menu_item(
      "向上拆分当前分区",
      "视图",
      primary_alt_shortcut("ArrowUp"),
      primary_modifier,
    ),
    app_menu_item(
      "布局预设…",
      "视图",
      primary_shortcut("l", shift=true),
      primary_modifier,
    ),
    app_menu_item(
      "最大化分区",
      "视图",
      primary_shortcut("m", shift=true),
      primary_modifier,
    ),
  ]
  let window_items : Array[@services.ApplicationMenuItem] = [
    app_menu_item(
      "下一个标签",
      "导航",
      control_shortcut("Tab"),
      primary_modifier,
    ),
    app_menu_item(
      "上一个标签",
      "导航",
      control_shortcut("Tab", shift=true),
      primary_modifier,
    ),
    @services.MenuSeparator,
    app_menu_item(
      "聚焦下一个分区",
      "视图",
      primary_alt_shortcut("]"),
      primary_modifier,
    ),
    app_menu_item(
      "聚焦上一个分区",
      "视图",
      primary_alt_shortcut("["),
      primary_modifier,
    ),
  ]
  let application_items : Array[@services.ApplicationMenuItem] = [
    // Preference lives in the app menu, where macOS users look for it.
    app_menu_item("设置", "视图", primary_shortcut(","), primary_modifier),
  ]
  [
    @services.ApplicationMenu::application(items=application_items),
    @services.ApplicationMenu::new(title="文件", items=file_items),
    @services.ApplicationMenu::new(title="编辑", items=edit_items),
    @services.ApplicationMenu::new(title="视图", items=view_items),
    @services.ApplicationMenu::new(title="窗口", items=window_items),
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
