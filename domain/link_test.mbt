///|
test "resource classification" {
  assert_eq(@domain.classify_path("notes/设计.md"), @domain.Markdown)
  assert_eq(@domain.classify_path("src/main.mbt"), @domain.Code)
  assert_eq(@domain.classify_path("assets/图.PNG"), @domain.Image)
  assert_eq(@domain.classify_path("notes/readme.txt"), @domain.Text)
  assert_eq(@domain.classify_path("docs/spec.pdf"), @domain.Attachment)
  assert_eq(@domain.classify_path("LICENSE"), @domain.Unknown)
  assert_true(@domain.is_textual(@domain.Markdown))
  assert_false(@domain.is_textual(@domain.Attachment))
}

///|
test "content revision is stable and changes with text" {
  let a = @domain.content_revision("hello")
  let b = @domain.content_revision("hello")
  let c = @domain.content_revision("hello!")
  assert_eq(a, b)
  assert_true(a != c)
  assert_eq(@domain.Revision::zero().is_zero(), true)
  assert_eq(@domain.fingerprint_text("你好").length, 2)
}

///|
test "wiki link body parsing" {
  let (target, fragment, label) = @domain.parse_wikilink_body(
    "notes/设计#保存流程|设计",
  )
  assert_eq(target, "notes/设计")
  assert_eq(fragment, "保存流程")
  assert_eq(label, "设计")
  let (target2, fragment2, label2) = @domain.parse_wikilink_body("  API  ")
  assert_eq(target2, "API")
  assert_eq(fragment2, "")
  assert_eq(label2, "")
}

///|
test "heading slugs and duplicates" {
  assert_eq(@domain.heading_slug("Hello World"), "hello-world")
  assert_eq(@domain.heading_slug("保存 流程"), "保存-流程")
  assert_eq(@domain.heading_slug("A_B-c"), "a_b-c")
  assert_eq(@domain.heading_slug("!!!"), "section")
  let slugs = @domain.heading_slugs(["Intro", "Intro", "API 设计"])
  assert_eq(slugs, ["intro", "intro-1", "api-设计"])
  assert_true(@domain.fragment_matches(slugs, "intro-1"))
  assert_false(@domain.fragment_matches(slugs, "missing"))
  assert_true(@domain.fragment_matches(slugs, ""))
}

///|
test "wiki links resolve unique stems and reject ambiguity" {
  let ctx = @domain.ResolveContext::new(
    ["notes/API.md", "notes/设计.md", "notes/other/API.md", "src/main.mbt"],
    Map([]),
  )
  let ok = @domain.resolve_link(
    "notes/home.md",
    @domain.Wiki,
    "设计",
    "保存流程",
    ctx,
  )
  assert_eq(ok.status, @domain.Resolved)
  assert_eq(ok.path, "notes/设计.md")
  assert_eq(ok.fragment, "保存流程")

  let ambiguous = @domain.resolve_link(
    "notes/home.md",
    @domain.Wiki,
    "API",
    "",
    ctx,
  )
  assert_eq(ambiguous.status, @domain.Ambiguous)
  assert_eq(ambiguous.candidates.length(), 2)

  let missing = @domain.resolve_link(
    "notes/home.md",
    @domain.Wiki,
    "不存在",
    "",
    ctx,
  )
  assert_eq(missing.status, @domain.Missing)

  let by_path = @domain.resolve_link(
    "notes/home.md",
    @domain.Wiki,
    "notes/other/API",
    "",
    ctx,
  )
  assert_eq(by_path.status, @domain.Resolved)
  assert_eq(by_path.path, "notes/other/API.md")
}

///|
test "markdown relative links resolve against the source directory" {
  let ctx = @domain.ResolveContext::new(
    ["notes/a.md", "notes/sub/b.md", "assets/图.png"],
    Map([]),
  )
  let sibling = @domain.resolve_link(
    "notes/sub/b.md",
    @domain.Markdown,
    "../a.md",
    "目标",
    ctx,
  )
  assert_eq(sibling.status, @domain.Resolved)
  assert_eq(sibling.path, "notes/a.md")
  assert_eq(sibling.fragment, "目标")

  let extensionless = @domain.resolve_link(
    "notes/sub/b.md",
    @domain.Markdown,
    "../a",
    "",
    ctx,
  )
  assert_eq(extensionless.status, @domain.Resolved)
  assert_eq(extensionless.path, "notes/a.md")

  let external = @domain.resolve_link(
    "notes/a.md",
    @domain.Markdown,
    "https://example.com",
    "",
    ctx,
  )
  assert_eq(external.status, @domain.External)

  let anchor = @domain.resolve_link(
    "notes/a.md",
    @domain.Anchor,
    "#本地",
    "",
    ctx,
  )
  assert_eq(anchor.status, @domain.Resolved)
  assert_eq(anchor.path, "notes/a.md")
}

///|
test "aliases participate in resolution" {
  let aliases : Map[String, Array[String]] = Map([])
  aliases["设计记录"] = ["notes/design.md"]
  let ctx = @domain.ResolveContext::new(["notes/design.md"], aliases)
  let result = @domain.resolve_link(
    "notes/a.md",
    @domain.Wiki,
    "设计记录",
    "",
    ctx,
  )
  assert_eq(result.status, @domain.Resolved)
  assert_eq(result.path, "notes/design.md")
}

///|
test "link formatting round trips" {
  assert_eq(
    @domain.format_wikilink("notes/设计", fragment="流程", label="设计"),
    "[[notes/设计#流程|设计]]",
  )
  assert_eq(
    @domain.format_markdown_link("图", "../assets/a b.png"),
    "[图](../assets/a%20b.png)",
  )
}
