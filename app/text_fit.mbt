///|
/// Width budget for a column of `width` points at `size` points: the returned
/// unit is a tenth of the font size, which is close enough to the advance width
/// of a latin glyph to keep mixed Chinese/latin strings from bleeding out of
/// their column.
fn fit_budget(width : Double, size : Double) -> Int32 {
  (width / size * 10.0).to_int().max(0)
}

///|
/// MoUI text has no wrapping and no ellipsis, so a long string has to be
/// clipped before it reaches a row. `clean` also drops the syntax that reads as
/// noise when raw markdown source is shown as a one-line label.

///|
/// Advance width of one glyph in tenths of the font size. CJK is square; latin
/// runs a little over six tenths, counted as seven to clip on the safe side.
fn fit_glyph_cost(ch : Char, clean : Bool) -> Int32 {
  if clean && ch == ' ' {
    3
  } else if ch.is_ascii() {
    7
  } else {
    10
  }
}

///|
fn fit_text(text : String, budget : Int32, clean~ : Bool) -> String {
  let chars = text.to_array()
  let out : Array[Char] = []
  let costs : Array[Int32] = []
  // Latin glyphs run a little over six tenths of the font size, while CJK
  // glyphs are square. Counting them as 7 and 10 units errs on the side of
  // clipping early: a line that overflows its column is clipped mid-glyph by
  // the parent container, which looks worse than a shorter label.
  let mut used = 0
  let mut clipped = false
  let mut pending_space = false
  let mut at_token_start = true
  for i in 0..<chars.length() {
    let ch = chars[i]
    if clean && ch.is_ascii_whitespace() {
      if used > 0 {
        pending_space = true
      }
      continue
    }
    // Drop the syntax that survives from markdown source: inline code fences
    // and emphasis marks. Heading marks only count when they open a token and
    // are followed by a space or another "#", so "话题#3" and "C#" survive.
    if clean && (ch == '`' || ch == '*') {
      continue
    }
    if clean &&
      ch == '#' &&
      (at_token_start || pending_space) &&
      (i + 1 >= chars.length() || chars[i + 1] == '#' || chars[i + 1] == ' ') {
      continue
    }
    let cost = fit_glyph_cost(ch, clean)
    if used + cost > budget {
      clipped = true
      break
    }
    if pending_space {
      out.push(' ')
      costs.push(3)
      used = used + 3
      pending_space = false
    }
    out.push(ch)
    costs.push(cost)
    used = used + cost
    at_token_start = false
  }
  if clipped {
    // Reserve room for the ellipsis so the clipped line ends inside its column
    // instead of letting the parent cut the last glyph in half.
    while used + 10 > budget && out.length() > 0 {
      let _ = out.pop()
      match costs.pop() {
        Some(cost) => used = used - cost
        None => ()
      }
    }
    out.push('…')
  }
  String::from_array(out)
}

///|
/// Last path segment of a workspace-relative path.
fn file_name_of(path : String) -> String {
  let chars = path.to_array()
  let mut start = 0
  for i in 0..<chars.length() {
    if chars[i] == '/' {
      start = i + 1
    }
  }
  path[start:].to_owned()
}
