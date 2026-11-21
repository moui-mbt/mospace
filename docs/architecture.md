# MoSpace 架构

## 目标与边界

MoSpace 是一个本地优先的知识工作台：一个工作空间对应一个本地目录，Markdown 笔记、代码与附件共享同一套资源身份、搜索、链接和导航。原始文件是内容权威来源；索引、布局和缓存都是派生或本机状态。

首版范围：

- 笔记编辑、阅读、查找与可靠保存。
- 代码只读查看、MoonBit 词法高亮、行号、全文/选中行复制。
- 命令中心：快速打开、命令面板、全库搜索、最近文件与跨文件导航历史。
- 文件树、文件/标签双页签、文件管理器式图标视图、大纲、反链/出链/断链、双链与引用更新。
- 外部文件拖放导入：按投放目标选择目录，同名自动改名，导入后同步刷新树/网格/索引。
- 双栏分屏：聚焦栏可编辑，非聚焦栏只读预览。
- 基于本地检索的 AI 问答、选区整理与预览后插入笔记。
- 终端面板：PTY 会话、转写区 + 整行输入、中断/清空/结束；终端流控与启动参数参考 `moonbitlang/openseek`。
- 远程文件夹浏览：经系统 `ssh` 列远端目录、读远端文件，复用本机已有的 SSH 配置。
- 设置页：通用、阅读与外观、终端、远程、AI、快捷键、工作空间、关于 8 个分区，经 MoUI 应用设置存储持久化（`mospace:app-settings:v1`；最近文件按工作区路径分键）。
- macOS、Windows、Linux 的原生入口。

代码编辑、语义跳转、构建运行、Git、调试、块引用、嵌入、图谱、同步和协作不在首版实现。

## 包结构与职责

```text
domain/                路径、资源、revision、链接与解析契约
services/filesystem/   编码、原子写、冲突检测、目录、回收站、外部导入、watch 合并
services/recovery/     草稿与文件操作日志
services/index/        Markdown CST 提取、搜索、反链、草稿覆盖
services/refactor/     重命名/移动的引用补丁计划与事务
services/ai/           会话生命周期、上下文、引用校验、provider、提案
services/terminal/     PTY 会话、openseek 式 ack 窗口流控、转写解码
services/remote/       经系统 ssh 的远端目录/文件读取
workbench/             文档 Store、标签、编辑组、导航、布局
app/                   MoUI 模型、命令目录、终端/远程/设置面板、Program
vendor/moui_richtext/  RichText 编辑器/阅读器的本地补丁分叉（WikiLink、⌘/Ctrl-点击、调色板）
cmd/macos|windows|linux/ 三平台宿主入口
```

### domain

- `normalize_rel` 将路径统一为 `/` 分隔的工作空间相对路径，拒绝绝对路径和越界 `..`。
- `Revision` 由文本内容计算，用于检测外部修改；不依赖时间戳。
- `LinkOccurrence` 除整体 span 外，还记录 destination-only 区间，保证改写引用时不破坏标签和格式。
- `resolve_link` 区分 WikiLink、Markdown 链接、锚点和外部 URL；重名返回 `Ambiguous`，不猜测绑定。

### services/filesystem

- `decode_text` 严格校验 UTF-8，记录 BOM 和换行；非法编码不会被有损解码后覆盖。
- `write_text_atomic` 先读取磁盘 revision，使用同目录临时文件和 rename 替换；冲突时返回 `Conflict`。窗口使用 `write_text_atomic_sync`，通过 C `rename` 桥完成同样的原子替换与冲突检查。
- `write_text_sync` 保留为直接写入的兼容路径，仅用于不支持原子 rename 的诊断场景。
- `decide_write` 是纯函数，区分 `Proceed`、`Unchanged`、`Conflict`。
- `WatcherState` 是纯状态机，合并 Created/Modified/Removed 事件并在溢出时要求重扫；平台 watcher 接线尚未完成。

### services/index

- `extract_markdown` 使用 `mizchi/markdown` 的 CST，显式启用 `wikilinks=true`。
- 代码围栏和行内代码中的示例链接不会进入知识关系。
- `SearchIndex` 用 `drafts` 覆盖层表达未保存编辑；搜索和反链读取合并视图。
- 出链只保留可解析且指向其他笔记的引用；自引用与外部 URL 不计入，避免把当前文件推回自己的反向面板。
- `mizchi/markdown` 的内联 span 相对所属块的内容起点，`extract_markdown` 会把段落、标题、列表项、引用和表格内的内联区间重算为文档绝对偏移（标题先跳过 `#` 标记）；反链上下文因此能围绕真实链接位置截取。0.8.4 的表格单元格没有绝对 span，暂以表格块起点近似。
- 搜索是字面、大小写不敏感的子串匹配，中文无需分词即可工作；`quick_open` 另有模糊路径排序。
- 索引可随时删除并从文档重建。

### services/refactor

- `plan_rename` 同时处理指向目标的引用和移动笔记内部的相对链接。
- 只改写可定位的 destination 区间；引用式链接、缺失链接和歧义链接会被跳过或报告。
- `apply_rename` 先做全量预检和 revision 校验，再移动文件并逐文件写入；失败时尽力回滚并记录 journal。

### services/ai

- `AiSession` 用 request id 和状态机隔离迟到分片、取消和并发请求。
- `build_context` 给每个片段分配 `S1…Sn` ID、路径、revision 和摘要校验值，并限制上下文字符预算。
- `validate_citations` 只接受本次提供的 ID，未知 ID 会被报告。
- `complete` 是非流式 OpenAI-compatible 调用；超时使用 async 超时，取消在请求前后检查。真实 HTTP 行为需按 endpoint 验证。
- `apply_proposal` 在应用前校验文档 revision；过期提案返回 `StaleRevision`，不会覆盖新编辑。

### services/terminal

- `Command` / `Event` 都是带 session id 的枚举，pump 是唯一持有 PTY 子进程的角色：UI 只发命令，收带序列号的输出块，旧 shell 留下的命令打不进新会话。
- 流控沿用 openseek 的「序列号 + 累计 ack 窗口」：`READ_CHUNK_BYTES = 16_384`、`HIGH_WATERMARK_BYTES = 262_144`、`DRAIN_POLL_MILLIS = 20`。UI 按累计序列号 `acknowledge_through` 归还欠账；未确认字节达到高水位时 pump 暂停读取，内核 PTY 缓冲自然阻塞子进程，`cat` 大文件不会灌爆转写区。
- 输出保持原始字节，UI 侧的 `Transcript` 负责 UTF-8 与 ANSI 解码，块边界不会切断多字节字符。
- 启动 argv 与 openseek 对齐：`/usr/bin/env TERM=xterm-256color COLORTERM=truecolor $SHELL -l`。
- `Close` 关闭 PTY 子进程；`Resize` 只在面板尺寸变化时发送。

### services/remote

- 只构造远端命令，经系统 `ssh`（`BatchMode=yes`、`ConnectTimeout`）执行：列目录 `ls -1ap --`、读文件 `cat --`，路径单引号转义，只假定远端 POSIX shell。
- 不引入 sftp 依赖，用户已有的 `~/.ssh/config`、agent 和跳板机配置直接生效。
- 失败映射为 `NotConfigured` / `SshFailed`，在面板和设置页给出可读提示。

### workbench

- `DocumentStore` 为每个资源路径保存唯一 `OpenDocument`；标签和编辑组只引用路径，避免多个缓冲区互相覆盖。
- `LayoutState` 保存最多两个编辑组（每个标签带编辑/阅读视图）、侧栏宽度、分栏比例和面板显隐；`layout_io` 提供版本化 JSON，标签视图序列化为 `note-edit` / `note-read`，`show_right` 是检查器显隐并随布局保存。
- `NavigationHistory` 保存路径与 UTF-16 offset，返回/前进时恢复位置。

### app

- `AppModel` 持有工作空间、文档 Store、索引、树、搜索、最近文件、命令面板、检查器页签、AI 会话和 provider 配置。
- `commands.mbt` 是唯一命令目录：同一份 `AppCommand` 同时驱动命令面板、全局快捷键和视图入口，避免四套快捷键/标签漂移。快捷键注册会为 Shift+字母同时生成大写变体：macOS 的 `charactersIgnoringModifiers` 对 ⌘⇧D 返回 `D`，而 `KeyboardShortcut::matches` 是按键文本精确比较，只注册 `d` 会让所有 ⌘⇧ 组合静默失效。`shifted_key_variant` 因此对单字母键补注册 `D`/`R`/`P` 等，标点与功能键不重复注册。`primary_alt_shortcut` 则承载 primary+alt 组合（如 `⌘⌥I`），`ShortcutSpec::display` 把 alt 也渲染进快捷键标签，命令面板与快捷键说明共用同一字符串。
- `palette.mbt` 复用同一个模态宿主承载文件、命令、搜索三种模式；后台视图在面板打开时 `.disabled()`，防止 Enter 误触背景按钮。三个模式共用一条查询（切范围只重置选中项），列表高度由 `palette_list_height`/`palette_visible_rows` 从可见行推导，空结果收敛成 104pt 空态；`palette_snippet` 去掉 markdown 标记，再交给 `fit_text`/`fit_budget` 按估算宽度裁剪，因为 MoUI 文本不支持换行和省略号。
- `text_fit.mbt` 是全应用唯一的文本裁剪实现：`fit_budget(width_pt, size_pt)` 把 pt 换算成 1/10 em 宽度单位，`fit_text` 以 ASCII 7、CJK 10、紧凑空格 3 估算字宽，裁剪时预留 10 单位给 `…`，确保省略号一定落在可用宽度内；命令面板、搜索结果和检查器共用同一套规则。
- `wiki_link.mbt` 负责阅读侧的 WikiLink 渲染：`[[目标#片段|别名]]` 在交给 `markdown_viewer` 之前改写成 `[别名](mospace-wiki:<百分号编码的目标[#片段]>)`，行内代码、围栏代码块和 `![[…]]` 嵌入保持原样；点击回到 `LinkTargetClicked` 时按前缀识别、解码、拆分片段，再走与编辑区相同的 `@domain.Wiki` 解析，因此歧义/缺失仍只在状态栏说明。阅读侧仍用这层改写；编辑预览则由 vendor 分叉的解析器直接产出带 `mospace-wiki:` 标记的 Link span，两条路径最终共用同一套 `@domain.Wiki` 解析。
- `inspector.mbt` 提供大纲、标签聚合、链接和回收站页；右侧检查器固定高度、顶部对齐，避免 `container` 对短内容垂直居中。回收站页的恢复/清空按钮经消息进入 worker。链接页的反链是卡片：标题、来源文件右对齐标签、围绕真实链接偏移截取的上下文（`…` 截断），整卡可点击跳转；出链只列可解析、非自引用且非外部的目标，有别名时行文本为「别名 → 目标」，否则只显示目标，并用 `ui_accent`；出链、标签和断链复用同一行组件，断链带 `ui_danger` 颜色，行 hover 由 `RowHover` 驱动。
- 分屏时两个编辑组共用 `DocumentStore` 与按路径的 `MarkdownDocumentSession`；只有活动组接收编辑事务和选择状态，非活动组使用 `markdown_pane`（`scroll_view` + `markdown_viewer` + WikiLink 改写）只读渲染，长笔记可滚动。标签自身处于 `NoteRead` 时，聚焦栏也走同一个阅读面板；阅读面板把正文限制在 680pt 行宽、15pt 字号，分栏只读预览同为 15pt、680pt。背景栏整块是聚焦目标：`pane_view` 给非活动栏（含空栏）包一层 `on_tap(FocusGroup(group))`，`FocusGroup` 越界或已激活时原样返回，否则只切活动组并写布局；只读栏的链接走 `LinkTargetClickedInGroup(group, source, target)`，先切组再复用 `LinkTargetClicked`，所以背景栏点链接不会把目标送到另一栏。
- 布局宽度不是装饰字段：`left_width`、`right_width`、`split_ratio` 由 8px 分隔条的 `on_drag` 驱动，双击恢复默认；窄窗口会按比例收缩两侧列，保证中心编辑区至少 320pt。专注模式不修改 `LayoutState`：根视图在渲染时把 `focus_mode` 叠加到列显隐上，用 `(viewport - 16).min(1040)` 的居中列替代三栏预算；检查器也经由同一显隐条件，因此 `layout.show_right=false` 时不会在专注模式之外重新出现。`layout.show_right` 同时是检查器的持久化显隐开关：标签条右端 `▤` 与活动栏 `▤` 都复用 `ToggleInspector`，它只翻转该字段并写布局；命令面板选择检查器页签或打开 AI 时显式展开，避免收起后入口变成死路。窄窗口下这条预算链还会继续收敛：标签槽宽压到 104pt 下限后才收起一个标签出 `‹ ›`，栏宽不足 420pt 时不再渲染 `▤`、把该槽位还给标签；编辑工具条按 620/430/290（阅读 216）三档从完整路径退到基名、再退到只有模式按钮。
- 文件视图有列表/图标两种：列表复用惰性树，图标视图维护独立的当前目录 `grid_folder`；两者共享 `tree_children`、排序和投放目标。
- 外部导入由 `services/filesystem/import.mbt` 完成：普通文件原子复制、同名 `-1` 后缀、工作空间内文件跳过；导入消息在 UI 线程同步应用，避免后台回调丢失导致网格不刷新。
- `update` 是纯状态迁移；磁盘、索引和网络工作通过 `Effect::task` 投递到 async 队列。AI provider 请求也进入同一 worker（`Job::Ai`），`AiFinished` 按 request id 丢弃迟到或已取消的结果。
- `view` 构造三栏工作台：文件/标签、单栏或双栏编辑区、大纲/链接/AI/回收站检查器；编辑区普通点击只移动光标并展开链接源码，⌘/Ctrl+点击才映射为 `LinkAtOffsetClicked`；活动标签的 `Tab.view` 为 `NoteRead` 时，编辑区换成只读 `markdown_viewer` 面板（680pt 行宽、15pt，工具栏收敛为「编辑 / 源码」），点击链接（含改写后的 WikiLink）映射为 `LinkTargetClicked`。阅读是标签状态而不是文档状态：`ToggleReadMode` 只改活动标签，重新打开同一路径仍保持阅读，只有显式「编辑」或 `ToggleSourceMode` 才离开。
- `terminal_view.mbt` 是「转写区 + 整行输入」而不是字符网格：MoUI 文本系统拿不到逐键扫描与光标制表，回车才整行发送；中断发 `\u{03}`；`cols` 固定 100，`rows` 由面板高度和字号算。转写区固定行高、不 wrap，底部偏移由真实行高 × 行数减视口算出，跟随滚动不会被超大 y 值顶出视口。
- 终端轮询不是 timer subscription：MoUI 的 Linux/X11 后端不跑 GLib 主循环，`environment.timer()` 不会 tick；`TerminalTick` 是 worker 队列里的自续约 job，每 50ms 投递一次 `TerminalPoll`，并保证同一时刻只有一个 poll 在飞。
- `settings_view.mbt` 的 8 个分区共用左侧 rail + 右侧表单，内容直接绑定 `domain/settings.mbt` 的持久化字段（终端 shell/字号/回滚行数、远程 host/user/port/根路径、AI provider、快捷键说明等）；分区高度只由内容决定，不再钉 `height=0.0`。
- `remote_view.mbt` 是右侧 sheet，列表和读文件都经 `Job::RemoteList` / `Job::RemoteRead` 进 worker，UI 线程不等待 ssh。
- 平台入口创建 `aqueue.Queue`，在 `with_task_group` 中运行 worker 与窗口泵；worker 串行消费文件、回收站、AI、终端和远程任务。

## 界面设计

界面综合两类成熟产品的长处：

- **Motty**：紧凑活动栏、常驻搜索与命令入口、分组计数、主操作沉底，以及卡片/行上的明确选中与悬停反馈，强调工作台密度。
- **Winc**：暖白纸面、墨色正文、发丝级分隔线、低饱和单一强调色，以及编辑区白色纸张卡片的阅读质感。

这些规则集中在 `app/theme.mbt`：颜色令牌（`ui_background`、`ui_surface`、`ui_text`、`ui_accent` 等）、字体（`ui_font`/`serif_font`/`mono_font`）、`app_theme()` 与 `rich_text_palette()`。`app_theme()` 把令牌注入 MoUI 的 `ColorPalette`，`rich_text_palette()` 只把 `MarkdownRichTextPalette::light()` 的 link 覆写为 `ui_accent`，让桌面主题、按钮、编辑器和阅读视图使用同一套色值。`quiet_button_style`、`rail_active_style`、`brand_mark`、`keycap` 等辅助函数复用同一组尺寸与颜色。

三栏结构保持固定：8pt 外边距与岛间空隙、48pt 活动栏、可调文件栏、编辑区、可调检查器；文件栏、编辑区（分屏时左右各一张）和检查器都是 `ui_surface` 卡片，10pt 圆角、1pt `ui_border` 发丝边框，浮在 `ui_background` 纸面上。标签条是编辑岛内部的第一行：活动标签白卡片 + 顶部 2pt 强调线，标签变窄先压最小宽度再出 `‹ ›`，右端 `▤` 与活动栏共用 `ToggleInspector`。状态栏单独分区，路径用等宽字体、统计与索引右对齐。顶栏在品牌区前留出 66pt 透明内边距，避免 macOS 交通灯压住 `M` 标记。顶栏的可点入口共用一套胶囊语法：196pt 搜索胶囊与 88pt「命令 ⌘⇧P」胶囊都是 `ui_surface_alt` 底、7pt 圆角、1pt `ui_border_soft` 描边、30pt 高，内边距 6pt，右端各挂 `⌘P` / `⌘⇧P` 键帽；命令胶囊整块发出 `PaletteOpen(PaletteMode::Commands)`，取代了原来那个 32×30pt 的孤立幽灵 `⌘` 按钮。960pt 是这份预算的实测下限：再加宽就把「打开目录」挤出窗口，所以搜索胶囊的占位文案和品牌副标题都按 960pt 反推过宽度（120pt / 128pt）。行级悬停由一个 `RowHover(key, entered)` 消息驱动 `model.hover_key`，视图只在 key 匹配时着色，最内层行获胜，避免嵌套行同时高亮。编辑岛的 10pt 外框内还套了一层 `@views.rounded_clip(radius=9)`，把 40pt 标签条、1pt 分隔线和正文裁进圆角：`container` 只负责背景/边框与圆角绘制、不裁剪子节点，纯色子视图会把四个角盖成方角，而收缩内部尺寸又会破坏分栏几何，所以用裁剪而不是缩小内容。

纸面宽度只有一条公式：编辑、阅读与分栏只读预览都用「编辑岛内容盒 − 34pt」（32pt 卡片内边距 + 2pt 边框），正文再取 `.min(680)`（专注模式 760）。这里不能再设宽纸面下限：240pt 下限会让 250pt 分栏的纸面越过卡片、被圆角裁剪吃掉右端 4–8pt，而且预览列宽比阅读栏窄，聚焦时整页重排；公式统一后同一份笔记在编辑态与只读预览的行盒逐条相同。

专注模式（`model.focus_mode`）是视图层的临时收拢：根视图同时关闭活动栏、文件栏和检查器，把编辑区放进 `(viewport - 16).min(1040)` 的居中列，编辑态正文再收至 760pt；所有列仍按原 `layout` 计算后再被显隐覆盖，因此退出专注模式时无需恢复布局，也不会把专注状态写进布局 JSON。检查器折叠与专注相互独立：退出专注回到 `layout.show_right` 的当前值，不会强制重新打开检查器。

## 关键数据流

### 打开与保存

```text
SelectFile / OpenLocation / palette → open_location
  → 已打开：激活标签，不重读磁盘（保留草稿）
  → 未打开：load_text_file → FileLoaded → DocumentStore.open
DraftChanged → DocumentStore.set_draft → SearchIndex.set_draft
SaveRequested → write_text_atomic_sync(expected=revision) → FileSaved → mark_saved
```

### 命令与导航

```text
app_commands(model) → 命令面板 / ProgramCommand(meta+control) / 视图按钮
PaletteOpen(Files|Commands|Search) → palette_view → Enter → open_location / 命令消息
BackRequested/ForwardRequested → NavigationHistory → open_location(offset)
搜索命中 / 反链 → OpenLocation(path, offset) → 光标与滚动定位
```

### 双链

```text
Markdown CST → LinkOccurrence(source, target, fragment, span)
SearchIndex.resolve_context → resolve_link
SearchIndex.backlinks(target) → Backlink(source, occurrences)
RenameApplyRequested → plan_rename → apply_rename → journal + file writes
```

### 链接跳转与回收站

```text
编辑器普通点击 → 光标定位 + 展开 [[…]]/[]() 源码（不跳转）
编辑器 on_command_click(⌘/Ctrl) → LinkAtOffsetClicked(path, offset)
阅读视图 on_link_click → LinkTargetClicked(source, target)
→ split_fragment → resolve_link → heading_offset_for_fragment
→ open_location(path, offset)
失效/歧义/外部链接 → 状态栏说明原因，不切换标签

TrashRequested → move_to_trash_sync(.mospace/trash/<stamp>/<rel>)
回收站页 → ListTrash / RestoreTrash / EmptyTrash → worker
→ TrashListLoaded / TrashRestoreDone / TrashEmptyDone
→ 刷新树、索引、状态栏
```

### 可拖拽布局

```text
分隔条 on_drag(Started) → 记录 resize_base / reference
Changed → LayoutState::resize_left/right/split（夹取范围）
Ended → 保存 layout 设置；双击 → ResetPaneSize
```

### 文件导入与图标视图

```text
拖放 / 导入按钮 → ImportFilesRequested(sources, folder)
→ import_external_files_sync：普通文件检查 → 唯一命名 → 临时文件 + rename
→ 逐文件写入索引 → 刷新 tree_children / 图标网格 / 状态栏
```

### AI

```text
question → SearchIndex.search → collect_sources → build_context
→ Job::Ai (worker) → provider.complete → AiFinished
→ validate_citations → 预览并插入/替换（revision 校验）→ DocumentStore.set_draft
```

### 终端与远程

```text
TerminalSubmit → Command::Write(id, bytes) → run_pump → PTY
PTY 输出块(sequence) → Command::Event → Transcript 解码 → TerminalPoll → 视图重建
Ack 窗口：UI acknowledge_through → Command::Ack(id, sequence) → pump 继续读
TerminalTick(worker 自续约，50ms) → TerminalPoll → 读欠账/裁剪 → 重绘
RemoteList / RemoteRead → worker(ssh) → RemoteListed / RemoteFileLoaded → 面板刷新
```

## 关键决策

1. **文件优先**：选择 Markdown/源码文件作为权威内容，避免引入块数据库和迁移成本。
2. **索引可重建**：索引损坏可以删除重建；恢复草稿与操作日志不能当缓存清理。
3. **源文本保真**：普通保存写当前源文本，不用 AST 序列化重写用户文件。
4. **引用最小补丁**：只改 destination 区间，保留标签、标题和未知语法。
5. **命令单源**：所有动作先进入 `AppCommand` 目录，再投影为快捷键、命令面板和按钮；新增动作只改一处。
6. **导航可解释**：打开/反链/搜索/大纲都落到 `OpenLocation(path, offset)`，历史记录 offset 而不是只记文件名。
7. **草稿优先**：已打开文档再次打开时绝不从磁盘覆盖 draft；外部变更通过 revision 冲突检测暴露。
8. **分屏只读优先**：非活动组使用只读预览，避免两套选择/撤销状态互相污染；点击标签显式聚焦。
9. **导入不改引用**：拖入外部文件是复制，不移动工作空间内已有文件；工作空间内移动必须走引用事务，避免双链失效。
10. **AI 受控**：有限检索、来源校验、无答案反馈、提案预览、revision 校验；模型不持有文件写入或 shell 工具。
11. **诚实的能力边界**：未验证的平台、性能、无障碍和 provider 行为在 `docs/verification.md` 中明确列出。
12. **阅读是标签视图**：`NoteEdit`/`NoteRead` 属于 `Tab`，随布局 JSON 保存；分屏各栏、同一路径的不同标签都可独立停留，离开阅读需要显式动作，避免隐式重置用户刚进入的阅读状态。
13. **专注是临时视图**：`focus_mode` 只在当前进程生效，显隐与居中列都由视图叠加，不写布局设置；退出即回到用户上次保存的布局，避免一次专注切换永久改写工作台。
14. **显隐是布局字段**：检查器折叠由 `layout.show_right` 持久化，标签条右端 `▤`、活动栏 `▤`、`⌘⌥I` 和命令面板都只改这一字段；命令面板的页签命令与 AI 入口负责显式展开，保证隐藏后仍有可见的恢复路径。
15. **富文本补丁收在 fork**：`vendor/moui_richtext` 在 Apache-2.0 下保留上游代码，只加 WikiLink 解析/重建、⌘/Ctrl-点击跳转与可注入调色板三项最小改动；`light()` 保持默认，MoSpace 通过 `rich_text_palette()` 只改链接色。
16. **终端流控照抄 openseek**：16 KiB 块、256 KiB 高水位、20 ms 欠账轮询，ack 用累计序列号而不是逐块确认，块边界重启时不用重新对齐计数。
17. **终端不做字符网格**：MoUI 没有逐键扫描和终端模拟，采用转写区 + 整行输入；不假装实现 VT 终端，避免半成品键盘/光标语义。
18. **终端轮询用 worker job 而不是 timer**：Linux 后端没有 GLib 主循环，`environment.timer()` 不 tick；自续约 job 让 X11 上也能按墙钟推进，同时只保留一个在飞 poll，不会堵住 worker 队列。
19. **远程复用系统 ssh**：不引入新协议栈，用户已有 SSH 配置、agent 和跳板机配置直接生效；代价是只支持远端 POSIX shell。

## 平台事实

- MoUI 0.6.2 的 Linux 服务桥已接入文本/二进制文件、目录和设置；旧文档中的 Linux text-file unavailable 不适用于当前源码。
- Windows UIA 与 Linux AT-SPI 的原生 accessibility readiness 仍为 false；首版只验收基础键盘访问、缩放和对比度，不宣称完整屏幕阅读器兼容。
- Linux/X11（无头 `:99` + Openbox、1280×800）已实测终端、远程面板与设置页的主路径；Windows 的运行时行为尚未在本机验证。
- MoUI 0.6.2 的 Linux host 没有接 `frame_clock`，动画原本按绘制帧 `+16ms` 合成，动画时长与帧率绑定；`wzzc-dev/MoUI#28` 给 Linux 补了单调时钟。合并前 `app/theme.mbt` 的 `overlay_motion()` 把 `motion.normal_ms` 归零作为兜底，保证弹窗首帧不透明。
- 本机绘制实测（release、1280×800、CPU raster）：一帧约 45ms —— 视图重建 19ms、全窗栅格化 21ms、present 4.4ms；异步泵再固定睡 8ms，因此上限约 20fps，动画和终端回显都受此约束。

## 许可与来源

- MoUI、MoUI Studio：Apache-2.0。
- `vendor/moui_richtext`：MoUI 0.6.2 / Apache-2.0 的本地分叉，许可原文见 `vendor/moui_richtext/LICENSE`，补丁说明见 `vendor/moui_richtext/README.mospace.md`。
- `mizchi/markdown`：MIT。
- `moonbitlang/async`、`moonbitlang/x`：Apache-2.0。
- `moonbitlang/openseek`：Apache-2.0；终端流控与启动参数只借鉴设计，未复制源码。
- momark 应用层未查到明确 license 字段；本计划只复用其设计思路和许可证明确的底层组件，未直接抽取 momark 应用源码。
- 思源笔记为 AGPL-3.0；本项目只借鉴产品设计，不引入其代码。

发布前仍需按实际依赖闭包补齐第三方许可与 NOTICE 审核。