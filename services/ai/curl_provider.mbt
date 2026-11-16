///|
#borrow(url, headers_path, body_path, out_path)
extern "C" fn mospace_curl_post(
  url : Bytes,
  headers_path : Bytes,
  body_path : Bytes,
  out_path : Bytes,
  timeout_seconds : Int32,
) -> Int32 = "mospace_curl_post"

///|
fn c_string(value : String) -> Bytes {
  @utf8.encode(value) + Bytes::make(1, b'\x00')
}

///|
fn temp_base() -> String {
  @env.get_env_var("TMPDIR").unwrap_or("/tmp")
}

///|
/// Synchronous OpenAI-compatible request used by the UI.
///
/// The window update path is synchronous, so the MVP uses a short-lived curl
/// child process instead of pretending an async worker callback is live. The
/// call blocks the UI for the request duration; this is an explicit tradeoff
/// recorded in the verification notes. Async HTTP remains the preferred path
/// for future worker integration.
pub fn complete_sync(
  config : ProviderConfig,
  messages : Array[ChatMessage],
  json_mode : Bool,
) -> Result[String, AiError] {
  if !config.is_configured() {
    return Err(AiError::NotConfigured)
  }
  let nonce = @env.now().to_string()
  let base = temp_base() + "/mospace-ai-" + nonce
  let body_path = base + "-body.json"
  let headers_path = base + "-headers.txt"
  let out_path = base + "-out.json"
  let body = build_request_body(
    config.model,
    messages,
    json_mode,
    config.max_output_tokens,
  )
  let headers = "Content-Type: application/json\nAuthorization: Bearer " +
    config.api_key +
    "\n"
  @xfs.write_string_to_file(body_path, body) catch {
    err => {
      let reason = match err {
        @xfs.IOError(message) => message
      }
      return Err(
        AiError::Network(message="cannot write request body: " + reason),
      )
    }
  }
  @xfs.write_string_to_file(headers_path, headers) catch {
    err => {
      let reason = match err {
        @xfs.IOError(message) => message
      }
      return Err(AiError::Network(message="cannot write headers: " + reason))
    }
  }
  let timeout = (config.timeout_ms / 1000).max(1)
  let status = mospace_curl_post(
    c_string(completion_url(config.endpoint)),
    c_string(headers_path),
    c_string(body_path),
    c_string(out_path),
    timeout,
  )
  let response = @xfs.read_file_to_string(out_path) catch { _ => "" }
  @xfs.remove_file(body_path) catch {
    _ => ()
  }
  @xfs.remove_file(headers_path) catch {
    _ => ()
  }
  @xfs.remove_file(out_path) catch {
    _ => ()
  }
  if status != 0 {
    return Err(
      AiError::Network(message="curl exited with status " + status.to_string()),
    )
  }
  parse_completion(response)
}
