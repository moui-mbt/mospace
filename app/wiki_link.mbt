///|
/// Scheme prefix the app injects into `MarkdownWikiLinkOptions`. `moui_richtext`
/// never hard-codes a wiki prefix: it applies this scheme only when a wiki
/// target leaves the library, and the app decodes it back into a note target
/// plus `#heading` fragment.
const WIKI_SCHEME_PREFIX : String = "mospace-wiki:"

///|
fn drop_chars(text : String, count : Int32) -> String {
  let chars = text.to_array()
  if count >= chars.length() {
    return ""
  }
  String::from_array(chars[count:])
}

///|
/// Decode a click destination resolved by `MarkdownWikiLinkOptions::resolve`
/// back into a wiki target and fragment.
fn parse_wiki_link_url(url : String) -> (String, String)? {
  if !url.has_prefix(WIKI_SCHEME_PREFIX) {
    return None
  }
  let encoded = drop_chars(url, WIKI_SCHEME_PREFIX.to_array().length())
  let decoded = @domain.percent_decode(encoded)
  let (target, fragment) = @domain.split_fragment(decoded)
  Some((target.trim().to_owned(), fragment.trim().to_owned()))
}
