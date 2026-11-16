///|
test "workspace ignore rules" {
  assert_true(@domain.glob_match("node_modules", "node_modules"))
  assert_true(@domain.glob_match("node_modules", "apps/web/node_modules"))
  assert_true(@domain.glob_match("*.tmp", "notes/a.tmp"))
  assert_false(@domain.glob_match("*.tmp", "notes/sub/a.tmp.md"))
  assert_true(@domain.glob_match("notes/**", "notes/sub/a.md"))
  assert_true(@domain.glob_match("**/draft.md", "notes/sub/draft.md"))
  assert_false(@domain.glob_match("notes/*", "notes/sub/a.md"))
}

///|
test "workspace scan policy" {
  let config = @domain.WorkspaceConfig::default()
  assert_false(@domain.should_descend(".git", config, true))
  assert_false(@domain.should_descend("node_modules", config, true))
  assert_false(@domain.should_descend(".hidden", config, false))
  assert_true(@domain.should_descend(".hidden", config, true))
  assert_true(@domain.should_descend("notes", config, false))
  assert_false(@domain.should_include_file(".env", config, false))
  assert_true(@domain.should_include_file("notes/a.md", config, false))
  assert_true(@domain.is_internal_path(".mospace/workspace.json"))
  assert_true(@domain.is_internal_path("notes/.mospace/cache"))
  assert_false(@domain.is_internal_path("notes/.hidden"))
}
