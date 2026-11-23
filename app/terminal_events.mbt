///|
/// Terminal events are owned by one global PTY hub, but each application
/// window has its own model. A window that polls the hub therefore sees events
/// for every other window as well. Those events are parked here and handed to
/// the owning window on its next poll instead of being dropped, which keeps
/// terminals independent when several windows are open.
let terminal_event_backlog : Ref[Array[@terminal.Event]] = Ref([])

///|
/// Bound the shared parking lot. Events for windows that are already closed
/// can never be claimed, so the oldest ones are discarded rather than growing
/// the queue forever.
const TERMINAL_EVENT_BACKLOG_LIMIT : Int32 = 1_024

///|
/// Every terminal event carries the PTY session id it belongs to.
fn terminal_event_session(event : @terminal.Event) -> Int32 {
  match event {
    @terminal.Started(id~, pid~) => {
      ignore(pid)
      id
    }
    @terminal.Output(id~, sequence~, data~) => {
      ignore(sequence)
      ignore(data)
      id
    }
    @terminal.Exited(id~, code~) => {
      ignore(code)
      id
    }
    @terminal.Failed(id~, message~) => {
      ignore(message)
      id
    }
  }
}

///|
fn terminal_backlog_append(events : Array[@terminal.Event]) -> Unit {
  if events.is_empty() {
    return ()
  }
  let backlog = terminal_event_backlog.val
  for event in events {
    backlog.push(event)
  }
  if backlog.length() > TERMINAL_EVENT_BACKLOG_LIMIT {
    let start = backlog.length() - TERMINAL_EVENT_BACKLOG_LIMIT
    let kept : Array[@terminal.Event] = []
    let mut index = start
    while index < backlog.length() {
      kept.push(backlog[index])
      index = index + 1
    }
    terminal_event_backlog.val = kept
  }
}

///|
/// Split the shared backlog into events this model owns and events another
/// window still has to claim.
fn terminal_backlog_take(model : AppModel) -> Array[@terminal.Event] {
  let owned : Array[@terminal.Event] = []
  let kept : Array[@terminal.Event] = []
  for event in terminal_event_backlog.val {
    if model.terminal_pane_for_session(terminal_event_session(event)) >= 0 {
      owned.push(event)
    } else {
      kept.push(event)
    }
  }
  terminal_event_backlog.val = kept
  owned
}

///|
/// Park events that belong to another window instead of feeding them into this
/// window's panes.
fn terminal_events_claim(
  model : AppModel,
  events : Array[@terminal.Event],
) -> Array[@terminal.Event] {
  let owned : Array[@terminal.Event] = []
  let foreign : Array[@terminal.Event] = []
  for event in events {
    if model.terminal_pane_for_session(terminal_event_session(event)) >= 0 {
      owned.push(event)
    } else {
      foreign.push(event)
    }
  }
  terminal_backlog_append(foreign)
  owned
}
