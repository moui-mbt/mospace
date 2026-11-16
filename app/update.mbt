///|
pub(all) enum Msg {
  OpenFolderRequested
  FolderPicked(String)
  WorkspaceOpened(String)
  DirLoaded(String, Result[Array[@filesystem.DirectoryEntry], String])
  ToggleDir(String)
  SelectFile(String)
  FileLoaded(String, Result[@filesystem.LoadedFile, String])
  DraftChanged(String, String)
  SaveRequested(String)
  FileSaved(String, Result[@filesystem.SaveResult, String])
  CloseTabRequested(String)
  SplitRequested
  CloseSplitRequested
  SearchChanged(String)
  QuickOpenChanged(String)
  AiQuestionChanged(String)
  AiAsk
  AiFinished(UInt64, Result[String, String])
  AiCancel
  AiInsertRequested
  ClipboardWriteRequested(String)
  ClipboardWritten(Result[Unit, String])
  NewNoteRequested
  NewNoteSaved(Result[@filesystem.SaveResult, String])
  RefreshRequested
  StatusMessage(String)
  ActivateTab(String)
  CodeScrolled(Double)
  ToggleSourceMode
  ToggleAiPanel
  ProviderEndpointChanged(String)
  ProviderModelChanged(String)
  ProviderKeyChanged(String)
  RenameChanged(String)
  RenameApplyRequested
  RenameApplied(Result[String, String])
  TrashRequested
  TrashDone(Result[String, String])
  LayoutLoaded(String?)
  LayoutSaved
  CodeFindChanged(String)
  CodeFindNext
  CodeLineClicked(Int32)
  CodeCopySelectionRequested
  CodeExplainRequested
  NoteSelectionChanged(Int32, Int32)
  AiOrganizeRequested
  AiSuggestLinksRequested
  AiReplaceSelectionRequested
  NoteTransaction(String, @moui_richtext.MarkdownEditTransaction)
  NoteFindChanged(String)
  NoteFindNext
  NoteFindPrev
  UndoRequested
  RedoRequested
}

///|
fn enqueue(model : AppModel, job : Job) -> Unit {
  let queued = model.queue.try_put(job) catch { _ => false }
  if !queued {
    model.set_status("后台任务队列不可用，请稍后重试。", true)
  }
}

///|
fn note_view(path : String) -> @workbench.DocumentView {
  let kind = @domain.classify_path(path)
  if kind is @domain.Markdown {
    @workbench.NoteEdit
  } else if kind is @domain.Code {
    @workbench.CodeView
  } else if kind is @domain.Image {
    @workbench.ImageView
  } else {
    @workbench.Unsupported
  }
}

///|
fn list_dir_effect(model : AppModel, path : String) -> @moui.Effect[Msg] {
  @moui.Effect::task(key="dir:" + path, start=emit => {
    let result = Ok(
      @filesystem.list_directory_sync(
        model.root,
        path,
        @domain.WorkspaceConfig::default(),
        false,
      ),
    ) catch {
      err => Err(err.to_string())
    }
    emit(DirLoaded(path, result))
    None
  })
}

///|
fn load_file_effect(model : AppModel, path : String) -> @moui.Effect[Msg] {
  @moui.Effect::task(key="file:" + path, start=emit => {
    let result = Ok(@filesystem.load_text_file_sync(model.root, path)) catch {
      err => Err(err.to_string())
    }
    emit(FileLoaded(path, result))
    None
  })
}

///|
fn save_file_effect(model : AppModel, path : String) -> @moui.Effect[Msg] {
  @moui.Effect::task(key="save:" + path, start=emit => {
    match model.store.get(path) {
      Some(doc) => {
        let result = Ok(
          @filesystem.write_text_sync(
            model.root,
            path,
            doc.draft,
            @filesystem.Utf8,
            @filesystem.Lf,
            doc.revision,
          ),
        ) catch {
          err => Err(err.to_string())
        }
        emit(FileSaved(path, result))
      }
      None => ()
    }
    None
  })
}

///|
fn reset_workspace(model : AppModel, root : String) -> Unit {
  model.generation = model.generation + 1
  model.root = root
  model.store = @workbench.DocumentStore::new()
  model.layout = @workbench.LayoutState::default().clamp()
  model.index = @index.SearchIndex::new()
  model.tree_children = Map([])
  model.expanded = []
  model.tree_rows = []
  model.tree_error = ""
  model.search_results = []
  model.quick_results = []
  model.history = @workbench.NavigationHistory::new()
  model.ai = AiPanelState::new()
  model.set_status("正在读取目录：" + root, false)
}

///|
fn index_text(
  model : AppModel,
  path : String,
  text : String,
  revision : @domain.Revision,
) -> Unit {
  if @domain.is_markdown_path(path) {
    model.index.upsert(@index.extract_markdown(path, text, revision))
  } else if @domain.is_textual(@domain.classify_path(path)) {
    model.index.upsert(@index.extract_plain(path, text, revision))
  }
  if model.search_query != "" {
    model.search_results = @index.search(model.index, model.search_query, 100)
  }
}

///|
fn request_ai_completion(
  model : AppModel,
  emit : (Msg) -> Unit,
  question : String,
  task : AiTask,
) -> Unit {
  if !model.provider.is_configured() {
    model.ai.busy = false
    model.ai.status = "尚未配置模型 endpoint、模型名或 API key。"
    return
  }
  let path = model.active_path()
  let mut messages : Array[@ai.ChatMessage] = []
  let mut sources : Array[@ai.SourceSnippet] = []
  let mut prompt_status = ""
  match task {
    Ask => {
      let snippets = @ai.collect_sources(model.index, question, 6, 300, 800)
      let bundle = @ai.build_context(snippets, 12_000)
      sources = bundle.included
      messages = [
        @ai.ChatMessage::system(@ai.grounded_system_prompt()),
        @ai.ChatMessage::user(@ai.grounded_user_prompt(question, bundle)),
      ]
    }
    ExplainCode =>
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Code => {
          let start_line = model.code_sel_start.max(1)
          let end_line = if model.code_sel_end >= 0 {
            model.code_sel_end
          } else {
            start_line
          }
          let code = if model.code_sel_start >= 0 {
            code_range_text(doc.draft, start_line, end_line)
          } else {
            doc.draft[:4000].to_owned()
          }
          let snippet : @ai.SourceSnippet = {
            id: "S1",
            path,
            revision: doc.revision,
            from: 0,
            to: code.length(),
            excerpt: code,
            digest: "",
          }
          sources = [snippet]
          messages = [
            @ai.ChatMessage::system(
              "你是代码讲解助手。只解释给定代码的意图、关键流程和风险，不修改或执行代码；不要编造未出现的 API。",
            ),
            @ai.ChatMessage::user(
              "文件：" +
              path +
              "\n行范围：" +
              start_line.to_string() +
              "–" +
              end_line.to_string() +
              "\n\n```\n" +
              code +
              "\n```",
            ),
          ]
        }
        _ => prompt_status = "请先打开并选中一个代码文件。"
      }
    OrganizeNote => {
      let has_selection = model.note_sel_start >= 0 &&
        model.note_sel_end > model.note_sel_start
      if !has_selection {
        prompt_status = "请先在笔记中选择要整理的文本。"
      } else {
        match model.store.get(path) {
          Some(doc) if doc.kind is @domain.Markdown => {
            let chars = doc.draft.to_array()
            let start = model.note_sel_start.min(chars.length())
            let end = model.note_sel_end.min(chars.length())
            let selected = String::from_array(chars[start:end])
            messages = [
              @ai.ChatMessage::system(
                "你是笔记整理助手。把选区整理为更清晰的结构，保留原意和已有链接；只输出可替换选区的 Markdown，不添加未经资料支持的事实。",
              ),
              @ai.ChatMessage::user(
                "当前笔记：" + path + "\n选区：\n" + selected,
              ),
            ]
          }
          _ => prompt_status = "请先打开一篇 Markdown 笔记。"
        }
      }
    }
    SuggestLinks => {
      let candidates : Array[String] = []
      for resource in model.index.resources() {
        if resource != path && candidates.length() < 40 {
          candidates.push(resource)
        }
      }
      let current = match model.store.get(path) {
        Some(doc) => doc.draft[:1200].to_owned()
        None => ""
      }
      messages = [
        @ai.ChatMessage::system(
          "你是知识库关联助手。只从候选路径中建议 1–5 个相关笔记，输出 Markdown 列表，每项写 [[路径|标题]] 和一句理由；不要创建不存在的路径。",
        ),
        @ai.ChatMessage::user(
          "当前笔记：" +
          path +
          "\n内容摘录：\n" +
          current +
          "\n\n候选路径：\n" +
          candidates.join("\n"),
        ),
      ]
    }
  }
  if prompt_status != "" {
    model.ai.busy = false
    model.ai.status = prompt_status
    return
  }
  let request_id = model.ai.request_id + 1
  model.ai.request_id = request_id
  model.ai.sources = sources
  model.ai.busy = true
  model.ai.answer = ""
  model.ai.task = task
  model.ai.status = "正在请求模型…"
  model.ai.session.start(request_id)
  let result = @ai.complete_sync(model.provider, messages, false)
  model.ai.busy = false
  match result {
    Ok(text) => {
      model.ai.answer = text
      let allowed : Array[String] = []
      for snippet in sources {
        allowed.push(snippet.id)
      }
      let report = @ai.validate_citations(text, allowed)
      model.ai.status = if report.unknown.length() > 0 {
        "回答包含未知来源标记：" + report.unknown.join(", ")
      } else if task is Ask {
        "回答完成，可预览后插入笔记。"
      } else if task is ExplainCode {
        "代码解释完成，可插入或替换笔记。"
      } else if task is OrganizeNote {
        "整理完成，可替换选区。"
      } else {
        "关联建议完成。"
      }
      ignore(model.ai.session.complete(request_id, text))
    }
    Err(error) => {
      model.ai.answer = ""
      model.ai.status = error.user_message()
      ignore(model.ai.session.fail(request_id, error.user_message()))
    }
  }
  ignore(emit)
}

///|

///|
fn apply_ai_answer(model : AppModel) -> Unit {
  let path = model.active_path()
  if path == "" {
    model.set_status("请先打开一篇笔记。", true)
    return
  }
  match model.store.get(path) {
    Some(doc) if doc.kind is @domain.Markdown => {
      let base = @domain.content_revision(doc.draft)
      let proposal : @ai.EditProposal = {
        kind: @ai.InsertAtCursor,
        target_path: path,
        base_revision: base,
        from: doc.draft.length(),
        to: doc.draft.length(),
        text: model.ai.answer,
        sources: model.ai.sources,
      }
      match @ai.apply_proposal(doc.draft, base, proposal) {
        @ai.Applied(text~, caret~) => {
          set_note_text(model, path, text, true)
          model.set_status("已插入 AI 回答，可撤销。", false)
          ignore(caret)
        }
        @ai.StaleRevision =>
          model.set_status(
            "文档已变化，请重新生成后再插入。", true,
          )
        @ai.InvalidRange => model.set_status("插入位置无效。", true)
        @ai.NotApplicable =>
          model.set_status("该操作只适用于笔记。", true)
      }
    }
    _ => model.set_status("请先打开一篇 Markdown 笔记。", true)
  }
}

///|
fn layout_effect(
  model : AppModel,
  services : @services.AppServices,
) -> @moui.Effect[Msg] {
  services
  .settings()
  .write(
    "mospace:layout:" + model.root,
    @workbench.layout_to_json_string(model.layout),
  )
  .effect(map=_ => LayoutSaved)
}

///|
fn rebuild_open_documents(model : AppModel) -> Unit {
  model.index = @index.SearchIndex::new()
  for doc in model.store.docs {
    index_text(model, doc.path, doc.draft, doc.revision)
  }
  model.refresh_tree_rows()
}

///|
fn rename_effect(model : AppModel, emit : (Msg) -> Unit) -> Unit {
  let source = model.rename_source
  let target = model.rename_target
  if source == "" || target == "" || source == target {
    model.set_status("请输入有效的源路径和目标路径。", true)
    return
  }
  let plan = @refactor.plan_rename(model.index, source, target)
  enqueue(
    model,
    Rename(
      root=model.root,
      plan~,
      index=model.index,
      operation_id="rename-" + @env.now().to_string(),
      emit~,
    ),
  )
}

///|
fn trash_effect(model : AppModel, emit : (Msg) -> Unit, path : String) -> Unit {
  let result = try {
    ignore(
      @filesystem.move_to_trash_sync(model.root, path, @env.now().to_string()),
    )
    Ok(path)
  } catch {
    err => Err(err.to_string())
  }
  emit(TrashDone(result))
}

///|
fn set_note_text(
  model : AppModel,
  path : String,
  text : String,
  record_history : Bool,
) -> Unit {
  let before = match model.store.get(path) {
    Some(doc) => doc.draft
    None => ""
  }
  ignore(model.store.set_draft(path, text))
  match model.note_sessions.get(path) {
    Some(session) => model.note_sessions[path] = session.replace_source(text)
    None =>
      model.note_sessions[path] = @moui_richtext.MarkdownDocumentSession::new(
        text,
      )
  }
  index_text(model, path, text, @domain.content_revision(text))
  if record_history && before != text {
    let history = match model.histories.get(path) {
      Some(history) => history
      None => {
        let history = @workbench.DocHistory::new()
        model.histories[path] = history
        history
      }
    }
    history.record(before, text, @env.now().reinterpret_as_int64())
  }
}

///|
fn select_note_range(model : AppModel, start : Int32, end : Int32) -> Unit {
  model.note_sel_start = start
  model.note_sel_end = end
}

///|
fn scroll_note_to(model : AppModel, offset : Int32) -> Unit {
  let path = model.active_path()
  match model.note_sessions.get(path) {
    Some(session) => {
      let y = session.source_offset_y(offset)
      model.note_scroll_id = model.note_scroll_id + 1
      model.note_scroll_request = Some(
        @core.ScrollRequest::new(
          id=model.note_scroll_id,
          offset=@core.Point::new(x=0.0, y~),
        ),
      )
    }
    None => ()
  }
}

///|
fn note_find_jump(model : AppModel, index : Int32) -> Unit {
  if model.note_find_offsets.length() == 0 {
    return
  }
  let clamped = index.max(0).min(model.note_find_offsets.length() - 1)
  model.note_find_index = clamped
  let offset = model.note_find_offsets[clamped]
  select_note_range(model, offset, offset + model.note_find.length())
  scroll_note_to(model, offset)
}

///|
pub fn update(
  model : AppModel,
  msg : Msg,
  services : @services.AppServices,
) -> (AppModel, @moui.Effect[Msg]) {
  match msg {
    OpenFolderRequested => {
      let effect = services
        .files()
        .pick_directory(
          options=@services.FileDialogOptions::new(
            title="选择 MoSpace 工作空间目录",
          ),
        )
        .effect(map=result => {
          match result {
            Success(path) => FolderPicked(path)
            Failure(error) =>
              StatusMessage("无法选择目录：" + error.message)
            Cancelled => StatusMessage("已取消选择目录。")
          }
        })
      (model, effect)
    }
    FolderPicked(path) =>
      if path == "" {
        (model, @moui.Effect::none())
      } else {
        reset_workspace(model, path)
        (model, list_dir_effect(model, ""))
      }
    WorkspaceOpened(path) => {
      reset_workspace(model, path)
      (model, list_dir_effect(model, ""))
    }
    DirLoaded(path, result) => {
      match result {
        Ok(entries) => {
          model.tree_children[path] = entries
          model.tree_error = ""
          model.refresh_tree_rows()
          if path == "" {
            model.index_workspace()
          }
          model.set_status("目录已刷新：" + path, false)
        }
        Err(message) => {
          model.tree_error = message
          model.set_status("无法读取目录 " + path + "：" + message, true)
        }
      }
      (model, @moui.Effect::none())
    }
    ToggleDir(path) =>
      if model.expanded.contains(path) {
        model.expanded = model.expanded.filter(item => item != path)
        model.refresh_tree_rows()
        (model, @moui.Effect::none())
      } else {
        model.expanded.push(path)
        model.refresh_tree_rows()
        (model, list_dir_effect(model, path))
      }
    SelectFile(path) => {
      let group = model.layout.groups[model.layout.active_group]
      group.open(path, note_view(path), false)
      model.rename_source = path
      model.rename_target = ""
      model.history.visit({ path, offset: 0, })
      (
        model,
        @moui.Effect::batch([
          load_file_effect(model, path),
          layout_effect(model, services),
        ]),
      )
    }
    FileLoaded(path, result) => {
      match result {
        Ok(loaded) => {
          if model.store.is_open(path) {
            ignore(
              model.store.replace_saved(path, loaded.text, loaded.revision),
            )
          } else {
            ignore(
              model.store.open(
                path,
                loaded.text,
                loaded.revision,
                note_view(path),
              ),
            )
          }
          index_text(model, path, loaded.text, loaded.revision)
          if @domain.is_markdown_path(path) {
            model.note_sessions[path] = @moui_richtext.MarkdownDocumentSession::new(
              loaded.text,
            )
            model.histories[path] = @workbench.DocHistory::new()
            model.note_find = ""
            model.note_find_offsets = []
            model.note_find_index = 0
          }
          model.code_sel_start = -1
          model.code_sel_end = -1
          model.note_sel_start = -1
          model.note_sel_end = -1
          model.set_status("已打开 " + path, false)
        }
        Err(message) =>
          model.set_status("无法打开 " + path + "：" + message, true)
      }
      (model, @moui.Effect::none())
    }
    DraftChanged(path, text) => {
      if model.store.set_draft(path, text) {
        index_text(model, path, text, @domain.content_revision(text))
      }
      (model, @moui.Effect::none())
    }
    SaveRequested(path) => (model, save_file_effect(model, path))
    FileSaved(path, result) => {
      match result {
        Ok(saved) => {
          ignore(model.store.mark_saved(path, saved.revision))
          match model.store.get(path) {
            Some(doc) => index_text(model, path, doc.draft, saved.revision)
            None => ()
          }
          model.set_status(
            if saved.wrote {
              "已保存 " + path
            } else {
              "内容未变化 " + path
            },
            false,
          )
        }
        Err(message) => model.set_status("保存失败：" + message, true)
      }
      (model, @moui.Effect::none())
    }
    CloseTabRequested(path) => {
      match model.store.close(path, false) {
        @workbench.Closed => {
          ignore(model.layout.forget_path(path))
          model.set_status("已关闭 " + path, false)
        }
        @workbench.RefusedDirty =>
          model.set_status("文档有未保存修改，请先保存。", true)
        @workbench.NotFound => model.set_status("文档不存在。", true)
      }
      (model, @moui.Effect::none())
    }
    SplitRequested => {
      model.layout = model.layout.split()
      (model, layout_effect(model, services))
    }
    CloseSplitRequested => {
      model.layout = model.layout.close_split()
      (model, layout_effect(model, services))
    }
    SearchChanged(query) => {
      model.search_query = query
      model.search_results = @index.search(model.index, query, 100)
      model.quick_results = @index.quick_open(model.index, query, [], 30)
      (model, @moui.Effect::none())
    }
    QuickOpenChanged(query) => {
      model.quick_open = query
      model.quick_results = @index.quick_open(model.index, query, [], 30)
      (model, @moui.Effect::none())
    }
    AiQuestionChanged(question) => {
      model.ai.question = question
      (model, @moui.Effect::none())
    }
    AiAsk => {
      let question = model.ai.question
      if question.trim() == "" {
        model.ai.status = "请输入问题。"
        (model, @moui.Effect::none())
      } else {
        let effect = @moui.Effect::task(key="ai:ask", start=emit => {
          request_ai_completion(model, emit, question, Ask)
          None
        })
        (model, effect)
      }
    }
    AiFinished(request_id, result) =>
      if request_id != model.ai.request_id ||
        !model.ai.session.is_current(request_id) {
        (model, @moui.Effect::none())
      } else {
        model.ai.busy = false
        match result {
          Ok(text) => {
            model.ai.answer = text
            let allowed : Array[String] = []
            for snippet in model.ai.sources {
              allowed.push(snippet.id)
            }
            let report = @ai.validate_citations(text, allowed)
            model.ai.status = if report.unknown.length() > 0 {
              "回答包含未知来源标记：" + report.unknown.join(", ")
            } else {
              "回答完成，可预览后插入笔记。"
            }
            ignore(model.ai.session.complete(request_id, text))
          }
          Err(message) => {
            model.ai.answer = ""
            model.ai.status = message
            ignore(model.ai.session.fail(request_id, message))
          }
        }
        (model, @moui.Effect::none())
      }
    AiCancel => {
      model.ai.session.cancel()
      model.ai.busy = false
      model.ai.status = "请求已取消。"
      (model, @moui.Effect::none())
    }
    AiInsertRequested => {
      apply_ai_answer(model)
      (model, @moui.Effect::none())
    }
    ClipboardWriteRequested(text) => {
      let effect = services
        .clipboard()
        .write_text(text)
        .effect(map=result => {
          match result {
            Success(_) => ClipboardWritten(Ok(()))
            Failure(error) => ClipboardWritten(Err(error.message))
            Cancelled => ClipboardWritten(Err("已取消"))
          }
        })
      (model, effect)
    }
    ClipboardWritten(result) => {
      match result {
        Ok(_) => model.set_status("已复制到剪贴板。", false)
        Err(message) =>
          model.set_status("无法写入剪贴板：" + message, true)
      }
      (model, @moui.Effect::none())
    }
    NewNoteRequested => {
      let mut candidate = "notes/未命名.md"
      let mut index = 1
      while model.store.is_open(candidate) ||
            model.index.get(candidate) is Some(_) {
        candidate = "notes/未命名-" + index.to_string() + ".md"
        index = index + 1
      }
      let text = "# 未命名\n\n"
      let root = model.root
      let effect = @moui.Effect::task(key="new-note", start=emit => {
        let result = Ok(
          @filesystem.write_text_sync(
            root,
            candidate,
            text,
            @filesystem.Utf8,
            @filesystem.Lf,
            @domain.Revision::zero(),
          ),
        ) catch {
          err => Err(err.to_string())
        }
        emit(NewNoteSaved(result))
        None
      })
      (model, effect)
    }
    NewNoteSaved(result) =>
      match result {
        Ok(_) => {
          model.set_status("已创建新笔记。", false)
          (model, list_dir_effect(model, ""))
        }
        Err(message) => {
          model.set_status("新建笔记失败：" + message, true)
          (model, @moui.Effect::none())
        }
      }
    RefreshRequested => (model, list_dir_effect(model, ""))
    ActivateTab(path) => {
      let group = model.layout.groups[model.layout.active_group]
      let index = group.find(path)
      if index >= 0 {
        group.active = index
        model.history.visit({ path, offset: 0, })
      }
      (model, layout_effect(model, services))
    }
    CodeScrolled(offset) => {
      model.code_scroll = offset
      (model, @moui.Effect::none())
    }
    ToggleSourceMode => {
      model.note_source_mode = !model.note_source_mode
      (model, @moui.Effect::none())
    }
    ToggleAiPanel => {
      model.layout.show_ai = !model.layout.show_ai
      (model, layout_effect(model, services))
    }
    ProviderEndpointChanged(value) => {
      model.provider.endpoint = value
      (model, @moui.Effect::none())
    }
    ProviderModelChanged(value) => {
      model.provider.model = value
      (model, @moui.Effect::none())
    }
    ProviderKeyChanged(value) => {
      model.provider.api_key = value
      (model, @moui.Effect::none())
    }
    RenameChanged(value) => {
      model.rename_target = value
      (model, @moui.Effect::none())
    }
    RenameApplyRequested => {
      let effect = @moui.Effect::task(key="rename-apply", start=emit => {
        rename_effect(model, emit)
        None
      })
      (model, effect)
    }
    RenameApplied(result) =>
      match result {
        Ok(target) => {
          let source = model.rename_source
          ignore(model.store.rename(source, target))
          ignore(model.layout.rename_path(source, target))
          model.rename_source = target
          model.rename_target = ""
          rebuild_open_documents(model)
          model.set_status(
            "已更新引用：" + source + " → " + target,
            false,
          )
          (model, list_dir_effect(model, ""))
        }
        Err(message) => {
          model.set_status("重命名失败：" + message, true)
          (model, @moui.Effect::none())
        }
      }
    TrashRequested => {
      let path = model.active_path()
      if path == "" {
        model.set_status("请先打开一个文件。", true)
        (model, @moui.Effect::none())
      } else {
        let effect = @moui.Effect::task(key="trash", start=emit => {
          trash_effect(model, emit, path)
          None
        })
        (model, effect)
      }
    }
    TrashDone(result) =>
      match result {
        Ok(path) => {
          ignore(model.store.close(path, true))
          ignore(model.layout.forget_path(path))
          model.set_status("已移入回收站：" + path, false)
          (model, list_dir_effect(model, ""))
        }
        Err(message) => {
          model.set_status("删除失败：" + message, true)
          (model, @moui.Effect::none())
        }
      }
    CodeFindChanged(query) => {
      model.code_query = query
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Code => {
          let matches = code_find_lines(doc.draft, query)
          if matches.length() > 0 {
            model.code_sel_start = matches[0]
            model.code_sel_end = matches[0]
            model.code_scroll = (matches[0] - 4).max(0).to_double() * 20.0
            model.set_status(
              "代码匹配 " + matches.length().to_string() + " 行",
              false,
            )
          } else if query != "" {
            model.set_status("代码中未找到匹配。", false)
          }
        }
        _ => ()
      }
      (model, @moui.Effect::none())
    }
    CodeFindNext => {
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Code => {
          let matches = code_find_lines(doc.draft, model.code_query)
          if matches.length() > 0 {
            let mut next = matches[0]
            for line in matches {
              if line > model.code_sel_end {
                next = line
                break
              }
            }
            model.code_sel_start = next
            model.code_sel_end = next
            model.code_scroll = (next - 4).max(0).to_double() * 20.0
          }
        }
        _ => ()
      }
      (model, @moui.Effect::none())
    }
    CodeLineClicked(line) => {
      if model.code_sel_start < 0 || model.code_sel_start == model.code_sel_end {
        if model.code_sel_start == line {
          model.code_sel_start = line
          model.code_sel_end = line
        } else if model.code_sel_start < 0 {
          model.code_sel_start = line
          model.code_sel_end = line
        } else {
          model.code_sel_end = line
        }
      } else {
        model.code_sel_start = line
        model.code_sel_end = line
      }
      (model, @moui.Effect::none())
    }
    CodeCopySelectionRequested => {
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Code => {
          let start = if model.code_sel_start >= 1 {
            model.code_sel_start
          } else {
            1
          }
          let end = if model.code_sel_end >= start {
            model.code_sel_end
          } else {
            start
          }
          let text = code_range_text(doc.draft, start, end)
          if text == "" {
            model.set_status("请先点击代码行选择内容。", true)
            (model, @moui.Effect::none())
          } else {
            (model, @moui.Effect::send(ClipboardWriteRequested(text)))
          }
        }
        _ => {
          model.set_status("当前没有可复制的代码文件。", true)
          (model, @moui.Effect::none())
        }
      }
    }
    CodeExplainRequested => {
      let effect = @moui.Effect::task(key="ai:explain", start=emit => {
        request_ai_completion(model, emit, "", ExplainCode)
        None
      })
      (model, effect)
    }
    NoteSelectionChanged(start, end) => {
      model.note_sel_start = start
      model.note_sel_end = end
      (model, @moui.Effect::none())
    }
    AiOrganizeRequested => {
      let effect = @moui.Effect::task(key="ai:organize", start=emit => {
        request_ai_completion(model, emit, "", OrganizeNote)
        None
      })
      (model, effect)
    }
    AiSuggestLinksRequested => {
      let effect = @moui.Effect::task(key="ai:links", start=emit => {
        request_ai_completion(model, emit, "", SuggestLinks)
        None
      })
      (model, effect)
    }
    AiReplaceSelectionRequested => {
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Markdown =>
          if model.note_sel_start < 0 ||
            model.note_sel_end <= model.note_sel_start {
            model.set_status(
              "请先在笔记中选择要替换的文本。", true,
            )
          } else {
            let base = @domain.content_revision(doc.draft)
            let proposal : @ai.EditProposal = {
              kind: @ai.ReplaceSelection,
              target_path: path,
              base_revision: base,
              from: model.note_sel_start,
              to: model.note_sel_end,
              text: model.ai.answer,
              sources: model.ai.sources,
            }
            match @ai.apply_proposal(doc.draft, base, proposal) {
              @ai.Applied(text~, caret~) => {
                set_note_text(model, path, text, true)
                model.note_sel_start = caret
                model.note_sel_end = caret
                model.set_status("已替换选区，可撤销。", false)
              }
              @ai.StaleRevision =>
                model.set_status(
                  "文档已变化，请重新生成后再替换。", true,
                )
              @ai.InvalidRange => model.set_status("选区无效。", true)
              @ai.NotApplicable =>
                model.set_status("该操作只适用于笔记。", true)
            }
          }
        _ => model.set_status("请先打开一篇 Markdown 笔记。", true)
      }
      (model, @moui.Effect::none())
    }
    NoteTransaction(path, transaction) => {
      let before = match model.store.get(path) {
        Some(doc) => doc.draft
        None => transaction.previous_source
      }
      let session = match model.note_sessions.get(path) {
        Some(session) => session
        None => @moui_richtext.MarkdownDocumentSession::new(before)
      }
      let next = session.apply(transaction)
      model.note_sessions[path] = next
      let after = next.source()
      ignore(model.store.set_draft(path, after))
      index_text(model, path, after, @domain.content_revision(after))
      if before != after {
        let history = match model.histories.get(path) {
          Some(history) => history
          None => {
            let history = @workbench.DocHistory::new()
            model.histories[path] = history
            history
          }
        }
        history.record(before, after, @env.now().reinterpret_as_int64())
      }
      let selection_end = match transaction.selection {
        Some(range) => range.end
        None => transaction.caret
      }
      let selection_start = match transaction.selection {
        Some(range) => range.start
        None => transaction.caret
      }
      select_note_range(model, selection_start, selection_end)
      (model, @moui.Effect::none())
    }
    NoteFindChanged(query) => {
      model.note_find = query
      let path = model.active_path()
      match model.store.get(path) {
        Some(doc) if doc.kind is @domain.Markdown => {
          model.note_find_offsets = @workbench.find_offsets(doc.draft, query)
          model.note_find_index = 0
          if model.note_find_offsets.length() > 0 {
            note_find_jump(model, 0)
            model.set_status(
              "匹配 " + model.note_find_offsets.length().to_string() + " 处",
              false,
            )
          } else if query != "" {
            model.set_status("笔记中未找到匹配。", false)
          }
        }
        _ => ()
      }
      (model, @moui.Effect::none())
    }
    NoteFindNext => {
      if model.note_find_offsets.length() > 0 {
        note_find_jump(model, model.note_find_index + 1)
      }
      (model, @moui.Effect::none())
    }
    NoteFindPrev => {
      if model.note_find_offsets.length() > 0 {
        note_find_jump(model, model.note_find_index - 1)
      }
      (model, @moui.Effect::none())
    }
    UndoRequested => {
      let path = model.active_path()
      match model.histories.get(path) {
        Some(history) =>
          match history.undo() {
            Some(text) => {
              set_note_text(model, path, text, false)
              model.set_status("已撤销。", false)
            }
            None => model.set_status("没有可撤销的编辑。", false)
          }
        None => model.set_status("没有可撤销的编辑。", false)
      }
      (model, @moui.Effect::none())
    }
    RedoRequested => {
      let path = model.active_path()
      match model.histories.get(path) {
        Some(history) =>
          match history.redo() {
            Some(text) => {
              set_note_text(model, path, text, false)
              model.set_status("已重做。", false)
            }
            None => model.set_status("没有可重做的编辑。", false)
          }
        None => model.set_status("没有可重做的编辑。", false)
      }
      (model, @moui.Effect::none())
    }
    LayoutLoaded(value) => {
      model.layout_loaded = true
      match value {
        Some(text) =>
          match @workbench.layout_from_json_string(text) {
            Some(layout) => model.layout = layout
            None => ()
          }
        None => ()
      }
      (model, @moui.Effect::none())
    }
    LayoutSaved => (model, @moui.Effect::none())
    StatusMessage(message) => {
      model.set_status(message, false)
      (model, @moui.Effect::none())
    }
  }
}
