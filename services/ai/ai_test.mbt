///|
test "ai session rejects late and superseded events" {
  let session = @ai.AiSession::new()
  session.start(1UL)
  assert_true(session.accept_delta(1UL, "hello"))
  assert_eq(session.text, "hello")
  // A superseded request cannot append.
  session.start(2UL)
  assert_false(session.accept_delta(1UL, " late"))
  assert_true(session.accept_delta(2UL, "new"))
  assert_eq(session.text, "new")
  assert_true(session.complete(2UL, "final"))
  assert_eq(session.status, @ai.Completed)
  assert_false(session.accept_delta(2UL, "after"))
}

///|
test "cancellation keeps partial text but blocks completion" {
  let session = @ai.AiSession::new()
  session.start(7UL)
  ignore(session.accept_delta(7UL, "partial"))
  session.cancel()
  assert_eq(session.status, @ai.Cancelled)
  assert_eq(session.text, "partial")
  assert_false(session.complete(7UL, "late final"))
  assert_false(session.accept_delta(7UL, "late delta"))
  assert_eq(session.status, @ai.Cancelled)
}

///|
test "citation extraction and validation" {
  let answer = "保存流程需要原子写入 [src:S1]，冲突时提示 [src:S2] 与未知 [src:S9]。"
  let ids = @ai.extract_citations(answer)
  assert_eq(ids, ["S1", "S2", "S9"])
  let report = @ai.validate_citations(answer, ["S1", "S2", "S3"])
  assert_eq(report.cited, ["S1", "S2", "S9"])
  assert_eq(report.unknown, ["S9"])
  assert_eq(report.unused, ["S3"])
}

///|
test "context respects the character budget and marks omissions" {
  let snippets : Array[@ai.SourceSnippet] = [
    {
      id: "S1",
      path: "a.md",
      revision: @domain.content_revision("a"),
      from: 0,
      to: 1,
      excerpt: "aaaa",
      digest: "1",
    },
    {
      id: "S2",
      path: "b.md",
      revision: @domain.content_revision("b"),
      from: 0,
      to: 1,
      excerpt: "bbbb",
      digest: "2",
    },
  ]
  let bundle = @ai.build_context(snippets, 200)
  assert_eq(bundle.included.length(), 2)
  let tight = @ai.build_context(snippets, 40)
  assert_eq(tight.included.length(), 0)
  assert_eq(tight.omitted, 2)
  assert_true(tight.text == "")
}

///|
test "provider request shape and completion parsing" {
  let body = @ai.build_request_body(
    "test-model",
    [@ai.ChatMessage::system("sys"), @ai.ChatMessage::user("hi")],
    false,
    128,
  )
  assert_true(body.contains("\"model\":\"test-model\""))
  assert_true(body.contains("\"role\":\"system\""))
  assert_true(body.contains("\"max_tokens\":128"))
  let parsed = @ai.parse_completion(
    (
      #|{"choices":[{"message":{"role":"assistant","content":"你好"}}]}
    ),
  )
  assert_eq(parsed, Ok("你好"))
  let failed = @ai.parse_completion("{\"error\":{\"message\":\"bad key\"}}")
  assert_true(failed is Err(_))
  assert_eq(
    @ai.completion_url("http://localhost:1234"),
    "http://localhost:1234/v1/chat/completions",
  )
  assert_eq(
    @ai.completion_url("https://api.example.com/v1"),
    "https://api.example.com/v1/chat/completions",
  )
}

///|
test "proposal application checks revision and range" {
  let revision = @domain.content_revision("hello world")
  let proposal : @ai.EditProposal = {
    kind: @ai.ReplaceSelection,
    target_path: "a.md",
    base_revision: revision,
    from: 6,
    to: 11,
    text: "MoSpace",
    sources: [],
  }
  let applied = @ai.apply_proposal("hello world", revision, proposal)
  assert_eq(applied, @ai.Applied(text="hello MoSpace", caret=13))
  let stale = @ai.apply_proposal(
    "hello world!",
    @domain.content_revision("hello world!"),
    proposal,
  )
  assert_eq(stale, @ai.StaleRevision)
  let bad : @ai.EditProposal = { ..proposal, from: 20, to: 30, }
  assert_eq(@ai.apply_proposal("hello world", revision, bad), @ai.InvalidRange)
}

///|
test "source retrieval returns bounded excerpts with ids" {
  let index = @index.SearchIndex::new()
  let text = "# 保存\n\n原子写入需要临时文件和 rename。"
  index.upsert(
    @index.extract_markdown(
      "notes/设计.md",
      text,
      @domain.content_revision(text),
    ),
  )
  let snippets = @ai.collect_sources(index, "原子写入", 3, 20, 60)
  assert_eq(snippets.length(), 1)
  assert_eq(snippets[0].id, "S1")
  assert_eq(snippets[0].path, "notes/设计.md")
  assert_true(snippets[0].excerpt.contains("原子写入"))
  assert_true(snippets[0].from <= snippets[0].to)
}

///|
/// Opt-in real HTTP probe. Run with MOSPACE_AI_PROBE=1 against a local
/// OpenAI-compatible fixture; normal test runs skip it.
async test "live provider probe" {
  let enabled = @env.get_env_var("MOSPACE_AI_PROBE").unwrap_or("") == "1"
  if !enabled {
    return
  }
  let config : @ai.ProviderConfig = {
    endpoint: "http://127.0.0.1:8765",
    model: "test-model",
    api_key: "test-key",
    timeout_ms: 5000,
    max_output_tokens: 128,
  }
  let result = @ai.complete(
    config,
    [@ai.ChatMessage::user("保存流程是什么？")],
    false,
    () => false,
  )
  match result {
    Ok(text) => assert_true(text.contains("保存流程"))
    Err(error) => fail("live provider failed: \{Repr(error)}")
  }
}

///|
test "chinese question falls back to fragment retrieval" {
  let index = @index.SearchIndex::new()
  let text = "# 设计\n\n保存流程需要原子写入。"
  index.upsert(
    @index.extract_markdown(
      "notes/设计.md",
      text,
      @domain.content_revision(text),
    ),
  )
  let snippets = @ai.collect_sources(
    index, "保存流程是什么？", 3, 20, 60,
  )
  assert_true(snippets.length() >= 1)
  assert_eq(snippets[0].path, "notes/设计.md")
}

///|
test "source appendix keeps durable links" {
  let snippet : @ai.SourceSnippet = {
    id: "S1",
    path: "notes/设计.md",
    revision: @domain.content_revision("# 设计"),
    from: 0,
    to: 4,
    excerpt: "# 设计",
    digest: "",
  }
  let appendix = @ai.render_source_appendix([snippet])
  assert_true(appendix.contains("## 来源"))
  assert_true(appendix.contains("notes/设计.md"))
  assert_true(appendix.contains("`S1`"))
}
