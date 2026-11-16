///|
async test "drafts survive save, list and discard" {
  let root = @afs.tmpdir(prefix="mospace-draft-")
  let record : @recovery.DraftRecord = {
    path: "notes/设计.md",
    text: "# 草稿\n未保存内容",
    encoding: @filesystem.Utf8,
    line_ending: @filesystem.CrLf,
    base_revision: @domain.content_revision("# 旧内容"),
    saved_at_ms: 1000L,
  }
  @recovery.save_draft(root, record) catch {
    _ => fail("draft save failed")
  }
  let drafts = @recovery.list_drafts(root) catch {
    _ => fail("draft list failed")
  }
  assert_eq(drafts.length(), 1)
  assert_eq(drafts[0].path, "notes/设计.md")
  assert_eq(drafts[0].text, "# 草稿\n未保存内容")
  assert_eq(drafts[0].line_ending, @filesystem.CrLf)
  @recovery.discard_draft(root, record.path) catch {
    _ => fail("draft discard failed")
  }
  let after = @recovery.list_drafts(root) catch {
    _ => fail("draft list failed")
  }
  assert_eq(after.length(), 0)
}

///|
async test "operation journal tracks pending work" {
  let root = @afs.tmpdir(prefix="mospace-op-")
  let record = @recovery.new_operation(
    "op-1",
    "rename",
    [
      { from: "notes/a.md", to: "notes/b.md", phase: "file", },
      { from: "notes/c.md", to: "notes/c.md", phase: "reference", },
    ],
    2000L,
  )
  @recovery.begin_operation(root, record) catch {
    _ => fail("journal begin failed")
  }
  let pending = @recovery.list_pending_operations(root) catch {
    _ => fail("journal list failed")
  }
  assert_eq(pending.length(), 1)
  assert_eq(pending[0].steps.length(), 2)
  let completed = { ..record, state: @recovery.Completed, }
  @recovery.finish_operation(root, completed) catch {
    _ => fail("journal finish failed")
  }
  let after = @recovery.list_pending_operations(root) catch {
    _ => fail("journal list failed")
  }
  assert_eq(after.length(), 0)
}

///|
test "draft json parsing rejects corrupt input" {
  assert_true(@recovery.parse_draft("not json") is None)
  assert_true(@recovery.parse_operation("{}") is None)
  let record : @recovery.DraftRecord = {
    path: "a.md",
    text: "x",
    encoding: @filesystem.Utf8,
    line_ending: @filesystem.Lf,
    base_revision: @domain.Revision::zero(),
    saved_at_ms: 0L,
  }
  let encoded = @recovery.draft_to_json(record)
  println(encoded)
  match @recovery.parse_draft(encoded) {
    Some(decoded) => assert_eq(decoded, record)
    None => fail("roundtrip parse returned None")
  }
}
