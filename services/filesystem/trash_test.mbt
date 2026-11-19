///|
async test "trash lists, restores with collision suffix and empties" {
  let root = @afs.tmpdir(prefix="mospace-trash-root-")
  ignore(
    @filesystem.write_text_sync(
      root,
      "notes/a.md",
      "# 原始\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed workspace file")
    },
  )
  let trashed = @filesystem.move_to_trash_sync(
    root, "notes/a.md", "20260101-000000",
  ) catch {
    _ => fail("cannot trash file")
  }
  assert_eq(trashed, ".mospace/trash/20260101-000000/notes/a.md")
  let listed = @filesystem.list_trash_sync(root) catch {
    _ => fail("cannot list trash")
  }
  assert_eq(listed.length(), 1)
  assert_eq(listed[0].stamp, "20260101-000000")
  assert_eq(listed[0].path, "notes/a.md")
  ignore(
    @filesystem.write_text_sync(
      root,
      "notes/a.md",
      "# 新文件\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed collision file")
    },
  )
  let restored = @filesystem.restore_trash_entry_sync(root, listed[0]) catch {
    _ => fail("cannot restore file")
  }
  assert_eq(restored, "notes/a-1.md")
  let loaded = @filesystem.load_text_file_sync(root, restored) catch {
    _ => fail("cannot read restored file")
  }
  assert_eq(loaded.text, "# 原始\n")
  let after = @filesystem.list_trash_sync(root) catch {
    _ => fail("cannot list trash after restore")
  }
  assert_eq(after.length(), 0)
  assert_true(@filesystem.file_exists_sync(root, "notes/a.md"))
}

///|
async test "emptying the trash removes every preserved batch" {
  let root = @afs.tmpdir(prefix="mospace-trash-empty-")
  for name in ["one.md", "two.md"] {
    ignore(
      @filesystem.write_text_sync(
        root,
        "notes/" + name,
        "# " + name + "\n",
        @filesystem.Utf8,
        @filesystem.Lf,
        @domain.Revision::zero(),
      ) catch {
        _ => fail("cannot seed workspace file")
      },
    )
    ignore(
      @filesystem.move_to_trash_sync(root, "notes/" + name, "20260102-000000") catch {
        _ => fail("cannot trash file")
      },
    )
  }
  let listed = @filesystem.list_trash_sync(root) catch {
    _ => fail("cannot list trash")
  }
  assert_eq(listed.length(), 2)
  let removed = @filesystem.empty_trash_sync(root) catch {
    _ => fail("cannot empty trash")
  }
  assert_eq(removed, 2)
  let after = @filesystem.list_trash_sync(root) catch {
    _ => fail("cannot list emptied trash")
  }
  assert_eq(after.length(), 0)
}
