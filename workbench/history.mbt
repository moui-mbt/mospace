///|
/// One undo step over a document's source text. Selection is tracked by the
/// app layer so the history stays independent of any particular editor widget.
#derive(Eq, Debug)
pub(all) struct HistoryEntry {
  before : String
  after : String
  /// Caret/selection snapshots captured at record time. `None` keeps the old
  /// text-only behaviour for callers that do not track a selection.
  selection_before : (Int32, Int32)?
  selection_after : (Int32, Int32)?
}

///|
/// Per-document undo/redo history. Each open document owns its own instance;
/// switching tabs never shares a stack.
#derive(Debug)
pub(all) struct DocHistory {
  undo_stack : Array[HistoryEntry]
  redo_stack : Array[HistoryEntry]
  mut last_ms : Int64
}

///|
pub fn DocHistory::new() -> DocHistory {
  { undo_stack: [], redo_stack: [], last_ms: -1L, }
}

///|
pub fn DocHistory::clear(self : DocHistory) -> Unit {
  self.undo_stack.clear()
  self.redo_stack.clear()
  self.last_ms = -1L
}

///|
/// Record an edit. Consecutive edits within 500 ms are merged into one typing
/// group so undo reverts a typed run rather than one character.
pub fn DocHistory::record(
  self : DocHistory,
  before : String,
  after : String,
  now_ms : Int64,
  selection_before~ : (Int32, Int32)? = None,
  selection_after~ : (Int32, Int32)? = None,
) -> Unit {
  if before == after {
    return
  }
  let merge = self.last_ms >= 0L &&
    now_ms - self.last_ms <= 500L &&
    self.undo_stack.length() > 0
  self.redo_stack.clear()
  if merge {
    let last = self.undo_stack[self.undo_stack.length() - 1]
    self.undo_stack[self.undo_stack.length() - 1] = {
      ..last,
      after,
      selection_after,
    }
  } else {
    self.undo_stack.push({ before, after, selection_before, selection_after, })
    if self.undo_stack.length() > 200 {
      ignore(self.undo_stack.remove(0))
    }
  }
  self.last_ms = now_ms
}

///|
pub fn DocHistory::undo_entry(self : DocHistory) -> HistoryEntry? {
  if self.undo_stack.length() == 0 {
    return None
  }
  let entry = self.undo_stack.pop().unwrap()
  self.redo_stack.push(entry)
  self.last_ms = -1L
  Some(entry)
}

///|
pub fn DocHistory::undo(self : DocHistory) -> String? {
  match self.undo_entry() {
    Some(entry) => Some(entry.before)
    None => None
  }
}

///|
pub fn DocHistory::redo_entry(self : DocHistory) -> HistoryEntry? {
  if self.redo_stack.length() == 0 {
    return None
  }
  let entry = self.redo_stack.pop().unwrap()
  self.undo_stack.push(entry)
  self.last_ms = -1L
  Some(entry)
}

///|
pub fn DocHistory::redo(self : DocHistory) -> String? {
  match self.redo_entry() {
    Some(entry) => Some(entry.after)
    None => None
  }
}

///|
pub fn DocHistory::can_undo(self : DocHistory) -> Bool {
  self.undo_stack.length() > 0
}

///|
pub fn DocHistory::can_redo(self : DocHistory) -> Bool {
  self.redo_stack.length() > 0
}

///|
/// Case-insensitive substring search returning UTF-16 start offsets.
pub fn find_offsets(text : String, query : String) -> Array[Int32] {
  let offsets : Array[Int32] = []
  if query == "" {
    return offsets
  }
  let haystack = text.to_lower().to_array()
  let needle = query.to_lower().to_array()
  if needle.length() == 0 {
    return offsets
  }
  let mut i = 0
  while i + needle.length() <= haystack.length() {
    let mut matched = true
    for j in 0..<needle.length() {
      if haystack[i + j] != needle[j] {
        matched = false
        break
      }
    }
    if matched {
      offsets.push(i)
      i = i + needle.length()
    } else {
      i = i + 1
    }
  }
  offsets
}
