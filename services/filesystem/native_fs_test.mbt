///|
async test "atomic save round trips and creates parent directories" {
  let root = @afs.tmpdir(prefix="mospace-fs-roundtrip-")
  let first = @filesystem.write_text_atomic(
    root,
    "notes/设计.md",
    "# 标题\n正文\n",
    @filesystem.Utf8,
    @filesystem.Lf,
    @domain.Revision::zero(),
  ) catch {
    _ => fail("atomic save failed")
  }
  assert_true(first.wrote)
  let loaded = @filesystem.load_text_file(root, "notes/设计.md") catch {
    _ => fail("load failed")
  }
  assert_eq(loaded.text, "# 标题\n正文\n")
  assert_eq(loaded.revision, first.revision)
  assert_eq(loaded.encoding, @filesystem.Utf8)
  assert_eq(loaded.line_ending, @filesystem.Lf)
}

///|
async test "atomic save rejects a changed disk and reports unchanged" {
  let root = @afs.tmpdir(prefix="mospace-fs-conflict-")
  let first = @filesystem.write_text_atomic(
    root,
    "a.md",
    "one",
    @filesystem.Utf8,
    @filesystem.Lf,
    @domain.Revision::zero(),
  ) catch {
    err => {
      println("initial save failed: \{Repr(err)}")
      fail("initial save failed")
    }
  }
  // Same content: no rewrite.
  let same = @filesystem.write_text_atomic(
    root,
    "a.md",
    "one",
    @filesystem.Utf8,
    @filesystem.Lf,
    first.revision,
  ) catch {
    _ => fail("same-content save failed")
  }
  assert_false(same.wrote)
  // A different disk revision must conflict.
  try {
    ignore(
      @filesystem.write_text_atomic(
        root,
        "a.md",
        "two",
        @filesystem.Utf8,
        @filesystem.Lf,
        @domain.Revision::zero(),
      ),
    )
    fail("expected a conflict")
  } catch {
    @filesystem.FsError::Conflict(_) => ()
    _ => fail("unexpected error kind")
  }
  let disk = @filesystem.load_text_file(root, "a.md") catch {
    _ => fail("load failed")
  }
  assert_eq(disk.text, "one")
}

///|
async test "crlf and bom survive an atomic save" {
  let root = @afs.tmpdir(prefix="mospace-fs-encoding-")
  let source = "a\nb\n"
  let saved = @filesystem.write_text_atomic(
    root,
    "crlf.md",
    source,
    @filesystem.Utf8Bom,
    @filesystem.CrLf,
    @domain.Revision::zero(),
  ) catch {
    _ => fail("save failed")
  }
  ignore(saved)
  let bytes = @filesystem.read_binary(root, "crlf.md") catch {
    _ => fail("read failed")
  }
  assert_true(@filesystem.has_utf8_bom(bytes[:]))
  let loaded = @filesystem.load_text_file(root, "crlf.md") catch {
    _ => fail("load failed")
  }
  assert_eq(loaded.encoding, @filesystem.Utf8Bom)
  assert_eq(loaded.line_ending, @filesystem.CrLf)
  assert_eq(loaded.text, source)
}

///|
async test "trash moves a file without leaving the original" {
  let root = @afs.tmpdir(prefix="mospace-fs-trash-")
  ignore(
    @filesystem.write_text_atomic(
      root,
      "notes/a.md",
      "x",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("save failed")
    },
  )
  let trashed = @filesystem.move_to_trash(root, "notes/a.md", "20260101-000000") catch {
    _ => fail("trash failed")
  }
  assert_eq(trashed, ".mospace/trash/20260101-000000/notes/a.md")
  assert_false(@filesystem.file_exists(root, "notes/a.md"))
  assert_true(@filesystem.file_exists(root, trashed))
}

///|
async test "directory listing honors ignore policy" {
  let root = @afs.tmpdir(prefix="mospace-fs-list-")
  @afs.mkdir(root + "/notes", recursive=true)
  @afs.mkdir(root + "/node_modules/dep", recursive=true)
  ignore(
    @filesystem.write_text_atomic(
      root,
      "notes/a.md",
      "x",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("save failed")
    },
  )
  let entries = @filesystem.list_directory(
    root,
    "",
    @domain.WorkspaceConfig::default(),
    false,
  ) catch {
    _ => fail("list failed")
  }
  let names : Array[String] = []
  for entry in entries {
    names.push(entry.name)
  }
  assert_true(names.contains("notes"))
  assert_false(names.contains("node_modules"))
}

///|
async test "atomic sync save replaces content and rejects conflicts" {
  let root = @afs.tmpdir(prefix="mospace-atomic-sync-")
  let first = @filesystem.write_text_atomic_sync(
    root,
    "notes/a.md",
    "one",
    @filesystem.Utf8,
    @filesystem.Lf,
    @domain.Revision::zero(),
  ) catch {
    _ => fail("atomic sync save failed")
  }
  assert_true(first.wrote)
  let loaded = @filesystem.load_text_file_sync(root, "notes/a.md") catch {
    _ => fail("load failed")
  }
  assert_eq(loaded.text, "one")
  try {
    ignore(
      @filesystem.write_text_atomic_sync(
        root,
        "notes/a.md",
        "two",
        @filesystem.Utf8,
        @filesystem.Lf,
        @domain.Revision::zero(),
      ),
    )
    fail("expected conflict")
  } catch {
    @filesystem.FsError::Conflict(_) => ()
    _ => fail("unexpected error")
  }
  let unchanged = @filesystem.write_text_atomic_sync(
    root,
    "notes/a.md",
    "one",
    @filesystem.Utf8,
    @filesystem.Lf,
    first.revision,
  ) catch {
    _ => fail("unchanged save failed")
  }
  assert_false(unchanged.wrote)
  let entries = @filesystem.list_directory_sync(
    root,
    "notes",
    @domain.WorkspaceConfig::default(),
    false,
  ) catch {
    _ => fail("list failed")
  }
  for entry in entries {
    assert_false(entry.name.contains("mospace-tmp"))
  }
}

///|
async test "file size and bounded chunk reads leave the rest unread" {
  let root = @afs.tmpdir(prefix="mospace-fs-chunks-")
  let text = "0123456789"
  ignore(
    @filesystem.write_text_atomic(
      root,
      "big.txt",
      text,
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed chunk file")
    },
  )
  let size = @filesystem.file_size_sync(root, "big.txt") catch {
    _ => fail("cannot stat chunk file")
  }
  assert_eq(size, 10L)
  let chunk = @filesystem.read_file_chunk_sync(root, "big.txt", 4L, 3) catch {
    _ => fail("cannot read chunk")
  }
  let decoded = @filesystem.decode_text(chunk)
  assert_eq(decoded.text, "456")
  let tail = @filesystem.read_file_chunk_sync(root, "big.txt", 8L, 10) catch {
    _ => fail("cannot read tail")
  }
  assert_eq(@filesystem.decode_text(tail).text, "89")
}
