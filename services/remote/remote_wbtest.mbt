///|
test "a remote path is single-quoted for the remote shell" {
  assert_eq(shell_quote("/srv/notes"), "'/srv/notes'")
  // One single quote is closed, escaped and reopened: the text stays literal.
  assert_eq(shell_quote("/srv/o'neil"), "'/srv/o'\\''neil'")
}

///|
test "the up action stops at the remote filesystem root" {
  assert_eq(parent_path("/srv/notes/a.md"), "/srv/notes")
  assert_eq(parent_path("/srv"), "/")
  assert_eq(parent_path("/"), "")
  assert_eq(parent_path(""), "")
  assert_eq(parent_path("/srv/notes/"), "/srv")
  assert_eq(parent_path("notes/a.md"), "notes")
  assert_eq(parent_path("a.md"), "")
}

///|
test "a remote write stages beside the target and keeps the path literal" {
  let command = write_command("/srv/o'neil/app.sh")
  assert_true(command.has_prefix("sh -c '"))
  assert_true(command.contains("'\\''neil"))
  assert_true(command.contains("tmp=$1.mosp-$$"))
  assert_true(command.contains("cat > \"$tmp\" && mv \"$tmp\" \"$1\""))
}

///|
test "a listing marks directories and drops the dot entries" {
  let entries = parse_listing(
    "/srv", "./\r\n../\r\narchive/\r\nnotes/\r\nREADME.md\r\n",
  )
  assert_eq(entries.length(), 3)
  assert_eq(entries[0].name, "archive")
  assert_true(entries[0].is_dir)
  assert_eq(entries[0].path, "/srv/archive")
  assert_eq(entries[1].name, "notes")
  assert_true(entries[1].is_dir)
  assert_eq(entries[2].name, "README.md")
  assert_false(entries[2].is_dir)
  assert_eq(entries[2].path, "/srv/README.md")
}
