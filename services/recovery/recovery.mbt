///|
/// A crash-recovery draft. Drafts are app-owned recovery data, not cache: they
/// are deleted only after the corresponding document is saved or the user
/// explicitly discards them.
#derive(Eq, Debug, ToJson)
pub(all) struct DraftRecord {
  path : String
  text : String
  encoding : @filesystem.TextEncoding
  line_ending : @filesystem.LineEnding
  base_revision : @domain.Revision
  saved_at_ms : Int64
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct OperationStep {
  from : String
  to : String
  phase : String
}

///|
#derive(Eq, Debug, ToJson)
pub(all) enum OperationState {
  Pending
  Completed
  Failed
}

///|
/// A multi-file rename/move journal. The record is written before any file is
/// touched and updated after each step, so a crash leaves enough information
/// to finish or roll back instead of silently losing track.
#derive(Eq, Debug, ToJson)
pub(all) struct OperationRecord {
  id : String
  kind : String
  steps : Array[OperationStep]
  state : OperationState
  created_at_ms : Int64
  error : String
}

///|
pub fn draft_directory(root : String) -> String {
  ignore(root)
  ".mospace/recovery/drafts"
}

///|
pub fn operation_directory(root : String) -> String {
  ignore(root)
  ".mospace/recovery/operations"
}

///|
pub fn draft_file_name(path : String) -> String {
  let revision = @domain.content_revision(path)
  let Revision(value) = revision
  value.to_string() + ".json"
}

///|
fn json_field_string(obj : Map[String, Json], name : String) -> String? {
  match obj.get(name) {
    Some(Json::String(value)) => Some(value)
    _ => None
  }
}

///|
fn json_field_u64(obj : Map[String, Json], name : String) -> UInt64? {
  match obj.get(name) {
    Some(Json::String(value)) =>
      Some(@string.parse_uint64(value)) catch {
        _ => None
      }
    Some(Json::Number(value, ..)) => Some(value.to_uint64())
    _ => None
  }
}

///|
fn json_field_i64(obj : Map[String, Json], name : String) -> Int64? {
  match obj.get(name) {
    Some(Json::String(value)) =>
      Some(@string.parse_int64(value)) catch {
        _ => None
      }
    Some(Json::Number(value, ..)) => Some(value.to_int64())
    _ => None
  }
}

///|
fn encoding_from_label(label : String) -> @filesystem.TextEncoding? {
  if label == "utf8" {
    Some(@filesystem.Utf8)
  } else if label == "utf8-bom" {
    Some(@filesystem.Utf8Bom)
  } else {
    None
  }
}

///|
fn encoding_label(encoding : @filesystem.TextEncoding) -> String {
  match encoding {
    Utf8 => "utf8"
    Utf8Bom => "utf8-bom"
  }
}

///|
fn line_ending_from_label(label : String) -> @filesystem.LineEnding? {
  if label == "lf" {
    Some(@filesystem.Lf)
  } else if label == "crlf" {
    Some(@filesystem.CrLf)
  } else {
    None
  }
}

///|
fn line_ending_label(ending : @filesystem.LineEnding) -> String {
  match ending {
    Lf => "lf"
    CrLf => "crlf"
  }
}

///|
fn operation_state_label(state : OperationState) -> String {
  match state {
    Pending => "pending"
    Completed => "completed"
    Failed => "failed"
  }
}

///|
fn operation_state_from_label(label : String) -> OperationState? {
  if label == "pending" {
    Some(Pending)
  } else if label == "completed" {
    Some(Completed)
  } else if label == "failed" {
    Some(Failed)
  } else {
    None
  }
}

///|
pub fn draft_to_json(record : DraftRecord) -> String {
  let Revision(revision) = record.base_revision
  let obj : Map[String, Json] = Map([])
  obj["version"] = Json::number(1.0)
  obj["path"] = Json::string(record.path)
  obj["text"] = Json::string(record.text)
  obj["encoding"] = Json::string(encoding_label(record.encoding))
  obj["line_ending"] = Json::string(line_ending_label(record.line_ending))
  obj["base_revision"] = Json::string(revision.to_string())
  obj["saved_at_ms"] = Json::string(record.saved_at_ms.to_string())
  Json::object(obj).stringify(indent=2)
}

///|
pub fn operation_to_json(record : OperationRecord) -> String {
  let steps : Array[Json] = []
  for step in record.steps {
    let step_obj : Map[String, Json] = Map([])
    step_obj["from"] = Json::string(step.from)
    step_obj["to"] = Json::string(step.to)
    step_obj["phase"] = Json::string(step.phase)
    steps.push(Json::object(step_obj))
  }
  let obj : Map[String, Json] = Map([])
  obj["version"] = Json::number(1.0)
  obj["id"] = Json::string(record.id)
  obj["kind"] = Json::string(record.kind)
  obj["steps"] = Json::array(steps)
  obj["state"] = Json::string(operation_state_label(record.state))
  obj["created_at_ms"] = Json::string(record.created_at_ms.to_string())
  obj["error"] = Json::string(record.error)
  Json::object(obj).stringify(indent=2)
}

///|
pub fn parse_draft(json_text : String) -> DraftRecord? {
  let parsed = Some(@json.parse(json_text)) catch { _ => None }
  match parsed {
    Some(Json::Object(obj)) => {
      let path = json_field_string(obj, "path")
      let text = json_field_string(obj, "text")
      let encoding = json_field_string(obj, "encoding").bind(
        encoding_from_label,
      )
      let line_ending = json_field_string(obj, "line_ending").bind(
        line_ending_from_label,
      )
      let revision = json_field_u64(obj, "base_revision")
      let saved_at = json_field_i64(obj, "saved_at_ms")
      match (path, text, encoding, line_ending, revision, saved_at) {
        (
          Some(path),
          Some(text),
          Some(encoding),
          Some(line_ending),
          Some(revision),
          Some(saved_at),
        ) =>
          Some({
            path,
            text,
            encoding,
            line_ending,
            base_revision: Revision(revision),
            saved_at_ms: saved_at,
          })
        _ => None
      }
    }
    _ => None
  }
}

///|
pub fn parse_operation(json_text : String) -> OperationRecord? {
  let parsed = Some(@json.parse(json_text)) catch { _ => None }
  match parsed {
    Some(Json::Object(obj)) => {
      let id = json_field_string(obj, "id")
      let kind = json_field_string(obj, "kind")
      let state = json_field_string(obj, "state").bind(
        operation_state_from_label,
      )
      let created = json_field_i64(obj, "created_at_ms")
      let error = json_field_string(obj, "error")
      let steps : Array[OperationStep] = []
      let steps_ok = match obj.get("steps") {
        Some(Json::Array(items)) => {
          for item in items {
            match item {
              Json::Object(step_obj) => {
                let from = json_field_string(step_obj, "from")
                let to = json_field_string(step_obj, "to")
                let phase = json_field_string(step_obj, "phase")
                match (from, to, phase) {
                  (Some(from), Some(to), Some(phase)) =>
                    steps.push({ from, to, phase, })
                  _ => break
                }
              }
              _ => break
            }
          }
          true
        }
        _ => false
      }
      match (id, kind, state, created, error, steps_ok) {
        (Some(id), Some(kind), Some(state), Some(created), Some(error), true) =>
          Some({ id, kind, steps, state, created_at_ms: created, error, })
        _ => None
      }
    }
    _ => None
  }
}
