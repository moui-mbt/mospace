///|
/// A navigation target inside the workspace. `offset` is a UTF-16 source
/// offset; code viewers and notes both use it to restore the reading position.
#derive(Eq, Debug, ToJson)
pub(all) struct Location {
  path : String
  offset : Int32
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct NavigationHistory {
  back : Array[Location]
  forward : Array[Location]
  mut current : Location?
}

///|
pub fn NavigationHistory::new() -> NavigationHistory {
  { back: [], forward: [], current: None, }
}

///|
/// Record a new location. Re-visiting the same path at the same offset is a
/// no-op so caret reporting does not flood history; a different offset in the
/// same file still counts as navigation.
pub fn NavigationHistory::visit(
  self : NavigationHistory,
  location : Location,
) -> Unit {
  match self.current {
    Some(current) =>
      if current.path == location.path && current.offset == location.offset {
        return
      }
    None => ()
  }
  match self.current {
    Some(current) => self.back.push(current)
    None => ()
  }
  self.forward.clear()
  self.current = Some(location)
  if self.back.length() > 200 {
    ignore(self.back.remove(0))
  }
}

///|
pub fn NavigationHistory::can_go_back(self : NavigationHistory) -> Bool {
  self.back.length() > 0
}

///|
pub fn NavigationHistory::can_go_forward(self : NavigationHistory) -> Bool {
  self.forward.length() > 0
}

///|
pub fn NavigationHistory::go_back(self : NavigationHistory) -> Location? {
  if self.back.length() == 0 {
    return None
  }
  let target = self.back.pop().unwrap()
  match self.current {
    Some(current) => self.forward.push(current)
    None => ()
  }
  self.current = Some(target)
  Some(target)
}

///|
pub fn NavigationHistory::go_forward(self : NavigationHistory) -> Location? {
  if self.forward.length() == 0 {
    return None
  }
  let target = self.forward.pop().unwrap()
  match self.current {
    Some(current) => self.back.push(current)
    None => ()
  }
  self.current = Some(target)
  Some(target)
}
