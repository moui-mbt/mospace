// Learn more about moon.mod configuration:
// https://docs.moonbitlang.com/en/latest/toolchain/moon/module.html
//
// To add a dependency, run this command in your terminal:
//   moon add moonbitlang/x
//
// Or manually declare it in `import`, for example:
// import {
//   "moonbitlang/x@0.4.6",
// }

name = "wzzc-dev/MoSpace"

version = "0.1.0"

readme = "README.mbt.md"

repository = ""

license = "Apache-2.0"

keywords = [ "knowledge-base", "notes", "markdown", "moui", "desktop" ]

preferred_target = "native"

description = "A local knowledge workbench for notes, code reading and bidirectional links, built with MoUI."

import {
  "wzzc-dev/moui@0.9.2",
  "wzzc-dev/moui_richtext@0.9.2",
  "wzzc-dev/moui_markdown@0.9.2",
  "mizchi/markdown@0.8.4",
  "moonbitlang/async@0.22.5",
  "moonbit-community/pty@0.4.4",
  "moonbitlang/x@0.5.6",
  "wzzc-dev/moui_skia_renderer@0.9.2",
  "wzzc-dev/window@0.5.4-0.2.13",
  "wzzc-dev/moui_webview@0.9.2",
}
