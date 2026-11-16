# Third-party notices

MoSpace is licensed under Apache-2.0. It depends on the following open-source
projects. This file is a working attribution list, not a completed legal audit;
the release process must regenerate it from the resolved dependency closure.

| Project | License | Use |
| --- | --- | --- |
| MoUI (`wzzc-dev/moui`) | Apache-2.0 | UI runtime, views, platform host, services |
| MoUI RichText (`wzzc-dev/moui_richtext`) | Apache-2.0 | Markdown editing and code highlighting |
| MoUI Skia Renderer (`wzzc-dev/moui_skia_renderer`) | Apache-2.0 | Native Skia rendering |
| `mizchi/markdown` | MIT | Markdown CST parsing and span extraction |
| `moonbitlang/async` | Apache-2.0 | Native async I/O and HTTP |
| `moonbitlang/x` | Apache-2.0 | Synchronous filesystem adapter |

Design references:

- Obsidian Help documentation (product behavior reference only).
- SiYuan (AGPL-3.0; product-design reference only, no source code copied).
- Winc (Apache-2.0; interaction reference only, no source code copied).
- MoMark application layer: no explicit root license was found during the
  survey; MoSpace does not copy its application source. Only the
  Apache-2.0/MIT components it depends on are used.

If a dependency ships a NOTICE file, that notice must be preserved in binary
and source distributions.
