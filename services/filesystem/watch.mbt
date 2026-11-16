///|
#derive(Eq, Debug, ToJson)
pub(all) enum WatchKind {
  Created
  Modified
  Removed
  Renamed
  Overflow
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct WatchEvent {
  kind : WatchKind
  path : String
  at_ms : Int64
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct WatchChange {
  path : String
  kind : WatchKind
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct WatchBatch {
  changes : Array[WatchChange]
  needs_rescan : Bool
}

///|
/// Coalesces raw file-system events before they reach the index.
///
/// The state machine is pure and testable; the platform watcher only feeds
/// events and reads batches. This prevents a save burst from triggering one
/// full-document parse per event and makes event loss recoverable.
#derive(Debug)
pub(all) struct WatcherState {
  pending : Map[String, WatchKind]
  mut first_ms : Int64
  mut last_ms : Int64
  mut needs_rescan : Bool
  mut event_count : Int32
}

///|
pub fn WatcherState::new() -> WatcherState {
  {
    pending: Map([]),
    first_ms: -1,
    last_ms: -1,
    needs_rescan: false,
    event_count: 0,
  }
}

///|
/// A merged event keeps the strongest observable outcome. A removed file that
/// reappears is a modification; a created file that disappears is removal.
pub fn merge_watch_kind(previous : WatchKind, next : WatchKind) -> WatchKind {
  if next == Overflow {
    return Overflow
  }
  match (previous, next) {
    (_, Removed) => Removed
    (Removed, Created) => Modified
    (Removed, Modified) => Modified
    (Created, Modified) => Created
    (Created, Renamed) => Created
    (Modified, Renamed) => Modified
    (_, _) => next
  }
}

///|
pub fn WatcherState::ingest(self : WatcherState, event : WatchEvent) -> Unit {
  if event.kind == Overflow {
    self.needs_rescan = true
    self.pending.clear()
    self.event_count = self.event_count + 1
    if self.first_ms < 0 {
      self.first_ms = event.at_ms
    }
    self.last_ms = event.at_ms
    return
  }
  self.event_count = self.event_count + 1
  self.last_ms = event.at_ms
  if self.first_ms < 0 {
    self.first_ms = event.at_ms
  }
  match self.pending.get(event.path) {
    Some(previous) =>
      self.pending[event.path] = merge_watch_kind(previous, event.kind)
    None => self.pending[event.path] = event.kind
  }
  if self.event_count > 4096 {
    self.needs_rescan = true
    self.pending.clear()
  }
}

///|
/// Drain a batch when the debounce window has elapsed, or when the maximum
/// delay has been reached under a steady event stream. Returns `None` while
/// more events are expected.
pub fn WatcherState::drain(
  self : WatcherState,
  now_ms : Int64,
  debounce_ms : Int64,
  max_delay_ms : Int64,
) -> WatchBatch? {
  if self.first_ms < 0 {
    return None
  }
  let quiet = now_ms - self.last_ms >= debounce_ms
  let overdue = now_ms - self.first_ms >= max_delay_ms
  if !quiet && !overdue {
    return None
  }
  let changes : Array[WatchChange] = []
  for path, kind in self.pending {
    if kind != Overflow {
      changes.push({ path, kind, })
    }
  }
  let batch = { changes, needs_rescan: self.needs_rescan, }
  self.pending.clear()
  self.first_ms = -1
  self.last_ms = -1
  self.needs_rescan = false
  self.event_count = 0
  Some(batch)
}

///|
/// Whether the batch requires a full rescan because the platform lost events
/// or the queue overflowed.
pub fn WatchBatch::is_rescan(self : WatchBatch) -> Bool {
  self.needs_rescan
}
