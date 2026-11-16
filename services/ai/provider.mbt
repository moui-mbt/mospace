///|
#derive(Eq, Debug, ToJson)
pub(all) enum AiError {
  NotConfigured
  Timeout
  Network(message~ : String)
  Http(status~ : Int32, message~ : String)
  InvalidResponse(message~ : String)
  Cancelled
}

///|
pub fn AiError::user_message(self : AiError) -> String {
  match self {
    NotConfigured => "尚未配置模型 endpoint、模型名或 API key。"
    Timeout => "模型请求超时。"
    Network(message~) => "网络错误：" + message
    Http(status~, message~) =>
      "模型返回 HTTP " + status.to_string() + "：" + message
    InvalidResponse(message~) => "无法解析模型响应：" + message
    Cancelled => "请求已取消。"
  }
}

///|
fn role_label(role : ChatRole) -> String {
  match role {
    System => "system"
    User => "user"
    Assistant => "assistant"
  }
}

///|
/// Build an OpenAI-compatible chat/completions request body.
///
/// The key never enters this JSON; it is carried only in the Authorization
/// header. The body is deterministic, which makes request-shape tests possible
/// without a network.
pub fn build_request_body(
  model : String,
  messages : Array[ChatMessage],
  json_mode : Bool,
  max_output_tokens : Int32,
) -> String {
  let message_json : Array[Json] = []
  for message in messages {
    let obj : Map[String, Json] = Map([])
    obj["role"] = Json::string(role_label(message.role))
    obj["content"] = Json::string(message.content)
    message_json.push(Json::object(obj))
  }
  let root : Map[String, Json] = Map([])
  root["model"] = Json::string(model)
  root["messages"] = Json::array(message_json)
  root["temperature"] = Json::number(0.2)
  if max_output_tokens > 0 {
    root["max_tokens"] = Json::number(max_output_tokens.to_double())
  }
  if json_mode {
    let format : Map[String, Json] = Map([])
    format["type"] = Json::string("json_object")
    root["response_format"] = Json::object(format)
  }
  Json::object(root).stringify()
}

///|
pub fn completion_url(endpoint : String) -> String {
  let mut base = endpoint.trim().to_owned()
  while base.length() > 0 && base.has_suffix("/") {
    base = base[:base.length() - 1].to_owned()
  }
  if base.has_suffix("/chat/completions") {
    base
  } else if base.has_suffix("/v1") {
    base + "/chat/completions"
  } else {
    base + "/v1/chat/completions"
  }
}

///|
fn response_field_string(obj : Map[String, Json], name : String) -> String? {
  match obj.get(name) {
    Some(Json::String(value)) => Some(value)
    _ => None
  }
}

///|
/// Extract the first assistant message from a chat/completions response.
/// Provider error payloads are surfaced with their message instead of being
/// reported as an empty answer.
pub fn parse_completion(text : String) -> Result[String, AiError] {
  let parsed = Some(@json.parse(text)) catch {
    _ =>
      return Err(AiError::InvalidResponse(message="response is not valid JSON"))
  }
  match parsed {
    Some(Json::Object(root)) => {
      match root.get("error") {
        Some(Json::Object(error_obj)) => {
          let message = response_field_string(error_obj, "message").unwrap_or(
            "provider error",
          )
          return Err(AiError::Http(status=200, message~))
        }
        _ => ()
      }
      match root.get("choices") {
        Some(Json::Array(choices)) =>
          if choices.length() == 0 {
            Err(AiError::InvalidResponse(message="choices is empty"))
          } else {
            match choices[0] {
              Json::Object(choice) =>
                match choice.get("message") {
                  Some(Json::Object(message)) =>
                    match response_field_string(message, "content") {
                      Some(content) => Ok(content)
                      None =>
                        Err(
                          AiError::InvalidResponse(
                            message="message.content is missing",
                          ),
                        )
                    }
                  _ =>
                    Err(AiError::InvalidResponse(message="message is missing"))
                }
              _ =>
                Err(AiError::InvalidResponse(message="choice is not an object"))
            }
          }
        _ => Err(AiError::InvalidResponse(message="choices is missing"))
      }
    }
    _ => Err(AiError::InvalidResponse(message="response root is not an object"))
  }
}

///|
/// Execute one non-streaming completion.
///
/// This is deliberately honest: the UI waits for the full response instead of
/// pretending to stream. Cancellation is checked before and after the request;
/// an in-flight HTTP request can only be aborted by the caller's task group.
pub async fn complete(
  config : ProviderConfig,
  messages : Array[ChatMessage],
  json_mode : Bool,
  should_cancel : () -> Bool,
) -> Result[String, AiError] {
  if !config.is_configured() {
    return Err(AiError::NotConfigured)
  }
  if should_cancel() {
    return Err(AiError::Cancelled)
  }
  let url = completion_url(config.endpoint)
  let body = build_request_body(
    config.model,
    messages,
    json_mode,
    config.max_output_tokens,
  )
  let headers : Map[@http.CaseInsensitiveString, String] = {
    "Content-Type": "application/json",
    "Authorization": "Bearer " + config.api_key,
  }
  let response = @async.with_timeout_opt(config.timeout_ms, () => {
    @http.post(url, body, headers~)
  })
  let (http_response, data) = match response {
    Some(pair) => pair
    None => return Err(AiError::Timeout)
  }
  if should_cancel() {
    return Err(AiError::Cancelled)
  }
  let text = @utf8.decode_lossy(data.binary(), ignore_bom=true)
  if http_response.code < 200 || http_response.code >= 300 {
    let message = match parse_completion(text) {
      Ok(_) => text[:500].to_owned()
      Err(AiError::Http(message~, ..)) => message
      Err(_) => text[:500].to_owned()
    }
    return Err(AiError::Http(status=http_response.code, message~))
  }
  parse_completion(text)
}
