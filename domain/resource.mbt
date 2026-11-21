///|
/// Broad resource classes used by the tree, viewer routing and search.
#derive(Eq, Debug, ToJson)
pub(all) enum ResourceKind {
  Markdown
  Code
  Text
  Image
  Attachment
  Directory
  Unknown
}

///|
pub fn ResourceKind::label(self : ResourceKind) -> String {
  match self {
    Markdown => "markdown"
    Code => "code"
    Text => "text"
    Image => "image"
    Attachment => "attachment"
    Directory => "directory"
    Unknown => "unknown"
  }
}

///|
fn extension_in(ext : String, candidates : Array[String]) -> Bool {
  for candidate in candidates {
    if ext == candidate {
      return true
    }
  }
  false
}

///|
/// Classify by extension. Content sniffing is deliberately not used: a
/// `.md` file is a note even when it currently contains invalid syntax, and
/// a binary attachment never becomes editable just because it decodes.
pub fn classify_path(path : String) -> ResourceKind {
  let ext = file_extension_lower(path) catch { _ => "" }
  if ext == "" {
    return Unknown
  }
  if ext == "md" || ext == "markdown" || ext == "mdx" {
    return Markdown
  }
  if extension_in(ext, [
      "mbt", "mbti", "mbtx", "rs", "ts", "tsx", "js", "jsx", "mjs", "cjs", "py",
      "rb", "go", "java", "kt", "kts", "swift", "c", "h", "cc", "cpp", "cxx", "hpp",
      "hh", "cs", "fs", "fsx", "scala", "clj", "ex", "exs", "erl", "hs", "ml", "mli",
      "lua", "php", "pl", "r", "jl", "zig", "nim", "dart", "vue", "svelte", "astro",
      "sh", "bash", "zsh", "fish", "ps1", "bat", "cmd", "sql", "graphql", "gql",
      "proto", "css", "scss", "sass", "less", "html", "htm", "xml", "json", "jsonc",
      "json5", "toml", "yaml", "yml", "ini", "conf", "env", "gradle", "cmake", "dockerfile",
      // MoonBit package descriptors (`moon.pkg`, `moon.mod`) are code rather
      // than opaque attachments, so they open with the code/editor layout.
       "pkg", "mod",
    ]) {
    return Code
  }
  if extension_in(ext, [
      "png", "jpg", "jpeg", "gif", "webp", "bmp", "ico", "avif", "tif", "tiff",
    ]) {
    return Image
  }
  if extension_in(ext, [
      "txt", "log", "csv", "tsv", "rst", "org", "tex", "diff", "patch",
    ]) {
    return Text
  }
  Attachment
}

///|
pub fn is_textual(kind : ResourceKind) -> Bool {
  match kind {
    Markdown | Code | Text => true
    _ => false
  }
}

///|
/// The canonical content revision of a saved resource. It is derived from the
/// bytes the editor loaded, not from wall-clock time, so an indexed snapshot
/// can be compared after moves and restarts.
#derive(Eq, Debug, ToJson, FromJson)
pub(all) struct Revision(UInt64)

///|
pub fn Revision::zero() -> Revision {
  Revision(0)
}

///|
pub fn Revision::is_zero(self : Revision) -> Bool {
  let Revision(value) = self
  value == 0
}

///|
/// FNV-1a over the UTF-8 encoding of the text. This is a change detector, not
/// a cryptographic digest and not a security boundary.
pub fn content_revision(text : String) -> Revision {
  let mut hash : UInt64 = 14695981039346656037
  let prime : UInt64 = 1099511628211
  for byte in @utf8.encode(text) {
    hash = (hash ^ byte.to_uint64()) * prime
  }
  Revision(hash)
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct ContentFingerprint {
  length : Int32
  revision : Revision
}

///|
pub fn fingerprint_text(text : String) -> ContentFingerprint {
  { length: text.length(), revision: content_revision(text), }
}

///|
/// A loaded document snapshot. Text is always the editor's internal LF form;
/// the on-disk line ending is carried separately by the file session.
#derive(Eq, Debug, ToJson)
pub(all) struct DocumentSnapshot {
  path : String
  text : String
  revision : Revision
}

///|
pub fn DocumentSnapshot::new(path : String, text : String) -> DocumentSnapshot {
  { path, text, revision: content_revision(text), }
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct ResourceEntry {
  path : String
  kind : ResourceKind
  size : Int64
  revision : Revision
}

///|
pub fn ResourceEntry::new(
  path : String,
  kind : ResourceKind,
  size : Int64,
  revision : Revision,
) -> ResourceEntry {
  { path, kind, size, revision, }
}
