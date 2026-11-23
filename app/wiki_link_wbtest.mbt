///|
/// Collect every wiki-tagged inline in a snapshot, so a wiring regression
/// (session not opting in, palette refresh dropping the option, or embeds/code
/// being tagged) fails loudly.
fn wiki_inlines(
  snapshot : @moui_richtext.MarkdownEditorSnapshot,
) -> Array[@moui_richtext.MarkdownInline] {
  let links : Array[@moui_richtext.MarkdownInline] = []
  for block in snapshot.blocks {
    for inline in block.block.inlines {
      if inline.wiki {
        links.push(inline)
      }
    }
  }
  links
}

///|
test "wiki targets resolve and decode through the app scheme" {
  let options = wiki_link_options().unwrap()
  assert_eq(options.resolve("产品设计"), "mospace-wiki:产品设计")
  assert_true(
    parse_wiki_link_url(options.resolve("notes/queue#目标"))
    is Some(("notes/queue", "目标")),
  )
  assert_true(
    parse_wiki_link_url("mospace-wiki:notes/a b.md")
    is Some(("notes/a b.md", "")),
  )
  assert_true(parse_wiki_link_url("notes/plain.md") is None)
}

///|
test "note sessions opt in to wiki links" {
  let snapshot = note_session("见 [[产品设计]] 与 [[notes/q|队列]]。").snapshot()
  let links = wiki_inlines(snapshot)
  assert_eq(links.length(), 2)
  assert_eq(links[0].text, "产品设计")
  assert_eq(links[0].target, Some("产品设计"))
  assert_eq(links[1].text, "队列")
  assert_eq(links[1].target, Some("notes/q"))
}

///|
test "wiki links stay off by default" {
  let snapshot = @moui_richtext.MarkdownDocumentSession::new("[[产品设计]]").snapshot()
  assert_eq(wiki_inlines(snapshot).length(), 0)
}

///|
test "fragment-only wiki links decode to same-note anchors" {
  let options = wiki_link_options().unwrap()
  let snapshot = note_session("[[#目标]]").snapshot()
  let links = wiki_inlines(snapshot)
  assert_eq(links.length(), 1)
  assert_eq(links[0].target, Some("#目标"))
  assert_true(
    parse_wiki_link_url(options.resolve(links[0].target.unwrap()))
    is Some(("", "目标")),
  )
}

///|
test "embeds and code spans stay literal" {
  let snapshot = note_session("[[a]] ![[pic.png]] \u{60}[[code]]\u{60}").snapshot()
  assert_eq(wiki_inlines(snapshot).length(), 1)
}

///|
test "palette refresh keeps wiki links" {
  let sessions : Map[String, @moui_richtext.MarkdownDocumentSession] = Map([])
  sessions["a.md"] = note_session("[[设计]]")
  refresh_note_palettes(sessions)
  let snapshot = sessions.get("a.md").unwrap().snapshot()
  assert_eq(wiki_inlines(snapshot).length(), 1)
}

///|
test "wiki alias survives incremental edits" {
  let before = "前 [[notes/q|队列]] 后\n"
  let after = "前 [[notes/q|队列改]] 后\n"
  let session = note_session(before)
  let transaction = @moui_richtext.MarkdownEditTransaction::from_sources(
    before, after,
  )
  let next = session.apply(transaction)
  assert_eq(next.source(), after)
  let snapshot = next.snapshot()
  let links = wiki_inlines(snapshot)
  assert_eq(links.length(), 1)
  assert_eq(links[0].text, "队列改")
  assert_eq(links[0].target, Some("notes/q"))
}
