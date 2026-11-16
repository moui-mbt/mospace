///|
fn build_index(entries : Array[(String, String)]) -> @index.SearchIndex {
  let index = @index.SearchIndex::new()
  for entry in entries {
    index.upsert(
      @index.extract_markdown(
        entry.0,
        entry.1,
        @domain.content_revision(entry.1),
      ),
    )
  }
  index
}

///|
test "rename plan updates wiki, markdown and moved-source links" {
  let index = build_index([
    ("notes/设计.md", "# 设计\n\n内容"),
    ("notes/引用.md", "见 [[设计]] 与 [同目录](设计.md)。"),
    ("notes/子/移动.md", "[目标](../设计.md)"),
    ("src/save.mbt", "fn save() {}"),
  ])
  let plan = @refactor.plan_rename(
    index, "notes/设计.md", "notes/设计-v2.md",
  )
  assert_eq(plan.from_path, "notes/设计.md")
  assert_eq(plan.to_path, "notes/设计-v2.md")
  assert_eq(plan.edit_count(), 3)
  let texts : Array[String] = []
  for file in plan.files {
    if file.path == "notes/引用.md" {
      for edit in file.edits {
        texts.push(edit.replacement)
      }
    }
  }
  assert_true(texts.contains("设计-v2"))
  assert_true(texts.contains("设计-v2.md"))
}

///|
test "move plan rewrites relative links inside the moved note" {
  let index = build_index([
    (
      "notes/子/移动.md", "[目标](../设计.md) 与 [代码](../../src/save.mbt#L3)",
    ),
    ("notes/设计.md", "# 设计"),
    ("src/save.mbt", "fn save() {}"),
  ])
  let plan = @refactor.plan_rename(
    index, "notes/子/移动.md", "notes/移动.md",
  )
  for f in plan.files {
    println(f.path + " edits=" + f.edits.length().to_string())
    for e in f.edits {
      println(
        "  " +
        e.from.to_string() +
        ".." +
        e.to.to_string() +
        " -> " +
        e.replacement,
      )
    }
  }
  assert_eq(plan.files.length(), 1)
  let file = plan.files[0]
  assert_eq(file.edits.length(), 2)
  let replacements : Array[String] = []
  for edit in file.edits {
    replacements.push(edit.replacement)
  }
  assert_true(replacements.contains("设计.md"))
  assert_true(replacements.contains("../src/save.mbt#L3"))
}

///|
test "apply edits works from the end and rejects overlap" {
  let text = "abc [[old]] def"
  let edits : Array[@refactor.TextEdit] = [
    { from: 4, to: 11, replacement: "[[new-name]]", },
  ]
  assert_eq(@refactor.apply_edits(text, edits), "abc [[new-name]] def")
  let overlapping : Array[@refactor.TextEdit] = [
    { from: 0, to: 4, replacement: "x", },
    { from: 2, to: 6, replacement: "y", },
  ]
  try {
    ignore(@refactor.apply_edits(text, overlapping))
    fail("expected overlapping edits to fail")
  } catch {
    @refactor.EditError(_) => ()
    _ => fail("unexpected error kind")
  }
}

///|
async test "rename transaction writes references and journals completion" {
  let root = @afs.tmpdir(prefix="mospace-rename-")
  let design = "# 设计\n"
  let quote = "见 [[设计]] 与 [同目录](设计.md)。"
  let mover = "[目标](../设计.md)"
  ignore(
    @filesystem.write_text_atomic(
      root,
      "notes/设计.md",
      design,
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("seed failed")
    },
  )
  ignore(
    @filesystem.write_text_atomic(
      root,
      "notes/引用.md",
      quote,
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("seed failed")
    },
  )
  ignore(
    @filesystem.write_text_atomic(
      root,
      "notes/子/移动.md",
      mover,
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("seed failed")
    },
  )
  let index = @index.SearchIndex::new()
  for
    entry in [
      ("notes/设计.md", design),
      ("notes/引用.md", quote),
      ("notes/子/移动.md", mover),
    ] {
    index.upsert(
      @index.extract_markdown(
        entry.0,
        entry.1,
        @domain.content_revision(entry.1),
      ),
    )
  }
  let plan = @refactor.plan_rename(
    index, "notes/设计.md", "notes/设计-v2.md",
  )
  @refactor.apply_rename(root, index, plan, "op-rename-1", 1000L) catch {
    err => {
      println(Repr(err))
      fail("rename transaction failed")
    }
  }
  let renamed = @filesystem.load_text_file(root, "notes/设计-v2.md") catch {
    _ => fail("renamed file missing")
  }
  assert_eq(renamed.text, design)
  let quote_after = @filesystem.load_text_file(root, "notes/引用.md") catch {
    _ => fail("quote missing")
  }
  assert_true(quote_after.text.contains("[[设计-v2]]"))
  assert_true(quote_after.text.contains("(设计-v2.md)"))
  let pending = @recovery.list_pending_operations(root) catch {
    _ => fail("journal read failed")
  }
  assert_eq(pending.length(), 0)
}

///|
async test "rename transaction refuses stale reference snapshots" {
  let root = @afs.tmpdir(prefix="mospace-rename-conflict-")
  ignore(
    @filesystem.write_text_atomic(
      root,
      "a.md",
      "# A",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("seed failed")
    },
  )
  ignore(
    @filesystem.write_text_atomic(
      root,
      "b.md",
      "[[a]]",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.Revision::zero(),
    ) catch {
      _ => fail("seed failed")
    },
  )
  let stale = build_index([("a.md", "# A"), ("b.md", "[[a]]")])
  // Change b on disk after indexing.
  ignore(
    @filesystem.write_text_atomic(
      root,
      "b.md",
      "[[a]] edited",
      @filesystem.Utf8,
      @filesystem.Lf,
      @domain.content_revision("[[a]]"),
    ) catch {
      _ => fail("edit failed")
    },
  )
  let plan = @refactor.plan_rename(stale, "a.md", "a2.md")
  try {
    @refactor.apply_rename(root, stale, plan, "op-stale", 2000L)
    fail("expected stale snapshot to be refused")
  } catch {
    @refactor.RenameError::RenameFailed(..) => ()
    _ => fail("unexpected error kind")
  }
  assert_true(@filesystem.file_exists(root, "a.md"))
  assert_false(@filesystem.file_exists(root, "a2.md"))
}

///|
test "temporary extraction probe" {
  let text = "[目标](../设计.md) 与 [代码](../../src/save.mbt#L3)"
  let record = @index.extract_markdown(
    "notes/子/移动.md",
    text,
    @domain.Revision::zero(),
  )
  println("links=" + record.links.length().to_string())
  for l in record.links {
    println(
      l.target +
      " | " +
      l.fragment +
      " | " +
      l.dest_from.to_string() +
      ".." +
      l.dest_to.to_string(),
    )
  }
}

///|
test "temporary resolution probe" {
  let index = build_index([
    (
      "notes/子/移动.md", "[目标](../设计.md) 与 [代码](../../src/save.mbt#L3)",
    ),
    ("notes/设计.md", "# 设计"),
    ("src/save.mbt", "fn save() {}"),
  ])
  let ctx = index.resolve_context()
  let record = index.get("notes/子/移动.md").unwrap()
  for occ in record.links {
    let r = @domain.resolve_occurrence(occ, ctx)
    println(occ.target + " => " + r.status.label() + " " + r.path)
  }
  println(
    "rel=" +
    (@domain.relative_from("notes", "src/save.mbt") catch { _ => "ERR" }),
  )
}
