///|
/// Tabs the strip folded away this frame. `tab_bounds` is recorded by the strip
/// while it lays out, so the picker reports exactly what the pane abandoned
/// instead of guessing from the pane width.
fn tab_strip_visible_paths(
  model : AppModel,
  group_index : Int32,
) -> Array[String] {
  let paths : Array[String] = []
  for bounds in model.tab_bounds {
    if bounds.group == group_index {
      paths.push(bounds.path)
    }
  }
  paths
}

///|
/// One row of the hidden-tab picker: the same vocabulary as a strip tab —
/// icon, name, pinned/dirty marker — plus its own close affordance, so a tab
/// pushed out by a narrow pane is still closable without first activating it.
fn tab_overflow_row(
  model : AppModel,
  group_index : Int32,
  tab : @workbench.Tab,
  active : Bool,
) -> @core.View[Msg] {
  let path = tab.path
  let name = @domain.file_name(path) catch { _ => path }
  let width = 248.0
  let key = "tab-overflow:" + path
  let hovered = model.hover_key == key
  let dirty = match model.store.get(path) {
    Some(doc) => doc.is_dirty()
    None => false
  }
  let marker_width = (if tab.pinned { 11.0 } else { 0.0 }) +
    (if dirty { 8.0 } else { 0.0 })
  let name_width = (width - 30.0 - 20.0 - marker_width).max(40.0)
  let markers : Array[@core.View[Msg]] = []
  if tab.pinned {
    markers.push(
      @views.container(
        app_icon(
          "map-pin",
          10.0,
          ui_warning(),
          trm(model, "已固定", "Pinned"),
        ),
        width=11.0,
        height=20.0,
        background=ui_transparent(),
        padding=0.0,
      ),
    )
  }
  if dirty {
    markers.push(
      @views.container(
        status_dot(6.0, ui_danger()),
        width=8.0,
        height=20.0,
        background=ui_transparent(),
        padding=0.0,
      ),
    )
  }
  let content = @views.row(
    [
      @views.container(
        app_icon(
          path_icon(path),
          12.0,
          if active {
            ui_accent()
          } else {
            ui_faint()
          },
          name,
        ),
        width=16.0,
        height=20.0,
        background=ui_transparent(),
        padding=0.0,
      ),
      @views.text(
        fit_text(name, fit_budget(name_width, 11.5), clean=false),
        role=Caption,
        width=name_width,
        height=20.0,
        align=TextStart,
      )
      .font(ui_font(11.5))
      .foreground(if active { ui_text() } else { ui_muted() }),
      @views.spacer(min_length=0.0, weight=1.0),
      @views.row(markers, spacing=2.0, align=Center).frame(
        width=marker_width,
        height=20.0,
      ),
      action_control(
        @views.container(
          app_icon(
            "x",
            10.0,
            if active {
              ui_muted()
            } else {
              ui_faint()
            },
            trm(model, "关闭 ", "Close ") + name,
          ),
          width=14.0,
          height=20.0,
          background=ui_transparent(),
          padding=0.0,
        ),
        CloseTabRequested(path),
        trm(model, "关闭 ", "Close ") + name,
        key="tab-overflow-close:" + path,
        radius=4.0,
      ),
    ],
    spacing=4.0,
    align=Center,
  )
  let base = @views.container(
    @views.padding_xy(content, horizontal=6.0, vertical=4.0),
    width~,
    height=30.0,
    background=if active {
      ui_accent_soft()
    } else if hovered {
      ui_hover()
    } else {
      ui_transparent()
    },
    corner_radius=5.0,
    padding=0.0,
  )
  // The row itself is the Tab stop — like a strip tab, not `action_control`:
  // the close affordance is a sibling control inside the row and must keep its
  // own semantics node, otherwise the picker would announce a tab without its
  // close action.
  let view = base
    .on_tap_with_frame((_, _) => ActivateTabInGroup(group_index, path))
    .semantics_role(@core.SemanticsRole::Tab)
    .semantics_selected(selected=active)
    .accessibility_label(
      name +
      (if tab.pinned { trm(model, "，已固定", ", pinned") } else { "" }) +
      (if dirty {
        trm(model, "，有未保存修改", ", has unsaved changes")
      } else {
        ""
      }),
    )
    .on_hover(inside => RowHover(key, inside))
  focus_frame(view, ActivateTabInGroup(group_index, path), key~, radius=5.0).cursor(
    @core.CursorStyle::Icon(@core.CursorIcon::CursorPointer),
  )
}

///|
/// The hidden-tab picker. It lists every tab outside the strip's visible
/// window, ordered like the strip, so the page arrows stay a quick step and the
/// picker is the direct route to anything far off screen.
fn tab_overflow_view(model : AppModel) -> @core.View[Msg] {
  let width = 264.0
  let language = model.settings.language
  let rows : Array[@core.View[Msg]] = []
  let mut hidden_count = 0
  let group_valid = model.tab_overflow_group >= 0 &&
    model.tab_overflow_group < model.layout.groups.length()
  if group_valid {
    let group_index = model.tab_overflow_group
    let group = model.layout.groups[group_index]
    let visible = tab_strip_visible_paths(model, group_index)
    let active = group.active.max(0).min(group.tabs.length() - 1)
    let active_path = if active >= 0 && active < group.tabs.length() {
      group.tabs[active].path
    } else {
      ""
    }
    for tab in group.tabs {
      if !path_in_list(visible, tab.path) {
        rows.push(
          tab_overflow_row(model, group_index, tab, tab.path == active_path),
        )
        hidden_count = hidden_count + 1
      }
    }
  }
  if hidden_count == 0 {
    rows.push(
      @views.padding(
        @views.text(
          trm(
            model, "所有标签都已显示在标签栏中。", "All tabs are already visible in the strip.",
          ),
          role=Caption,
          width=(width - 32.0).max(120.0),
          height=20.0,
        )
        .font(ui_font(11.0))
        .foreground(ui_faint()),
        8.0,
      ),
    )
  }
  let header = @views.row(
    [
      @views.text(
        trm(model, "更多标签", "More tabs"),
        role=Caption,
        width=(width - 86.0).max(96.0),
        height=18.0,
        align=TextStart,
      )
      .font(ui_font(11.0))
      .foreground(ui_muted()),
      @views.spacer(min_length=0.0, weight=1.0),
      @views.text(
        hidden_count.to_string() + tr(language, " 个隐藏", " hidden"),
        role=Caption,
        width=60.0,
        height=18.0,
        align=TextEnd,
      )
      .font(ui_font(10.5))
      .foreground(ui_faint()),
    ],
    spacing=6.0,
    align=Center,
  ).frame(width=(width - 16.0).max(120.0), height=22.0)
  let list_height = (rows.length().to_double() * 30.0).min(300.0)
  let body = @views.scroll_view(
    @views.column(rows, spacing=1.0, justify=@style.Start),
    width=(width - 16.0).max(120.0),
    height=list_height.max(30.0),
    shows_indicator=rows.length() > 10,
  )
  @views.container(
    @views.column([header, body], spacing=4.0, justify=@style.Start),
    width~,
    background=ui_surface(),
    corner_radius=9.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
    padding=8.0,
  ).accessibility_label(trm(model, "隐藏的标签", "Hidden tabs"))
}
