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
