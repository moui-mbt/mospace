///|
async test "external imports copy files, rename collisions and skip directories" {
  let root = @afs.tmpdir(prefix="mospace-import-root-")
  let source = @afs.tmpdir(prefix="mospace-import-src-")
  let source2 = @afs.tmpdir(prefix="mospace-import-src2-")
  ignore(
    @filesystem.write_text_sync(
      source,
      "a.md",
      "# 导入\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed source")
    },
  )
  ignore(
    @filesystem.write_text_sync(
      source2,
      "a.md",
      "# 第二个\n",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("cannot seed second source")
    },
  )
  @filesystem.create_directory_sync(source, "sub") catch {
    _ => fail("cannot create source directory")
  }
  let first = @filesystem.import_external_files_sync(root, "notes", [
    source + "/a.md",
  ])
  assert_eq(first.imported, ["notes/a.md"])
  let loaded = @filesystem.load_text_file_sync(root, "notes/a.md") catch {
    _ => fail("cannot read imported file")
  }
  assert_eq(loaded.text, "# 导入\n")
  let second = @filesystem.import_external_files_sync(root, "notes", [
    source2 + "/a.md",
  ])
  assert_eq(second.imported, ["notes/a-1.md"])
  let directory = @filesystem.import_external_files_sync(root, "notes", [
    source + "/sub",
  ])
  assert_eq(directory.imported.length(), 0)
  assert_eq(directory.skipped.length(), 1)
  let internal = @filesystem.import_external_files_sync(root, "notes", [
    root + "/notes/a.md",
  ])
  assert_eq(internal.imported.length(), 0)
  assert_eq(internal.skipped.length(), 1)
  assert_eq(first.summary("notes"), "已导入 1 个文件到 notes")
}
