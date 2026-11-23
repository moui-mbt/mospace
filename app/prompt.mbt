///|
/// The prompt's heading. One dialog serves the create and rename actions, so the title
/// is the only place that names which action is running.
fn prompt_title(model : AppModel) -> String {
  match model.prompt_kind {
    NewFile => trm(model, "新建文件", "New file")
    NewFolder => trm(model, "新建文件夹", "New folder")
    RenamePath => trm(model, "重命名", "Rename")
  }
}

///|
fn prompt_hint(model : AppModel) -> String {
  let folder = if model.prompt_target == "" { "/" } else { model.prompt_target }
  match model.prompt_kind {
    NewFile =>
      trm(model, "在 ", "Create in ") +
      folder +
      trm(model, " 下创建，输入文件名。", " — enter a file name.")
    NewFolder =>
      trm(model, "在 ", "Create in ") +
      folder +
      trm(
        model, " 下创建，输入文件夹名。", " — enter a folder name.",
      )
    RenamePath =>
      trm(
        model, "输入新名称；重命名会同步更新引用它的笔记。",
        "Enter a new name; references in other notes are updated.",
      )
  }
}

///|
fn prompt_confirm_label(model : AppModel) -> String {
  match model.prompt_kind {
    NewFile => trm(model, "创建", "Create")
    NewFolder => trm(model, "创建", "Create")
    RenamePath => trm(model, "重命名", "Rename")
  }
}

///|
/// Default name offered by a create prompt. The field starts empty (the text
/// control cannot pre-select a value), so the default is both the placeholder
/// and what an empty submit creates.
fn prompt_default_name(kind : PromptKind) -> String {
  match kind {
    NewFile => "untitled.md"
    NewFolder => "untitled-folder"
    RenamePath => ""
  }
}

///|
fn prompt_placeholder(model : AppModel) -> String {
  match model.prompt_kind {
    RenamePath => prompt_field_label(model)
    _ => prompt_default_name(model.prompt_kind)
  }
}

///|
fn prompt_field_label(model : AppModel) -> String {
  match model.prompt_kind {
    NewFile => trm(model, "新文件名", "New file name")
    NewFolder => trm(model, "新文件夹名", "New folder name")
    RenamePath => trm(model, "新名称", "New name")
  }
}

///|
fn prompt_view(model : AppModel) -> @core.View[Msg] {
  let title = prompt_title(model)
  let error_row : @core.View[Msg] = if model.prompt_error == "" {
    @views.empty()
  } else {
    @views.text(
      model.prompt_error,
      role=Caption,
      width=448.0,
      height=18.0,
      align=TextStart,
    )
    .font(ui_font(11.0))
    .foreground(ui_danger())
  }
  @views.container(
    @views.column(
      [
        @views.text(
          title,
          role=Title,
          width=448.0,
          height=26.0,
          align=TextStart,
        )
        .font(ui_font(16.0))
        .foreground(ui_text()),
        @views.text(
          prompt_hint(model),
          role=Caption,
          width=448.0,
          height=18.0,
          align=TextStart,
        )
        .font(ui_font(11.0))
        .foreground(ui_muted()),
        @views.text_field(
          model.prompt_value,
          on_input=value => PromptChanged(value),
          on_submit=Some(PromptAccept),
          placeholder=prompt_placeholder(model),
          style=palette_text_style(),
          width=436.0,
          height=32.0,
        ).accessibility_label(prompt_field_label(model)),
        error_row,
        @views.row(
          [
            @views.spacer(min_length=0.0, weight=1.0),
            @views.button(
              trm(model, "取消", "Cancel"),
              on_click=PromptClose,
              variant=Outline,
              width=84.0,
              height=28.0,
            ),
            @views.button(
              prompt_confirm_label(model),
              on_click=PromptAccept,
              variant=Primary,
              width=96.0,
              height=28.0,
            ),
          ],
          spacing=6.0,
          align=Center,
        ),
      ],
      spacing=8.0,
      justify=@style.Start,
    ),
    width=480.0,
    background=ui_surface(),
    corner_radius=9.0,
    border=Some(
      @core.BorderStyle::new(brush=@core.Brush::solid(ui_border()), width=1.0),
    ),
    padding=16.0,
  ).accessibility_label(title)
}
