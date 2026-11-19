///|
/// Result of importing external files into the workspace. Paths are workspace
/// relative; `failed` carries one human-readable line per rejected source.
#derive(Eq, Debug, ToJson)
pub(all) struct ImportOutcome {
  imported : Array[String]
  skipped : Array[String]
  failed : Array[String]
}

///|
fn external_file_name(source : String) -> String {
  let chars = source.to_array()
  let mut start = chars.length()
  while start > 0 && chars[start - 1] != '/' && chars[start - 1] != '\\' {
    start = start - 1
  }
  String::from_array(chars[start:])
}

///|
fn sanitize_import_name(name : String) -> String {
  let out = StringBuilder()
  for ch in name.trim().to_owned() {
    if ch == '/' || ch == '\\' || ch == ':' {
      out.write_char('-')
    } else {
      out.write_char(ch)
    }
  }
  let cleaned = out.to_string().trim().to_owned()
  if cleaned == "" || cleaned == "." || cleaned == ".." {
    "导入文件"
  } else {
    cleaned
  }
}

///|
priv struct ImportNameParts {
  stem : String
  extension : String
}

///|
fn split_import_name(name : String) -> ImportNameParts {
  let chars = name.to_array()
  let mut dot = -1
  for i, ch in chars {
    if ch == '.' {
      dot = i
    }
  }
  if dot <= 0 || dot >= chars.length() - 1 {
    { stem: name, extension: "", }
  } else {
    {
      stem: String::from_array(chars[:dot]),
      extension: String::from_array(chars[dot:]),
    }
  }
}

///|
fn unique_import_path(root : String, folder : String, name : String) -> String {
  let candidate = if folder == "" { name } else { folder + "/" + name }
  if !file_exists_sync(root, candidate) {
    return candidate
  }
  let parts = split_import_name(name)
  let mut index = 1
  while index < 1000 {
    let next = if folder == "" {
      parts.stem + "-" + index.to_string() + parts.extension
    } else {
      folder + "/" + parts.stem + "-" + index.to_string() + parts.extension
    }
    if !file_exists_sync(root, next) {
      return next
    }
    index = index + 1
  }
  let fallback = parts.stem +
    "-" +
    next_temp_nonce().to_string() +
    parts.extension
  if folder == "" {
    fallback
  } else {
    folder + "/" + fallback
  }
}

///|
fn copy_external_file_sync(
  root : String,
  source : String,
  rel : String,
) -> Unit raise FsError {
  let bytes = @xfs.read_file_to_bytes(source) catch {
    err =>
      raise FsError::IoFailed(
        operation="import-read",
        path=source,
        reason=sync_io_reason(err),
      )
  }
  let parent_rel = @domain.parent_rel(rel) catch { _ => "" }
  create_directory_sync(root, parent_rel)
  let abs = absolute_path(root, rel)
  let temp = temp_sibling(abs, next_temp_nonce())
  @xfs.write_bytes_to_file(temp, bytes) catch {
    err =>
      raise FsError::IoFailed(
        operation="import-temp",
        path=rel,
        reason=sync_io_reason(err),
      )
  }
  let status = mospace_rename(fs_c_string(temp), fs_c_string(abs))
  if status != 0 {
    @xfs.remove_file(temp) catch {
      _ => ()
    }
    raise FsError::IoFailed(
      operation="import-rename",
      path=rel,
      reason="rename returned " + status.to_string(),
    )
  }
}

///|
/// Copy external files into `folder`. Files already inside the workspace are
/// skipped (moving them would invalidate links without a refactor transaction);
/// directories are skipped and reported. Name collisions get `-1`, `-2`, …
pub fn import_external_files_sync(
  root : String,
  folder : String,
  sources : Array[String],
) -> ImportOutcome {
  let target_folder = @domain.normalize_rel(folder) catch { _ => "" }
  let imported : Array[String] = []
  let skipped : Array[String] = []
  let failed : Array[String] = []
  for source in sources {
    let name = sanitize_import_name(external_file_name(source))
    let is_file = @xfs.is_file(source) catch { _ => false }
    if !is_file {
      skipped.push(name + "（不是普通文件）")
      continue
    }
    if relative_to_root(root, source) is Some(_) {
      skipped.push(name + "（已在工作空间内）")
      continue
    }
    let rel = unique_import_path(root, target_folder, name)
    try {
      copy_external_file_sync(root, source, rel)
      imported.push(rel)
    } catch {
      err => failed.push(name + "：" + err.to_string())
    }
  }
  { imported, skipped, failed, }
}

///|
pub fn ImportOutcome::summary(self : ImportOutcome, folder : String) -> String {
  let place = if folder == "" { "工作空间根目录" } else { folder }
  let mut message = "已导入 " +
    self.imported.length().to_string() +
    " 个文件到 " +
    place
  if self.skipped.length() > 0 {
    message = message + "，跳过 " + self.skipped.length().to_string()
  }
  if self.failed.length() > 0 {
    message = message + "，失败 " + self.failed.length().to_string()
  }
  message
}
