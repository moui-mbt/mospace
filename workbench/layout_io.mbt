///|
fn layout_string_field(obj : Map[String, Json], name : String) -> String? {
  match obj.get(name) {
    Some(Json::String(value)) => Some(value)
    _ => None
  }
}

///|
fn layout_number_field(obj : Map[String, Json], name : String) -> Double? {
  match obj.get(name) {
    Some(Json::Number(value, ..)) => Some(value)
    _ => None
  }
}

///|
fn layout_bool_field(obj : Map[String, Json], name : String) -> Bool? {
  match obj.get(name) {
    Some(Json::True) => Some(true)
    Some(Json::False) => Some(false)
    _ => None
  }
}

///|
fn view_label(view : DocumentView) -> String {
  match view {
    NoteEdit => "note-edit"
    NoteRead => "note-read"
    CodeView => "code-view"
    CodeEdit => "code-edit"
    ImageView => "image-view"
    Unsupported => "unsupported"
  }
}

///|
fn view_from_label(label : String) -> DocumentView? {
  if label == "note-edit" {
    Some(NoteEdit)
  } else if label == "note-read" {
    Some(NoteRead)
  } else if label == "code-view" {
    Some(CodeView)
  } else if label == "code-edit" {
    Some(CodeEdit)
  } else if label == "image-view" {
    Some(ImageView)
  } else if label == "unsupported" {
    Some(Unsupported)
  } else {
    None
  }
}

///|
fn tab_to_json(tab : Tab) -> Json {
  let obj : Map[String, Json] = Map([])
  obj["path"] = Json::string(tab.path)
  obj["view"] = Json::string(view_label(tab.view))
  obj["pinned"] = Json::boolean(tab.pinned)
  Json::object(obj)
}

///|
fn group_to_json(group : EditorGroupState) -> Json {
  let tabs : Array[Json] = []
  for tab in group.tabs {
    tabs.push(tab_to_json(tab))
  }
  let obj : Map[String, Json] = Map([])
  obj["tabs"] = Json::array(tabs)
  obj["active"] = Json::number(group.active.to_double())
  Json::object(obj)
}

///|
/// Serialize workspace layout. The record is versioned and content-free, so it
/// is safe to store in local application data rather than in the vault.
pub fn layout_to_json_string(layout : LayoutState) -> String {
  let groups : Array[Json] = []
  for group in layout.groups {
    groups.push(group_to_json(group))
  }
  let ratios : Array[Json] = []
  for share in layout.pane_shares() {
    ratios.push(Json::number(share))
  }
  let obj : Map[String, Json] = Map([])
  obj["version"] = Json::number(2.0)
  obj["left_width"] = Json::number(layout.left_width)
  obj["right_width"] = Json::number(layout.right_width)
  obj["split_ratios"] = Json::array(ratios)
  obj["show_left"] = Json::boolean(layout.show_left)
  obj["show_right"] = Json::boolean(layout.show_right)
  obj["groups"] = Json::array(groups)
  obj["active_group"] = Json::number(layout.active_group.to_double())
  Json::object(obj).stringify(indent=2)
}

///|
fn tab_from_json(json : Json) -> Tab? {
  match json {
    Json::Object(obj) => {
      let path = layout_string_field(obj, "path")
      let view = layout_string_field(obj, "view").map(view_from_label)
      let pinned = layout_bool_field(obj, "pinned")
      match (path, view, pinned) {
        (Some(path), Some(Some(view)), Some(pinned)) =>
          Some({ path, view, pinned, })
        _ => None
      }
    }
    _ => None
  }
}

///|
fn group_from_json(json : Json) -> EditorGroupState? {
  match json {
    Json::Object(obj) => {
      let tabs : Array[Tab] = []
      let tabs_ok = match obj.get("tabs") {
        Some(Json::Array(items)) => {
          for item in items {
            match tab_from_json(item) {
              Some(tab) => tabs.push(tab)
              None => ()
            }
          }
          true
        }
        _ => false
      }
      let active = layout_number_field(obj, "active").map(value => {
        value.to_int()
      })
      match (tabs_ok, active) {
        (true, Some(active)) => Some({ tabs, active, })
        _ => None
      }
    }
    _ => None
  }
}

///|
/// Parse a layout record. Invalid or missing fields fall back to defaults per
/// field rather than preventing the app from opening any document.
pub fn layout_from_json_string(text : String) -> LayoutState? {
  let parsed = Some(@json.parse(text)) catch { _ => None }
  match parsed {
    Some(Json::Object(obj)) => {
      let base = LayoutState::default()
      let groups : Array[EditorGroupState] = []
      match obj.get("groups") {
        Some(Json::Array(items)) =>
          for item in items {
            match group_from_json(item) {
              Some(group) => groups.push(group)
              None => ()
            }
          }
        _ => ()
      }
      let resolved_groups : Array[EditorGroupState] = if groups.length() == 0 {
        base.groups
      } else {
        groups
      }
      // Version 2 stores one share per column. Version 1 layouts keep the
      // right-hand split ratio; older single-pane layouts need no hint.
      let stored_ratios : Array[Double] = match obj.get("split_ratios") {
        Some(Json::Array(items)) => {
          let values : Array[Double] = []
          for item in items {
            match item {
              Json::Number(value, ..) => values.push(value)
              _ => ()
            }
          }
          values
        }
        _ => []
      }
      let split_ratios : Array[Double] = if stored_ratios.length() > 0 {
        stored_ratios
      } else {
        match layout_number_field(obj, "split_ratio") {
          Some(ratio) =>
            if resolved_groups.length() == 2 {
              [ratio, 1.0 - ratio]
            } else {
              [1.0]
            }
          None => base.split_ratios
        }
      }
      let layout = {
        left_width: layout_number_field(obj, "left_width").unwrap_or(
          base.left_width,
        ),
        right_width: layout_number_field(obj, "right_width").unwrap_or(
          base.right_width,
        ),
        split_ratios,
        show_left: layout_bool_field(obj, "show_left").unwrap_or(base.show_left),
        show_right: layout_bool_field(obj, "show_right").unwrap_or(
          base.show_right,
        ),
        groups: resolved_groups,
        active_group: layout_number_field(obj, "active_group")
        .map(value => value.to_int())
        .unwrap_or(0),
      }
      Some(layout.clamp())
    }
    _ => None
  }
}
