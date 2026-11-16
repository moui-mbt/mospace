///|
/// A replacement over UTF-16 source offsets.
#derive(Eq, Debug, ToJson)
pub(all) struct TextEdit {
  from : Int32
  to : Int32
  replacement : String
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct FileEdits {
  path : String
  edits : Array[TextEdit]
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct RenamePlan {
  from_path : String
  to_path : String
  files : Array[FileEdits]
  skipped : Int32
}

///|
pub fn RenamePlan::edit_count(self : RenamePlan) -> Int32 {
  let mut count = 0
  for file in self.files {
    count = count + file.edits.length()
  }
  count
}

///|
fn add_edit(files : Array[FileEdits], path : String, edit : TextEdit) -> Unit {
  for file in files {
    if file.path == path {
      for existing in file.edits {
        if existing.from == edit.from && existing.to == edit.to {
          return
        }
      }
      file.edits.push(edit)
      return
    }
  }
  files.push({ path, edits: [edit], })
}

///|
fn strip_markdown_extension(path : String) -> String {
  if path.has_suffix(".md") {
    path[:path.length() - 3].to_owned()
  } else if path.has_suffix(".markdown") {
    path[:path.length() - 9].to_owned()
  } else {
    path
  }
}

///|
fn has_markdown_extension(path : String) -> Bool {
  path.has_suffix(".md") || path.has_suffix(".markdown")
}

///|
fn replacement_destination(
  path : String,
  fragment : String,
  encode_path~ : Bool,
) -> String {
  let encoded = if encode_path {
    @domain.percent_encode_path(path)
  } else {
    path
  }
  if fragment == "" {
    encoded
  } else {
    encoded + "#" + fragment
  }
}

///|
fn resource_list_after(
  index : @index.SearchIndex,
  from_path : String,
  to_path : String,
) -> Array[String] {
  let resources : Array[String] = []
  for resource in index.resources() {
    if resource == from_path {
      resources.push(to_path)
    } else {
      resources.push(resource)
    }
  }
  resources
}

///|
fn count_stem(resources : Array[String], stem : String) -> Int32 {
  let mut count = 0
  for resource in resources {
    let candidate = @domain.file_stem(resource) catch { _ => "" }
    if candidate == stem {
      count = count + 1
    }
  }
  count
}

///|
/// Plan reference edits for renaming or moving `from_path` to `to_path`.
///
/// The plan covers two distinct changes:
/// 1. references that point at the renamed target; and
/// 2. relative Markdown links written *inside* a moved note, whose base
///    directory changed.
///
/// Only syntactically editable destinations are changed. Reference-style links
/// and unresolved links are counted as skipped, never guessed.
pub fn plan_rename(
  index : @index.SearchIndex,
  from_path : String,
  to_path : String,
) -> RenamePlan {
  let before = index.resolve_context()
  let resources_after = resource_list_after(index, from_path, to_path)
  let old_stem = @domain.file_stem(from_path) catch { _ => "" }
  let new_stem = @domain.file_stem(to_path) catch { _ => "" }
  let new_dir = @domain.parent_rel(to_path) catch { _ => "" }
  let files : Array[FileEdits] = []
  let mut skipped = 0
  for record in index.documents() {
    let source_moved = record.path == from_path
    for occurrence in record.links {
      if occurrence.kind is @domain.External ||
        occurrence.kind is @domain.Anchor {
        continue
      }
      if !occurrence.is_editable() {
        if occurrence.kind is @domain.Wiki ||
          occurrence.kind is @domain.Markdown {
          skipped = skipped + 1
        }
        continue
      }
      let resolved = @domain.resolve_occurrence(occurrence, before)
      if resolved.status is @domain.Missing ||
        resolved.status is @domain.Ambiguous ||
        resolved.status is @domain.External {
        continue
      }
      let resolved_after = if resolved.path == from_path {
        to_path
      } else {
        resolved.path
      }
      match occurrence.kind {
        @domain.Wiki => {
          // A bare name may be an alias or a unique stem reference. Renaming a
          // directory keeps the stem link working; renaming the stem rewrites
          // only when the old bare name actually addressed this file.
          let bare = !occurrence.target.contains("/")
          let alias_paths = before.aliases.get(occurrence.target)
          let is_alias = match alias_paths {
            Some(paths) => paths.contains(from_path)
            None => false
          }
          if is_alias {
            continue
          }
          let mut target_after = ""
          let mut needs_edit = false
          if bare && occurrence.target == old_stem {
            if new_stem != old_stem {
              needs_edit = true
              if count_stem(resources_after, new_stem) == 1 {
                target_after = new_stem
              } else {
                target_after = strip_markdown_extension(to_path)
              }
            }
          } else if !bare {
            needs_edit = true
            if has_markdown_extension(occurrence.target) {
              target_after = resolved_after
            } else if has_markdown_extension(resolved_after) {
              target_after = strip_markdown_extension(resolved_after)
            } else {
              target_after = resolved_after
            }
          } else if source_moved && resolved.path == to_path {
            // The moved note pointed at itself by stem; keep the new stem.
            if new_stem != old_stem {
              needs_edit = true
              target_after = new_stem
            }
          }
          if needs_edit {
            let replacement = replacement_destination(
              target_after,
              occurrence.fragment,
              encode_path=true,
            )
            add_edit(files, record.path, {
              from: occurrence.dest_from,
              to: occurrence.dest_to,
              replacement,
            })
          }
        }
        @domain.Markdown => {
          let target_changed = resolved.path == from_path
          let recompute_for_move = source_moved && occurrence.target != ""
          if !target_changed && !recompute_for_move {
            continue
          }
          let new_relative = @domain.relative_from(new_dir, resolved_after) catch {
            _ => {
              skipped = skipped + 1
              continue
            }
          }
          let was_extensionless = !has_markdown_extension(occurrence.target)
          let destination = if was_extensionless &&
            has_markdown_extension(new_relative) {
            strip_markdown_extension(new_relative)
          } else {
            new_relative
          }
          let replacement = replacement_destination(
            destination,
            occurrence.fragment,
            encode_path=true,
          )
          let original_encoded = replacement_destination(
            occurrence.target,
            occurrence.fragment,
            encode_path=true,
          )
          if replacement == original_encoded {
            continue
          }
          add_edit(files, record.path, {
            from: occurrence.dest_from,
            to: occurrence.dest_to,
            replacement,
          })
        }
        _ => ()
      }
    }
  }
  // Sort edits within a file from the end so offsets stay valid when applied.
  for file in files {
    file.edits.sort_by((a, b) => {
      if a.from > b.from {
        -1
      } else if a.from < b.from {
        1
      } else {
        0
      }
    })
  }
  { from_path, to_path, files, skipped, }
}

///|
/// Apply a set of edits to a text snapshot. Edits must not overlap; an invalid
/// range aborts instead of producing a partially rewritten document.
pub fn apply_edits(text : String, edits : Array[TextEdit]) -> String raise {
  let chars = text.to_array()
  let sorted = edits.copy()
  sorted.sort_by((a, b) => {
    if a.from < b.from {
      -1
    } else if a.from > b.from {
      1
    } else {
      0
    }
  })
  let out = StringBuilder()
  let mut cursor = 0
  for edit in sorted {
    if edit.from < cursor || edit.to < edit.from || edit.to > chars.length() {
      raise EditError("invalid or overlapping edit range")
    }
    out.write_string(String::from_array(chars[cursor:edit.from]))
    out.write_string(edit.replacement)
    cursor = edit.to
  }
  out.write_string(String::from_array(chars[cursor:]))
  out.to_string()
}

///|
#derive(Debug)
pub suberror EditError {
  EditError(String)
}

///|
/// The rename transaction failed after touching the file system.
#derive(Debug)
pub(all) suberror RenameError {
  RenameFailed(stage~ : String, message~ : String)
}

///|
pub impl Show for RenameError with fn to_string(self) -> String {
  match self {
    RenameFailed(stage~, message~) => stage + ": " + message
  }
}
