# moui_richtext (MoSpace fork)

Vendored copy of `wzzc-dev/moui_richtext` 0.6.2 (Apache-2.0), taken from
<https://github.com/wzzc-dev/MoUI>. It is kept in-tree because MoSpace needs
three small behaviour changes that the published package does not expose:

1. **Wiki links render as links.** `markdown_model_inline.mbt` parses inline text
   with `wikilinks=true`, and the `WikiLink` node is projected as an ordinary
   `Link` span whose target carries the `mospace-wiki:` marker. The marker lets
   the editor rebuild the original `[[target|label]]` source when it materialises
   a block, so caret mapping stays byte-exact.
2. **The editor only opens links on Cmd/Ctrl-click.** The two pointer handlers in
   `rich_text_markdown_session_editor.mbt` and `rich_text_editor_event.mbt`
   dispatch `on_command_click` only when `event.modifiers.meta ||
   event.modifiers.control` is set, and swallow the normal caret placement in
   that branch. A plain click keeps the selection message and lets the editor's
   existing reveal logic expand `[[…]]` or `[label](url)` source; it never
   navigates. The read-only `markdown_viewer` still reports link clicks to MoSpace,
   which treats them as direct navigation.
3. **Link colour is injectable.** `MarkdownRichTextPalette` is threaded through
   `MarkdownDocumentSession`, `markdown_viewer`, the prepared-document cache,
   the editor session and its source-to-block mapping. MoSpace passes
   `Some(rich_text_palette())`, which only overrides the `link` field with
   `ui_accent`; `MarkdownRichTextPalette::light()` stays the default so other
   callers keep upstream colours. The palette is intentionally not part of the
   paint declaration key (it is process-wide and has no cheap digest).

Everything else is upstream code. Test files and helper packages that MoSpace
does not build were removed, and `moon.mod`/`pkg.generated.mbti` were dropped so
the copy lives inside the MoSpace module. The nested `.mooncakes/` cache is
ignored by the repository. Upstream is Apache-2.0; the original license text is
in `LICENSE`.
