///|
test "wiki links become viewer links with encoded targets" {
  assert_eq(
    display_source_with_wikilinks("见 [[产品设计]]。"),
    "见 [产品设计](mospace-wiki:产品设计)。",
  )
  assert_eq(
    display_source_with_wikilinks("[[notes/queue|队列]]"),
    "[队列](mospace-wiki:notes/queue)",
  )
  assert_eq(
    display_source_with_wikilinks("[[notes/queue#目标]]"),
    "[notes/queue#目标](mospace-wiki:notes/queue%23目标)",
  )
}

///|
test "wiki target round trips through the viewer scheme" {
  assert_true(
    parse_wiki_link_url(wiki_link_url("notes/a b.md", "目标"))
    is Some(("notes/a b.md", "目标")),
  )
  assert_true(
    parse_wiki_link_url(wiki_link_url("notes/(草稿).md", ""))
    is Some(("notes/(草稿).md", "")),
  )
  assert_true(parse_wiki_link_url("notes/plain.md") is None)
}

///|
test "code spans keep wiki markup literal" {
  assert_eq(
    display_source_with_wikilinks("\u{60}[[x]]\u{60} 与 [[x]]"),
    "\u{60}[[x]]\u{60} 与 [x](mospace-wiki:x)",
  )
  let fenced = "\u{60}\u{60}\u{60}mbt\nlet x = [[x]]\n\u{60}\u{60}\u{60}\n[[x]]"
  assert_eq(
    display_source_with_wikilinks(fenced),
    "\u{60}\u{60}\u{60}mbt\nlet x = [[x]]\n\u{60}\u{60}\u{60}\n[x](mospace-wiki:x)",
  )
}

///|
test "embeds and empty targets stay untouched" {
  assert_eq(display_source_with_wikilinks("![[pic.png]]"), "![[pic.png]]")
  assert_eq(display_source_with_wikilinks("[[#目标]]"), "[[#目标]]")
  assert_eq(
    display_source_with_wikilinks("[[a]] [[b|c]]"),
    "[a](mospace-wiki:a) [c](mospace-wiki:b)",
  )
}
