///|
/// File-service failures are explicit so the UI can distinguish a permission
/// problem from a content conflict and never claim a failed write succeeded.
#derive(Debug)
pub(all) suberror FsError {
  InvalidUtf8(message~ : String)
  IoFailed(operation~ : String, path~ : String, reason~ : String)
  OutsideWorkspace(path~ : String)
  Conflict(path~ : String, reason~ : String)
  TargetExists(path~ : String)
}

///|
#derive(Eq, Debug, ToJson, FromJson)
pub(all) enum TextEncoding {
  Utf8
  Utf8Bom
}

///|
#derive(Eq, Debug, ToJson, FromJson)
pub(all) enum LineEnding {
  Lf
  CrLf
}

///|
#derive(Eq, Debug, ToJson)
pub(all) struct DecodedText {
  text : String
  encoding : TextEncoding
  line_ending : LineEnding
  had_lone_cr : Bool
}

///|
/// Detect a UTF-8 BOM. BOM bytes are not part of the text identity.
pub fn has_utf8_bom(bytes : BytesView) -> Bool {
  bytes.length() >= 3 &&
  bytes[0] == b'\xEF' &&
  bytes[1] == b'\xBB' &&
  bytes[2] == b'\xBF'
}

///|
/// Decode a text file strictly. Invalid UTF-8 is reported instead of being
/// silently replaced, because saving a lossy decode would destroy content.
pub fn decode_text(bytes : Bytes) -> DecodedText raise FsError {
  let view : BytesView = bytes[:]
  let bom = has_utf8_bom(view)
  let payload = if bom { view[3:] } else { view }
  let text = @utf8.decode(payload) catch {
    _ => raise FsError::InvalidUtf8(message="file is not valid UTF-8")
  }
  let (normalized, eol, lone_cr) = normalize_line_endings(text)
  {
    text: normalized,
    encoding: if bom {
      Utf8Bom
    } else {
      Utf8
    },
    line_ending: eol,
    had_lone_cr: lone_cr,
  }
}

///|
/// Normalize CRLF and lone CR to LF and report the dominant on-disk ending.
/// A file that mixes endings is normalized for editing; `had_lone_cr` tells
/// the session that a byte-exact round trip is not possible without choosing
/// one ending.
pub fn normalize_line_endings(text : String) -> (String, LineEnding, Bool) {
  let chars = text.to_array()
  let out = StringBuilder()
  let mut crlf = 0
  let mut lf = 0
  let mut lone_cr = false
  let mut i = 0
  while i < chars.length() {
    let ch = chars[i]
    if ch == '\r' {
      if i + 1 < chars.length() && chars[i + 1] == '\n' {
        crlf = crlf + 1
        out.write_char('\n')
        i = i + 2
      } else {
        lone_cr = true
        out.write_char('\n')
        i = i + 1
      }
    } else {
      if ch == '\n' {
        lf = lf + 1
      }
      out.write_char(ch)
      i = i + 1
    }
  }
  let eol = if crlf > lf { CrLf } else { Lf }
  (out.to_string(), eol, lone_cr)
}

///|
/// Encode editor text (always LF internally) back to the recorded on-disk
/// encoding and line ending.
pub fn encode_text(
  text : String,
  encoding : TextEncoding,
  line_ending : LineEnding,
) -> Bytes {
  let body = if line_ending == Lf {
    text
  } else {
    let out = StringBuilder()
    for ch in text {
      if ch == '\n' {
        out.write_char('\r')
      }
      out.write_char(ch)
    }
    out.to_string()
  }
  let bytes = @utf8.encode(body)
  if encoding == Utf8Bom {
    Bytes::from_array([b'\xEF', b'\xBB', b'\xBF']) + bytes
  } else {
    bytes
  }
}

///|
/// Decode UTF-8 for a read-only viewer where replacement characters are
/// acceptable because the file will never be written back through this path.
pub fn decode_text_lossy(bytes : Bytes) -> String {
  @utf8.decode_lossy(bytes[:], ignore_bom=false)
}

///|
pub impl Show for FsError with fn to_string(self) -> String {
  match self {
    InvalidUtf8(message~) => message
    IoFailed(operation~, path~, reason~) =>
      operation + " " + path + ": " + reason
    OutsideWorkspace(path~) => "outside workspace: " + path
    Conflict(path~, reason~) => "conflict " + path + ": " + reason
    TargetExists(path~) => "target exists: " + path
  }
}
