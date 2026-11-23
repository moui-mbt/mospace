///|
/// Platform hook for opening another application window. The app layer owns
/// the command (⌘⇧N) and the model root; the platform entry point owns the
/// native window and its runtime. Tests can install a recorder to verify the
/// command reaches the host without opening a real window.
let new_window_handler : Ref[((String) -> Unit)?] = Ref(None)

///|
/// Platform hook for closing the focused window. The host closes the native
/// key window; the app only reports whether a platform handler is available.
let close_window_handler : Ref[(() -> Bool)?] = Ref(None)

///|
pub fn set_new_window_handler(handler : (String) -> Unit) -> Unit {
  new_window_handler.val = Some(handler)
}

///|
pub fn clear_new_window_handler() -> Unit {
  new_window_handler.val = None
}

///|
/// Request a second window rooted at `root`. Returns false when the host does
/// not support multi-window, so the command can report a useful status instead
/// of silently doing nothing.
pub fn request_new_window(root : String) -> Bool {
  match new_window_handler.val {
    Some(handler) => {
      handler(root)
      true
    }
    None => false
  }
}

///|
pub fn set_close_window_handler(handler : () -> Bool) -> Unit {
  close_window_handler.val = Some(handler)
}

///|
pub fn clear_close_window_handler() -> Unit {
  close_window_handler.val = None
}

///|
/// Close the window whose runtime is currently focused. The native entry point
/// performs `performClose:` on the key window, so it always targets the window
/// where the shortcut or menu item was invoked.
pub fn request_close_window() -> Bool {
  match close_window_handler.val {
    Some(handler) => handler()
    None => false
  }
}
