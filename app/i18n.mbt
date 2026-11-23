///|
/// Localize one pair of strings against the selected interface language.
/// Keeping the pair at the call site makes dynamic phrases (counts, paths,
/// shortcut hints) read naturally in both languages instead of forcing a
/// resource key per interpolation shape.
pub fn tr(language : @domain.Language, zh : String, en : String) -> String {
  match language {
    @domain.Zh => zh
    @domain.En => en
  }
}

///|
/// Model-scoped convenience for view and update code. Application settings
/// load asynchronously, so every caller reads the live preference instead of a
/// copy captured at startup.
pub fn trm(model : AppModel, zh : String, en : String) -> String {
  tr(model.settings.language, zh, en)
}

///|
/// Relocalize passive placeholder text that lives in model state rather than
/// being rebuilt by a view on every frame. Only the pristine idle copy is
/// replaced, so a status or AI message caused by a user action keeps its own
/// wording when the interface language changes.
pub fn relocalize_idle_texts(model : AppModel) -> Unit {
  let idle_status_zh = "打开目录后即可开始阅读与记录。"
  let idle_status_en = "Open a folder to start reading and writing."
  if model.status == idle_status_zh || model.status == idle_status_en {
    model.status = trm(model, idle_status_zh, idle_status_en)
  }
  let idle_ai_zh = "提问会从当前工作空间检索资料，并附上来源。"
  let idle_ai_en = "Questions are grounded in the current workspace and include sources."
  if model.ai.status == idle_ai_zh || model.ai.status == idle_ai_en {
    model.ai.status = trm(model, idle_ai_zh, idle_ai_en)
  }
}

///|
/// The English plural form for a count. Chinese has no plural inflection, so
/// only the English branch of a label needs this.
pub fn en_count(count : Int32, singular : String, plural : String) -> String {
  count.to_string() + " " + (if count == 1 { singular } else { plural })
}
