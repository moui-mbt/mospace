///|
/// The file grid is a two-column pair inside a centred column: if the pair is
/// wider than the sidebar content box the grid is pushed right and the second
/// card is clipped at the padding edge, which is what a fixed-width footer hint
/// used to do in a 224pt sidebar.
test "file grid keeps both cards inside the sidebar content box" {
  for width in [120.0, 140.0, 197.5, 224.0, 260.0, 360.0] {
    let cell = grid_cell_width(width)
    assert_true(2.0 * cell + 6.0 <= width)
    assert_true(cell >= 56.0)
  }
}

///|
test "file grid halves a wide panel without depending on the hint" {
  // 197.5 is the content box of the default 224pt sidebar: two 93.75pt cells
  // and the 6pt gutter leave 4pt of slack, so the pair is centred without
  // touching either padding edge.
  assert_eq(grid_cell_width(197.5), 93.75)
  assert_eq(grid_cell_width(120.0), 56.0)
}

///|
test "note header stacks only when one row cannot hold the name" {
  assert_true(note_header_stacks(153.5))
  assert_true(!note_header_stacks(206.0))
  assert_true(!note_header_stacks(258.0))
}

///|
test "note header budgets a name without pushing the controls out" {
  // Reading in a 250pt pane: two 48pt mode buttons, path, spacer, 3 gaps.
  assert_eq(note_path_budget(216.0, 96.0, 4, false), 104.0)
  // Editing in a 292pt pane: two 32pt undo glyphs plus two 48pt buttons.
  assert_eq(note_path_budget(258.0, 160.0, 6, false), 74.0)
  assert_eq(note_path_budget(258.0, 160.0, 7, true), 60.0)
  // A wide pane caps the name so the row keeps its calm measure.
  assert_eq(note_path_budget(396.0, 192.0, 6, false), 138.0)
  // With nothing left the name is dropped instead of overflowing the card.
  assert_eq(note_path_budget(120.0, 158.0, 6, false), 0.0)
}

///|
test "note header name budget plus controls fits the row it was measured for" {
  let cases = [
    (96.0, 4, false),
    (96.0, 5, true),
    (160.0, 6, false),
    (160.0, 7, true),
    (192.0, 6, false),
    (192.0, 7, true),
  ]
  for inner in [216.0, 240.0, 258.0, 292.0, 396.0, 560.0] {
    for case in cases {
      let (control, children, dirty) = case
      let budget = note_path_budget(inner, control, children, dirty)
      if budget >= 40.0 {
        let dot = if dirty { 10.0 } else { 0.0 }
        let row = budget +
          control +
          dot +
          4.0 +
          4.0 * (children.to_double() - 1.0)
        assert_true(row <= inner)
      }
    }
  }
}

///|
test "stacked header keeps both mode buttons inside the narrowest split" {
  // With the sidebar and inspector open at 960pt a pane island measured 176.5pt
  // this round, so the header gets 142.5pt; two 48pt buttons and one 4pt gap
  // take 100pt and still stack below the 206pt threshold.
  assert_true(2.0 * 48.0 + 4.0 <= 142.5)
  assert_true(note_header_stacks(142.5))
}

///|
test "sidebar header fits its track and measured view toggle" {
  // A 198pt content box (220pt island) leaves 16pt of slack; the measured
  // sidebar this round was a 242pt island with a 220pt content box. The old
  // pair of 26pt arguments measured 33pt each and pushed the grid glyph over
  // the card border; the single toggle reserves the measured 34pt box.
  assert_eq(sidebar_track_width(198.0), 132.0)
  assert_eq(ICON_SLOT_WIDTH, 34.0)
  for inner in [166.0, 180.0, 198.0, 240.0, 300.0, 420.0] {
    assert_true(sidebar_shows_view_toggle(inner))
    let row = sidebar_track_width(inner) + ICON_SLOT_WIDTH + 12.0 + 4.0
    assert_true(row <= inner)
  }
}

///|
test "sidebar drops the view toggle before the row can overflow" {
  // Below 166pt the track takes the row alone; the command palette still offers
  // the same toggle, so no entry point is lost.
  assert_true(!sidebar_shows_view_toggle(165.0))
  assert_true(sidebar_shows_view_toggle(166.0))
  for inner in [120.0, 146.0, 158.0, 165.0] {
    let row = sidebar_track_width(inner) + 6.0 + 4.0
    assert_true(row <= inner)
  }
}
