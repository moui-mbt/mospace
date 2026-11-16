///|
#derive(Eq, Debug, ToJson)
pub(all) enum ChatRole {
  System
  User
  Assistant
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct ChatMessage {
  role : ChatRole
  content : String
}

///|
pub fn ChatMessage::system(content : String) -> ChatMessage {
  { role: System, content, }
}

///|
pub fn ChatMessage::user(content : String) -> ChatMessage {
  { role: User, content, }
}

///|
pub fn ChatMessage::assistant(content : String) -> ChatMessage {
  { role: Assistant, content, }
}

///|
/// Provider settings. The API key is intentionally excluded from `ToJson` and
/// from log/error rendering; callers keep it in the credential store or an
/// in-memory session value.
#derive(Debug)
pub(all) struct ProviderConfig {
  mut endpoint : String
  mut model : String
  mut api_key : String
  mut timeout_ms : Int32
  mut max_output_tokens : Int32
}

///|
pub fn ProviderConfig::is_configured(self : ProviderConfig) -> Bool {
  self.endpoint != "" && self.model != "" && self.api_key != ""
}

///|
#derive(Eq, Debug, ToJson)
pub(all) enum AiStatus {
  Idle
  Running
  Completed
  Failed
  Cancelled
}

///|
#derive(Debug)
pub(all) struct AiSession {
  mut status : AiStatus
  mut request_id : UInt64
  mut text : String
  mut error : String
  mut cancel_requested : Bool
}

///|
pub fn AiSession::new() -> AiSession {
  { status: Idle, request_id: 0, text: "", error: "", cancel_requested: false, }
}

///|
/// Start a new request. Any previous in-flight request is superseded: its id
/// no longer matches and all of its events are rejected.
pub fn AiSession::start(self : AiSession, request_id : UInt64) -> Unit {
  self.status = Running
  self.request_id = request_id
  self.text = ""
  self.error = ""
  self.cancel_requested = false
}

///|
pub fn AiSession::is_current(self : AiSession, request_id : UInt64) -> Bool {
  self.status is Running &&
  !self.cancel_requested &&
  self.request_id == request_id
}

///|
pub fn AiSession::accept_delta(
  self : AiSession,
  request_id : UInt64,
  delta : String,
) -> Bool {
  if !self.is_current(request_id) {
    return false
  }
  self.text = self.text + delta
  true
}

///|
pub fn AiSession::complete(
  self : AiSession,
  request_id : UInt64,
  text : String,
) -> Bool {
  if !self.is_current(request_id) {
    return false
  }
  self.text = text
  self.status = Completed
  true
}

///|
pub fn AiSession::fail(
  self : AiSession,
  request_id : UInt64,
  message : String,
) -> Bool {
  if !self.is_current(request_id) {
    return false
  }
  self.status = Failed
  self.error = message
  false
}

///|
/// Request cancellation. The status becomes `Cancelled` immediately and the
/// text produced so far is kept for display, but no late event may append or
/// complete the answer.
pub fn AiSession::cancel(self : AiSession) -> Unit {
  if self.status is Running {
    self.status = Cancelled
    self.cancel_requested = true
  }
}

///|
pub fn AiSession::is_terminal(self : AiSession) -> Bool {
  match self.status {
    Completed | Failed | Cancelled | Idle => true
    Running => false
  }
}
