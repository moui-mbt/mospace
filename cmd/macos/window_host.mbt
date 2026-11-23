///|
/// AppKit reports the key window's title. MoSpace titles the primary window
/// `MoSpace` and each additional window `MoSpace N`; this parses the suffix
/// back into the app-level session id. Returns -1 when no MoSpace window is
/// key (for example while a system panel is focused).
extern "C" fn mospace_key_window_session_id() -> Int32 = "mospace_key_window_session_id"

///|
/// Ask AppKit to close the current key window through its normal close path,
/// so the host runs `windowShouldClose` and disposes the matching runtime.
extern "C" fn mospace_close_key_window() -> Int32 = "mospace_close_key_window"

///|
/// One native window and the runtime whose model it displays. The id is the
/// app-level session (0 for the launch window); the host's WindowId is private
/// to MoUI and is not needed here because focus is observed by native title.
struct WindowSession {
  id : Int32
  runtime : @apphost.AppRuntime
}

///|
/// Multi-window bookkeeping for the macOS entry point: sessions by app id,
/// pending roots for window open requests, and the last installed menu table
/// per session.
struct WindowHost {
  mut next_id : Int32
  mut sessions : Array[WindowSession]
  mut active_id : Int32
  mut pending_opens : Array[(Int32, String)]
  menus : Map[Int32, Array[@services.ApplicationMenu]]
}

///|
fn WindowHost::new() -> WindowHost {
  {
    next_id: 1,
    sessions: [],
    active_id: -1,
    pending_opens: [],
    menus: Map([]),
  }
}

///|
fn WindowHost::add(
  self : WindowHost,
  id : Int32,
  runtime : @apphost.AppRuntime,
) -> Unit {
  if self.lookup(id) is None {
    self.sessions.push({ id, runtime, })
  }
}

///|
fn WindowHost::lookup(self : WindowHost, id : Int32) -> @apphost.AppRuntime? {
  for session in self.sessions {
    if session.id == id {
      return Some(session.runtime)
    }
  }
  None
}

///|
fn WindowHost::remove(self : WindowHost, id : Int32) -> Unit {
  let kept : Array[WindowSession] = []
  for session in self.sessions {
    if session.id != id {
      kept.push(session)
    }
  }
  self.sessions = kept
  if self.active_id == id {
    self.active_id = -1
  }
}

///|
fn WindowHost::set_menus(
  self : WindowHost,
  id : Int32,
  menus : Array[@services.ApplicationMenu],
) -> Unit {
  self.menus[id] = menus
}

///|
fn WindowHost::menus_for(
  self : WindowHost,
  id : Int32,
) -> Array[@services.ApplicationMenu]? {
  self.menus.get(id)
}

///|
/// Any installed table, used as a fallback while a fresh window has not yet
/// loaded its own settings.
fn WindowHost::fallback_menus(
  self : WindowHost,
) -> Array[@services.ApplicationMenu]? {
  for _, menus in self.menus {
    return Some(menus)
  }
  None
}

///|
/// Install one menu table bound to one runtime. AppKit recreates the
/// application-menu standard items on every install, so the title/language
/// rename has to run each time.
fn WindowHost::install(
  self : WindowHost,
  runtime : @apphost.AppRuntime,
  menus : Array[@services.ApplicationMenu],
) -> Bool {
  ignore(self)
  let install = @macos_backend.application_menu_on_ready(menus, runtime)
  install()
  mospace_rename_application_menu(
    if app_menus_are_english(menus) {
      1
    } else {
      0
    },
  )
  true
}

///|
/// Rebind menu actions to the key window's runtime. Called from the app's
/// 200 ms focus tick, i.e. on the window thread, never from a background
/// worker, because AppKit menu installation is main-thread-only.
fn WindowHost::activate(self : WindowHost, id : Int32) -> Bool {
  if self.lookup(id) is None || self.active_id == id {
    return false
  }
  self.active_id = id
  match self.lookup(id) {
    Some(runtime) => {
      let menus = match self.menus_for(id) {
        Some(menus) => Some(menus)
        None => self.fallback_menus()
      }
      match menus {
        Some(menus) => {
          self.set_menus(id, menus)
          ignore(self.install(runtime, menus))
          true
        }
        None => false
      }
    }
    None => false
  }
}

///|
/// Install a table for whichever window invoked the menu action. Menu clicks
/// and language switches come from the key window; if AppKit has not exposed a
/// key window yet (early startup), the currently active runtime is used.
fn WindowHost::install_from_key_window(
  self : WindowHost,
  menus : Array[@services.ApplicationMenu],
) -> Bool {
  let key = mospace_key_window_session_id()
  let id = if self.lookup(key) is Some(_) { key } else { self.active_id }
  match self.lookup(id) {
    Some(runtime) => {
      self.active_id = id
      self.set_menus(id, menus)
      ignore(self.install(runtime, menus))
      true
    }
    None => false
  }
}

///|
fn WindowHost::queue_open(self : WindowHost, root : String) -> Int32 {
  let id = self.next_id
  self.next_id = id + 1
  self.pending_opens.push((id, root))
  id
}

///|
fn WindowHost::take_pending_open(self : WindowHost) -> (Int32, String)? {
  if self.pending_opens.is_empty() {
    return None
  }
  let (id, root) = self.pending_opens[0]
  let rest : Array[(Int32, String)] = []
  let mut index = 1
  while index < self.pending_opens.length() {
    rest.push(self.pending_opens[index])
    index = index + 1
  }
  self.pending_opens = rest
  Some((id, root))
}
