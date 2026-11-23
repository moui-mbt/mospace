# 验证记录

本文件记录实际执行的检查与结果。未执行或未验证的项目明确标注，不用推断代替证据。

## 环境

- 日期：2026-11-19
- 主机：macOS 26.3，arm64
- MoonBit：`moon 0.1.20261117 (eb64713 2026-11-17)`，`moonc v0.10.21+06da1ed44 (2026-11-16)`
- 依赖基线：MoUI / RichText / renderer 0.6.2，`mizchi/markdown` 0.8.4，`moonbitlang/async` 0.22.5
- 构建时通过本机代理 `127.0.0.1:7897` 下载 Skia 预编译产物

## 平台矩阵

| 平台 | 编译 | 运行 | 输入法/无障碍 | 打包 |
| --- | --- | --- | --- | --- |
| macOS 26.3 arm64 | 通过 | 通过（首帧 + 真实交互） | 未完成矩阵 | 未做安装包 |
| Windows | 暂缓（用户决定不测试） | 未验证 | 未验证；MoUI UIA readiness 为 false | 未做 |
| Linux | 暂缓（用户决定不测试） | 未验证 | 未验证；MoUI AT-SPI readiness 为 false | 未做 |

`cmd/linux` 与 `cmd/windows` 的“构建产物”是在 macOS 上生成的 Mach-O 文件，经 `file` 检查不是 ELF/PE，不能作为目标平台构建证据。

## 已执行并通过

### 编译与构建

```sh
moon check --target native
moon build --target native
```

结果：

- `moon check --target native` 通过，0 errors。
- `moon build --target native` 通过，生成：
  - `cmd/macos`
  - `cmd/windows`
  - `cmd/linux`
  - `cmd/main`（模板入口）

这证明三平台入口可在 macOS 上交叉编译，不证明 Windows/Linux 运行时行为已验收。

### 自动化测试

```sh
moon test --target native
```

结果（最后一次完整运行）：

- 136 项测试通过，0 失败（含 opt-in 的本地 AI HTTP 探针；默认无 env 时跳过）。
- 覆盖：
  - 路径规范化、越界拒绝、相对链接计算、百分号编解码。
  - 资源分类、内容 revision、工作空间忽略规则。
  - UTF-8/BOM/CRLF 解码与编码往返、非法 UTF-8 拒绝。
  - 原子保存、冲突检测、unchanged 检测、回收站移动/列表/恢复冲突后缀/清空、目录列举。
  - 草稿与操作 journal 的 JSON 往返、损坏记录处理。
  - Markdown 标题/标签/别名/链接提取、代码围栏与行内代码排除。
  - 双链解析、反链、断链、草稿覆盖、中文搜索、过滤器、快速打开、链接偏移命中与标题锚点。
  - 重命名计划、移动笔记相对链接、引用事务、过期快照拒绝。
  - AI 会话取消/迟到事件、引用校验、上下文预算、provider 请求形状、提案 revision 校验。
  - 工作台文档 Store、标签、每标签编辑/阅读视图、分栏、布局 JSON、导航历史。
  - app 模型选择文件、草稿更新、provider 状态、分栏/AI 开关、链接跳转/失效/歧义提示、回收站列表/恢复/清空与两次确认、检查器显隐与自动展开。

### macOS 真实交互

通过 macOS Accessibility 驱动真实窗口：

1. 启动并加载 `/tmp/mospace-smoke`。
2. 点击 `notes/` 展开目录，看到 `设计.md` 与 `引用.md`。
3. 点击 `设计.md`，中心编辑区显示标题“设计”和正文“保存流程。”。
4. 启动时全库索引生效，右侧反链显示来自 `引用.md` 的“参见 [[设计]]”。
5. 状态栏显示“已打开 notes/设计.md · 组 1 · 标签 1”。
6. macOS 窗口使用透明标题栏，窗口背景与暖白工作台一致；内容在标题栏下方连续绘制。
7. 展开 `src/` 并打开 `save.mbt`，代码查看器显示 9 行、行号与 MoonBit 语法着色；查找 `rename` 自动选中第 6 行，点击“复制选中”后 `pbpaste` 得到该行。
7. 打开 `notes/设计.md`，通过编辑器输入更新内容，点击保存；磁盘文件与状态栏“已保存”一致。
8. 启动本地 fake OpenAI-compatible endpoint，在 AI 面板配置 endpoint/model/key，提问“保存流程是什么？”；回答完成，点击“插入笔记”并保存后，磁盘笔记包含回答、`[src:S1]` 和“来源”链接附录。

截图保存在 `docs/screenshots/mospace.png`。该验证证明最小纵向链路在 macOS 上真实工作，不覆盖 Windows/Linux、IME、拖放或 AI 真实请求。

### macOS 首帧启动

```sh
MOUI_FIRST_FRAME_EXIT=1 ./_build/native/debug/build/cmd/macos/macos.exe /tmp/mospace-smoke
```

结果：退出码 0，窗口与首帧成功创建。该检查只证明启动与首帧，不证明完整交互、输入法或视觉验收。

## 2026-11-16 导航与命令层复验

### 自动化

```sh
moon check --target native --deny-warn
moon test --target native
moon build --target native
```

结果：

- `moon check --target native --deny-warn` 通过，0 warnings / 0 errors。
- `moon test --target native`：104 项通过，0 失败。
- `moon build --target native` 通过；macOS 首帧 smoke 退出码 0。
- 新增覆盖：命令目录过滤与快捷键标签、命令面板窗口/选择、标签聚合、行内标签提取、最近文件解析与去重、脏文档重开保护、历史后退/前进、标签切换、分屏聚焦、标签页查询。

### macOS 真实交互

1. ⌘P 打开快速打开面板，方向键移动选中项，Enter 打开文件，面板关闭且不误触背景标签。
2. 左侧「标签」页签显示 `#架构 1`，点击标签后搜索框填入 `tag:架构` 并得到 1 篇结果。
3. 右侧「大纲」页签显示 `大纲 · 1 个标题`、`H1 引用`，标签页位于检查器顶部。
4. 双栏分屏下两栏各自显示标签条；非聚焦栏显示「只读预览」，点击其标签可切换聚焦。
5. 多标签时标签条围绕活动标签开窗，活动标签始终可见；左侧出现 `‹` / `›` 溢出指示。
6. 检查器在无活动文档时仍保持顶部对齐，不再垂直居中。
7. 保存路径使用原子写；新建笔记创建后自动打开。

## 2026-11-17 文件管理增强复验

- `moon check --target native --deny-warn`：0 warnings / 0 errors。
- `moon test --target native`：104 项通过，0 失败。
- 实机验证：
  1. 侧栏「文件 / 标签」右侧新增列表/图标切换；图标视图显示当前目录卡片。
  2. 活动文件卡片有强调色边框；Markdown/代码/图片使用不同图标色；名称按字典序、文件夹优先。
  3. 「导入」按钮打开系统文件选择器，选择外部 Markdown 后立即出现在网格、树与索引中，状态栏显示“已导入 1 个文件到 notes”。
  4. 同名再导入生成 `external-note-2.md` 等新文件名。
  5. 导入完成后无需手动刷新，网格即时更新。
- 未做自动化鼠标拖拽；拖放事件处理路径通过 `ImportFilesRequested` 消息单测覆盖。

### 已知限制

- 命令面板输入框需要先点击聚焦；MoUI 0.6.2 未暴露 `FocusRequest` 到视图层，方向键/Enter/Esc 可在未聚焦时工作。
- 双栏非聚焦栏为只读；同时编辑两栏需要独立选择/撤销状态，后置。
- 标签条溢出使用围绕活动标签的开窗，不是自由横向滚动；隐藏标签可通过 Ctrl+Tab 或 `‹`/`›` 到达。
- 未验证 1 万笔记规模下命令面板每键重排的 p95；当前为内存索引 O(n) 过滤。
- 导入目录不会递归复制；会跳过并提示。
- 工作空间内文件拖放不移动，避免绕过引用更新事务。
- 导入同步复制，超大文件可能短暂阻塞 UI；未实现进度与取消。

## 2026-11-17 UI 完成度复验

- `moon check --target native --deny-warn`：0 warnings / 0 errors。
- `moon test --target native`：104 项通过，0 失败。
- 实机拖动（合成鼠标事件）：
  1. 左侧文件栏分隔条向右拖动，栏宽增加，树/搜索/标签/图标视图随之重排。
  2. 右侧检查器分隔条向左拖动，检查器变宽，大纲页签仍位于顶部。
  3. 分栏中间分隔条向右拖动，左栏增宽、右栏收窄，两侧标签条保持可用。
  4. 布局宽度与分栏比例写入布局设置；重启后恢复。
- 新增单测覆盖：`LayoutState::resize_left/right/split` 夹取、`PaneResize` Started/Changed/Ended 状态机、双击重置。
- 已知缺口：MoUI 未暴露鼠标 cursor 样式，分隔条只能靠 8px 命中区与 hover 高亮提示。

## 2026-11-19 链接导航 / 回收站 / AI worker 复验

自动化检查：

```sh
moon check --target native --deny-warn
moon test --target native
moon build --target native
MOUI_FIRST_FRAME_EXIT=1 ./_build/native/debug/build/cmd/macos/macos.exe /tmp/mospace-smoke-...
```

结果：

- `moon check --target native --deny-warn`：0 warnings / 0 errors。
- `moon test --target native`：110 项通过，0 失败。
- `moon build --target native` 通过。
- macOS 首帧 smoke 退出码 0，输出 `macOS renderer presented first frame`。
- 新增自动化覆盖：
  - 编辑器链接偏移命中：重名 WikiLink 返回歧义提示、普通文本偏移不触发跳转。
  - 链接点击消息 `LinkTargetClicked`：`#保存流程` 定位到 `HeadingRecord.from`，缺失目标保持活动标签不变。
  - 回收站 worker job：列表、恢复后文件内容与索引刷新、清空并清空列表。
  - 清空回收站两次确认状态机：空站提示、首次确认警告、二次执行、完成提示。
  - 服务层：恢复冲突自动 `-1` 后缀、按批次清空。
- 尚未人工验证：真实鼠标 ⌘/Ctrl+点击编辑器链接、阅读视图链接点击、回收站页签布局以及恢复/清空按钮的真实窗口交互。上述路径目前由消息/状态机测试覆盖；链接点击部分已于 2026-11-20 用真实鼠标复核（见「岛屿式布局、链接色与 RichText 分叉复验」），其余仍未人工复核。

## 2026-11-20 Motty × Winc 视觉综合复验

自动化检查：

```sh
moon check --target native --deny-warn
moon test --target native
moon build --target native
MOUI_FIRST_FRAME_EXIT=1 ./_build/native/debug/build/cmd/macos/macos.exe /tmp/mospace-demo
```

结果：

- `moon check --target native --deny-warn`：0 warnings / 0 errors。
- `moon test --target native`：113 项通过，0 失败。
- `moon build --target native`：通过；仅余 linker `input verification failed` 提示，不影响产物。
- 首帧 smoke：退出码 0，输出 `macOS renderer presented first frame; exiting by request; title=MoSpace`。
- 新增自动化覆盖：
  - `app/design_wbtest.mbt`：`app_theme()` 的 palette 与 `ui_background`/`ui_surface`/`ui_text`/`ui_border`/`ui_accent` 一致；`window_background_color()` 与画布同值；关键令牌两两不同；`path_glyph` 对目录、代码、图片和其余类型分别返回 `¶`、`‹›`、`▧`、`·`。
  - `app/app_test.mbt`：嵌套行的 `RowHover` 只保留最内层 key，离开时仅清空仍匹配的 key。
  - `app/navigation_wbtest.mbt`：`ActivateTabInGroup` 聚焦另一分栏后，状态栏同步为 `已打开 notes/a.md`。
- 真机视觉检查（`/tmp/mospace-demo`，1280×800 窗口）：
  1. 顶栏品牌区不再与 macOS 交通灯重叠，搜索胶囊、⌘P/⌘ 提示与右侧主操作分层清晰。
  2. 活动栏顶部四个图标固定节奏，AI 入口沉底；窗口缩放时不再被挤压。
  3. 检查器大纲标题统计不再被截断；页签呈白色活动段 + 发丝描边。
  4. 状态栏路径 / 状态 / 统计 / 索引四段可读；切换已打开标签时状态文字跟随。
  5. `docs/screenshots/mospace.png` 与 `docs/screenshots/mospace-files.png` 由本轮界面重新生成。
- 已知缺口：Markdown 标题仍渲染为粗体无衬线（RichText 仅暴露单一 base font，衬线标题需要自定义 block view）；真实鼠标悬停与链接点击仍以合成事件抽查为主，未做完整人工矩阵；2026-11-20 已补链接点击矩阵（普通点击展开源码、⌘/Ctrl+点击与阅读直接点击跳转）。

## 2026-11-20 命令面板重构复验

自动化检查（窗口 1280×800，工作空间 `/Volumes/Data/Code/moon/MoSpace`）：

```sh
moon fmt
moon check --target native --deny-warn
moon test --target native
moon build --target native
MOUI_FIRST_FRAME_EXIT=1 ./_build/native/debug/build/cmd/macos/macos.exe
```

结果：

- `moon check --target native --deny-warn`：0 warnings / 0 errors。
- `moon test --target native`：123 项通过、0 失败（本轮新增 7 项）。
- `moon build --target native`：通过，仅余 linker `input verification failed` 提示。
- 首帧 smoke：退出码 0，输出 `macOS renderer presented first frame; exiting by request; title=MoSpace`。
- 新增自动化覆盖：
  - `palette snippets drop markdown markers and collapse whitespace`：`# 设计` + 空行 + `保存流程` 收敛为 `设计 保存流程`；反引号与星号被去掉；`#2`、`C#`、`话题#3` 保留。
  - `palette snippets clip by width, not by character count`：60 个 CJK 字裁到 46 字符（90 宽度单位 + 省略号），120 个 ASCII 裁到 91。
  - `palette path labels stay inside the detail column`：长路径裁到 72 单位以内并带省略号。
  - `palette tabs keep the query when the scope changes`：`PaletteModeChanged` 保留输入，只重置选中项。
  - `palette file names strip the directory`：`notes/2026/设计.md` → `设计.md`。
  - `search rows name the file behind a repeated heading`：同名标题 `# MoSpace` 的两条结果分别带 `README.md`／`NOTES.md` 标签。
  - `palette tab hover keys are scoped per mode`：`palette:tab:*` 只点亮对应页签的悬停态。
- 真机视觉检查：
  1. 顶栏「命令面板」按钮（`button 4 of group 1 of window 1`）打开命令态：三段范围轨道（文件/命令/搜索）、右侧 `⌘⇧P` 键帽、7 行命令、分组字形 `→`、选中行 2pt 强调条 + `ui_accent_soft`、页脚 `28 项结果 · 第 1 项 · ↑↓ 选择 ↵ 打开 esc 关闭`。截图见 `docs/screenshots/mospace-palette.png`。
  2. 活动栏「快速打开」按钮（`button 9`）打开文件态：6 行两行式结果、`¶`／`‹›` 字形、`笔记`／`代码` 右列、`⌘P` 键帽、无预留空白。截图见 `docs/screenshots/mospace-quick-open.png`。
  3. `key code 53`（Esc）能关闭面板，关闭后窗口与打开前逐字节一致。
  4. 搜索态：临时把 `PaletteOpen` 的查询 seed 为「设计」并让顶栏按钮指向 `Search`，确认片段在 540pt 内不再被截断、右侧显示 `README.mbt.md:11` 形式标签；验收后已回退两处临时补丁并重新构建（`grep` 确认无残留 seed）。
- 交互限制（本轮实测）：
  - 面板输入框没有程序化聚焦 API，`keystroke` 与 `⌘⇧P` 等合成按键无法进入输入框，键盘筛选只能靠真实手打；这是 MoUI 0.6.2 的缺口，不是本项目的接线问题。
  - overlay 子树不在无障碍树里（AX 只暴露侧栏搜索框），页签、行、输入框都无法用辅助功能点击；`click at {x,y}` 与 MoSpace 坐标系不一致（一次点击落到侧栏 `README.md` 行），因此没有用坐标点击验证面板内部。

## 2026-11-20 链接检查器与文本裁剪复验

自动化检查（窗口 1280×800，工作空间 `/tmp/mospace-demo`）：

```sh
moon fmt
moon check --target native --deny-warn
moon test --target native
moon build --target native
MOUI_FIRST_FRAME_EXIT=1 ./_build/native/debug/build/cmd/macos/macos.exe /tmp/mospace-demo
```

结果：

- `moon check --target native --deny-warn`：0 warnings / 0 errors。
- `moon test --target native`：127 项通过、0 失败（本轮新增 4 项）。
- `moon build --target native`：通过，仅余 linker `input verification failed` 提示。
- 首帧 smoke：退出码 0，输出 `macOS renderer presented first frame; exiting by request; title=MoSpace`。
- 新增自动化覆盖：
  - `inline link spans are absolute offsets into the document`：H1/H2、段落、列表项、引用内的 `[[…]]`，用 span 切片得到的文本等于原文片段，且 `span_from` 等于该片段在文档中的字符下标；修复前只有块内相对偏移，反链上下文会落到文档开头。
  - `backlink context is centered on the real link offset`：README 前缀超过 60 字时，反链上下文仍以真实链接为中心，带 `…` 前缀并包含链接前的 `入口：`。
  - `fit_text` 白盒测试：`fit_budget(220, 11) == 200`；`## 标题` 在 48 单位内分别保留标记或去掉标记；10 个 ASCII 字符在 24 单位预算下裁成 `aa…`（修复前省略号会把最后一个字顶出可用宽度）。
  - 面板裁剪快照随规则更新：50 字 CJK 片段收敛到 49 字符，短 ASCII 标题 71→69。
- 真机视觉检查（`/tmp/mospace-demo`）：
  1. 链接页反链卡片：标题 + 右对齐来源标签（`README.md`）+ 围绕 `[[产品设计]]` 截取的上下文，尾部 `…` 完整落在卡片内；hover 时描边转为强调色，整卡点击经 `OpenLocation` 跳转。
  2. 出链（`研究记录`、`索引与搜索`）、标签与断链共用同一行组件，断链使用 `ui_danger`，行 hover 由 `RowHover` 驱动。
  3. 截图见 `docs/screenshots/mospace-links.png`。
- 截图重新采集：本轮把窗口移到 (100, 100) 再截取，避开 macOS 通知横幅对右上角的遮挡；`docs/screenshots/mospace-palette.png`、`docs/screenshots/mospace-quick-open.png` 用临时 `PaletteOpen` seed 重新采集后已回退，`grep` 确认 `app/program.mbt` 与 HEAD 一致。

## 2026-11-20 阅读模式与 WikiLink 渲染

命令：

```sh
moon fmt
moon info
moon check --target native --deny-warn
moon test --target native
moon build --target native
MOUI_FIRST_FRAME_EXIT=1 ./_build/native/debug/build/cmd/macos/macos.exe /tmp/mospace-demo
```

结果：

- `moon check --target native --deny-warn`：0 warnings / 0 errors。
- `moon test --target native`：131 项通过、0 失败（本轮新增 4 项白盒测试，另在 2 项既有测试中补充断言）。
- `moon build --target native`：通过，仅余 linker `input verification failed` 提示。
- 首帧 smoke：退出码 0，输出 `macOS renderer presented first frame; exiting by request; title=MoSpace`。
- 新增自动化覆盖：
  - `wiki links become viewer links with encoded targets`：`[[产品设计]]`、`[[notes/queue|队列]]`、`[[notes/queue#目标]]` 改写成 `[label](mospace-wiki:…)`，片段分隔符 `#` 编码为 `%23` 后随目标一起保留。
  - `wiki target round trips through the viewer scheme`：含空格、括号的目标与标题片段经 `wiki_link_url` → `parse_wiki_link_url` 往返不变；普通 Markdown 目标返回 `None`。
  - `code spans keep wiki markup literal`：行内代码与围栏代码块中的 `[[x]]` 不改写，正文中的仍改写。
  - `embeds and empty targets stay untouched`：`![[pic.png]]` 与 `[[#目标]]` 保持原样。
  - 既有测试补断言：`ToggleReadMode` 与 `ToggleSourceMode` 互斥；`LinkTargetClicked` 收到 `wiki_link_url("设计","保存流程")` 时打开 `notes/设计.md` 并记住标题偏移。
- 设计说明：RichText 的 `markdown_viewer` 只通过标准 Markdown 链接回报点击（`markdown_editor_link_context_at_caret` 要求 `](` 边界）；2026-11-20 起 vendor 分叉的解析器也产出 WikiLink 节点，但阅读侧仍保留 `[[…]]` 改写以维持既有点击路径。阅读模式与分栏只读栏在渲染前把 `[[目标#片段|别名]]` 改写为 `[别名](mospace-wiki:<百分号编码的目标[#片段]>)`，点击回到 `LinkTargetClicked` 后按前缀识别、`percent_decode` 解码、`split_fragment` 拆分，再走与编辑区一致的 `@domain.Wiki` 解析路径；歧义与缺失仍在状态栏说明，不误跳转。
- 分栏只读栏同时补上滚动容器：长笔记此前会被固定高度裁掉，现在可滚动阅读。
- 真机视觉检查（`/tmp/mospace-demo`）：**本轮未取得新截图**。采集时宿主显示器处于休眠/锁屏状态，`screencapture` 只得到桌面壁纸（无菜单栏、无 Dock），`caffeinate -u` 与 `NSRunningApplication.activate` 均未唤醒；不以此伪造视觉证据。窗口 chrome、按钮态与链接颜色由视图代码审阅 + 首帧 smoke 确认，真实截图待显示器可用时补采。
- 截图资产保持上一轮：`docs/screenshots/mospace.png`、`mospace-files.png`、`mospace-palette.png`、`mospace-quick-open.png`、`mospace-links.png`（本轮未重新生成）。

## 2026-11-20 阅读模式按面板化

目标：把阅读模式从全局开关改成标签自己的视图状态，并把阅读排版、工具栏和标签标记收敛成一套可持久化的面板行为。

命令（窗口 1280×800，工作空间 `/tmp/mospace-demo`）：

```sh
moon fmt
moon info
moon check --target native --deny-warn
moon test --target native
moon build --target native
MOUI_FIRST_FRAME_EXIT=1 ./_build/native/debug/build/cmd/macos/macos.exe /tmp/mospace-demo
```

结果：

- `moon check --target native --deny-warn`：0 warnings / 0 errors。
- `moon test --target native`：133 项通过、0 失败（本轮新增 2 项，另补既有断言）。
- `moon build --target native`：通过，仅余 linker `input verification failed` 提示。
- 首帧 smoke：退出码 0，输出 `macOS renderer presented first frame; exiting by request; title=MoSpace`。
- 新增自动化覆盖：
  - `reading view is a pane state that survives reopening`：`NoteRead` 标签重新以 `NoteEdit` 打开时仍保持阅读；`set_view` 对缺失路径/未变化返回 false；布局 JSON 的 `note-read` 往返为 `note-edit`；无活动标签时 `set_active_view` 返回 false。
  - `reading mode is per pane and survives reopening and restart`：分屏右栏独立进入阅读、左栏保持编辑；序列化后仍是 `note-read`；`OpenLocation` 重开后右栏仍阅读。
- 真机视觉检查（`/tmp/mospace-demo`）：
  1. 用 AX 点击编辑工具条的「阅读」按钮，`defaults read macos.exe 'mospace:layout:/tmp/mospace-demo'` 中该标签由 `"note-edit"` 变为 `"note-read"`。
  2. 阅读面板：工具栏收敛为「编辑 / 源码」，撤销/重做与查找隐藏；标签条右侧出现强调色 `阅` 标记；状态栏显示「阅读模式：正文按阅读行宽排版，链接可跳转。」。
  3. 正文按 680pt 行宽、15pt 字号排版；滚动到底部时 `参见 研究记录 与 索引与搜索。` 以强调色链接呈现，可直接点击。
  4. 截图：`docs/screenshots/mospace-reading.png`（阅读行宽与链接）、`docs/screenshots/mospace-reading-top.png`（「编辑」入口与 `阅` 标记）。
- 快捷键说明：本轮用合成 `⌘⇧R` keystroke 未能触发切换，改用 AX 点击完成实机切换；快捷键仍在 `commands.mbt` 命令目录与单测中覆盖，真实键盘尚未复核。根因与修复见下一节「专注模式与 Shift 快捷键」。
- 未覆盖：布局跨进程重启的整窗恢复、Windows/Linux；阅读模式内的真实鼠标链接点击已由 2026-11-20 复验补齐。

## 2026-11-20 专注模式与 Shift 快捷键

目标：补一个不写入布局的临时专注视图，并修复所有 ⌘⇧ 组合静默失效的问题。

命令（窗口 1280×800，工作空间 `/tmp/mospace-demo`）：

```sh
moon fmt
moon info
moon check --target native --deny-warn
moon test --target native
moon build --target native
MOUI_FIRST_FRAME_EXIT=1 ./_build/native/debug/build/cmd/macos/macos.exe /tmp/mospace-demo
```

结果：

- `moon check --target native --deny-warn`：0 warnings / 0 errors。
- `moon test --target native`：135 项通过、0 失败（本轮新增 2 项）。
- `moon build --target native`：通过，仅余 linker `input verification failed` 提示。
- 首帧 smoke：退出码 0，输出 `macOS renderer presented first frame; exiting by request; title=MoSpace`。
- 新增自动化覆盖：
  - `focus mode hides columns without rewriting the saved layout`：默认 `focus_mode=false`、左右栏均为 true；`ToggleFocusMode` 隐藏两栏、状态栏与命令标签改为退出文案，但 `layout.show_left/show_right` 不变；再次切换恢复「已退出专注模式。」，布局仍未改写。
  - `shifted shortcuts also register the uppercase key macOS reports`：命令目录中「专注模式」同时有 `d`/`D`，「切换阅读模式」同时有 `r`/`R`；`shifted_key_variant("d") == Some("D")`，`"/"` 与 `"Tab"` 返回 `None`。
- Shift 快捷键根因：MoUI 的 `KeyboardShortcut::matches` 对按键文本做精确比较，而 macOS `charactersIgnoringModifiers` 对 Shift+字母返回大写（`D`/`R`/`P`）。命令目录此前只注册小写键，导致 ⌘⇧P、⌘⇧R、⌘⇧D 全部静默失效。修复方式是在 `app_program_commands` 中为单个小写字母补注册大写变体，标点与功能键不重复注册。
- 真机交互（`/tmp/mospace-demo`，窗口捕获用 `screencapture -x -o -l <window-id>`，不抢焦点）：
  1. `⌘⇧D` 进入专注模式：48pt 活动栏、文件栏和检查器同时收起，编辑纸面在窗口内居中（约 1008pt），顶栏按钮变为带描边的「退出专注」，状态栏显示「专注模式：文件栏与检查器已隐藏，⌘⇧D 退出。」。
  2. 再次 `⌘⇧D` 退出：三栏恢复，状态栏显示「已退出专注模式。」；布局设置没有被专注切换改写。
  3. `⌘⇧P` 打开命令面板（此前后合成按键无法打开），面板列出 30 项命令，「快速打开文件」显示 `⌘P`、「命令面板」显示 `⌘⇧P`。
  4. `⌘⇧R` 切换阅读模式：标签条出现 `阅`，工具栏收敛为「编辑 / 源码」，正文按 680pt 行宽重排，状态栏显示阅读模式说明；再次按下回到编辑态。
- 截图：`docs/screenshots/mospace-focus.png` 由实机专注模式窗口截取（不进入其他应用前台）。
- 已知缺口：专注模式是进程内临时状态，重启后回到上次保存的布局（有意设计）；检查器显隐已独立持久化，见下一节。仍无程序化焦点 API；真实鼠标矩阵未覆盖。

## 2026-11-20 检查器显隐与重启恢复

目标：给检查器一个可持久化的收起/展开入口，并借一次跨进程重启验证布局字段恢复。

命令（窗口 1280×800，工作空间 `/tmp/mospace-demo`）：

```sh
moon fmt
moon info
moon check --target native --deny-warn
moon test --target native
moon build --target native
MOUI_FIRST_FRAME_EXIT=1 ./_build/native/debug/build/cmd/macos/macos.exe /tmp/mospace-demo
```

结果：

- `moon check --target native --deny-warn`：0 warnings / 0 errors。
- `moon test --target native`：136 项通过、0 失败（本轮新增 1 项，另补既有快捷键断言）。
- `moon build --target native`：通过，仅余 linker `input verification failed` 提示。
- 首帧 smoke：退出码 0，输出 `macOS renderer presented first frame; exiting by request; title=MoSpace`。
- 新增自动化覆盖：
  - `inspector visibility toggles and reopens from inspector commands`：默认 `show_right=true`；`ToggleInspector` 收起后为 false、状态「检查器已隐藏，⌘⌥I 恢复。」；再次切换为 true、状态「已显示检查器。」；隐藏时 `SetInspectorTab(Trash)` 先展开再切页；隐藏时 `ToggleAiPanel` 打开 AI 而不是误切到链接页。
  - 既有快捷键标签测试补 `primary_alt_shortcut("i").display() == "⌘⌥I"`，确认 primary+alt 组合会显示修饰键。
- 真机交互（窗口捕获用 `screencapture -x -o -l <window-id>`，不抢焦点）：
  1. 在 MoSpace 窗口内合成 `⌘⌥I`：检查器整栏收起，编辑区占满整宽，状态栏显示「检查器已隐藏，⌘⌥I 恢复。」，活动栏 `▤` 取消激活态。
  2. `defaults read macos.exe 'mospace:layout:/tmp/mospace-demo'` 中 `show_right` 为 `false`；截图 `docs/screenshots/mospace-inspector-hidden.png`。
  3. 结束进程后重新启动同一工作空间：检查器仍保持收起，活动标签恢复为 `研究记录.md`，`产品设计.md` 标签仍显示 `阅` 阅读标记。这是布局 JSON 跨进程恢复的首次端到端证据。
  4. 用 AX 点击活动栏「显示或隐藏检查器」（`button 13 of group 1 of window 1`）：检查器重新出现，状态「已显示检查器。」。
  5. 再次收起后，用 AX 点击「AI 助手」（`button 15`）：检查器展开并停在 AI 页，状态同为「已显示检查器。」，不会把 AI 入口误切到链接页；`defaults` 中 `show_right` 回到 `true`。
- 截图：`docs/screenshots/mospace-inspector-hidden.png` 由实机窗口截取。
- 已知缺口：真实鼠标点击活动栏 `▤` 未单独复核（本轮用 AX 点击）；分栏比例、窗口尺寸和滚动位置未随重启逐一验证；检查器按钮没有可见 tooltip，入口可发现性仍依赖图标语义与命令面板。

## 2026-11-20 岛屿式布局、链接色与 RichText 分叉复验

### 自动化

- `moon fmt`：退出 0，无待格式化输出。
- `moon info`：退出 0，无待更新接口。
- `moon check --target native --deny-warn`：退出 0，无警告/错误（123 个任务）。
- `moon test --target native`：142/142 通过，0 失败；新增 `outgoing links exclude self references`。
- `moon build --target native`：退出 0，产出 macOS/Linux/Windows/main 四个入口。
- `MOUI_FIRST_FRAME_EXIT=1 ./_build/native/debug/build/cmd/macos/macos.exe /tmp/mospace-demo`：退出 0，输出 `macOS renderer presented first frame`。
- `git diff --check`：退出 0。

### macOS 真机视觉与交互

窗口 1280×800，位置 (320, 74)，工作空间 `/tmp/mospace-demo`，截图按 2× 采集：

1. 岛屿布局：左文件栏 378–636、编辑区 652–1204、检查器 1208–1588（屏幕 pt），栏间 8pt；三块均为白色卡片、10pt 圆角、1pt 发丝边框，浮在 `(243,241,235)` 纸面上。
2. 标签条：40pt 高；活动标签白卡 + 2pt 强调线；右端 `▤` 与 `＋`；5 个标签时 `‹ ›` 已出现（未单独点击翻页）。标签条 `▤` 与活动栏共用 `ToggleInspector`；收起/展开本轮用 AX 点击活动栏入口验证，标签条同名入口未单独点击。
3. 阅读 / WYSIWYG：都是 15pt；常规均为 680pt measure，专注模式 760pt；此前已在 8 个行带抽样验证行高像素一致；本轮复核阅读链接与编辑链接同色。
4. 链接色：编辑态 `产品设计`、`Motty 段`、`外链` 与阅读态同名链接均采样 `(45,106,90)`；全图不再出现默认蓝 `(33,115,240)`。
5. 普通点击：编辑态点击 `外链` 后，行内展开 `[外链](https://example.com)`，光标落在链接上，标签与状态栏未切换；WikiLink 走同一条 caret reveal 路径（源码行为审阅）。
6. ⌘-点击：先 `/tmp/cmdhold 763 747` 产生 flags-changed，再 `/tmp/plainclick 763 747`，从 `研究记录` 打开 `产品设计`，状态栏「已打开 notes/产品设计.md」。
7. 阅读点击：用 System Events 将 MoSpace 置前台后，点击阅读态 `产品设计`（屏幕约 748,741），同样打开 `notes/产品设计.md`；不置前台时点击会被前台其它应用截获，这是验证脚本的注意点，不是应用缺陷。
8. 出链：`产品设计` 的链接页显示 2 条出链（`研究记录`、`索引与搜索`），有别名时行文「别名 → 目标」，均为强调色；自引用不出现在列表。
9. 截图：`docs/screenshots/` 下 9 张资产换为 2560×1600 实机窗口截取（hero、文件图标、链接、收起检查器、专注、命令面板、快速打开、阅读、阅读入口）。

### 已知缺口

- 上一轮只验证 1280 宽窗口；960×760 窄窗口已在「窄窗口与编辑岛圆角复验」一节补齐，更窄布局被 macOS 钳制在 960pt。
- 链接 hover 光标形状、触控板双指手势与 Windows/Linux 未验证。
- `moui_richtext` 经 registry 0.8.0 依赖；WikiLink、阅读器调色板与表格修复由上游提供并有上游测试，MoSpace 只保留 `mospace-wiki:` scheme 解码与双链回归测试。

## 2026-11-20 窄窗口与编辑岛圆角复验

### 自动化

- `moon fmt`：退出 0，无待格式化输出。
- `moon info`：退出 0，无待更新接口。
- `moon check --target native --deny-warn`：退出 0，无警告/错误。
- `moon test --target native`：142/142 通过，0 失败。
- `moon build --target native`：退出 0，产出 macOS/Linux/Windows/main 四个入口。
- `git diff --check`：退出 0。

### macOS 真机视觉与交互（960×760）

窗口 960×760、位置 (320,78)，工作空间 `/tmp/mospace-demo`，侧栏收起（活动栏 `≡`），分栏两栏各约 250pt，检查器停在「链接」，截图按 2× 采集：

1. 编辑岛圆角：`editor_card` 的 10pt 外框内套 `@views.rounded_clip(radius=9.0)`，把 40pt 标签条、1pt 分隔线与正文一起裁进圆角。截图中编辑岛四个角都是平滑四分之一圆，不再出现「标签条与正文的纯色背景把四角切成方角」。
2. 标签条密度：250pt 栏内 `研究记录.md` 名字完整，关闭钮与 `＋` 未被裁切；槽宽下限 104pt 以下才收起标签、出 `‹ ›`。
3. 标签条 `▤`：该栏宽 <420pt，右端不渲染 `▤`；活动栏的 `▤` 仍在（rail 第 5 个图标），入口没有变成死路。
4. 编辑工具条：活动栏为编辑态、宽 ≈250pt，`compact` 与 `dense` 同时生效：无查找、无基名，只剩 `↶ ↷` 与「阅读 / 源码」，最右按钮完整贴住工具条右缘；阅读态阈值 216pt，250pt 时仍显示基名。
5. 非活动栏只读：左栏 `README.md` 顶部为「只读预览」，正文按 15pt/680pt 排版并可滚动；点击其标签可聚焦（沿用 2026-11-19 复验）。
6. 导航：从检查器「链接」页点击出链 `研究记录`，活动栏标签切到 `notes/研究记录.md`，状态栏「已打开 notes/研究记录.md」，链接页同步为 1 条反链 + 1 条出链。
7. 最小窗口：请求 860/800/700/600 的宽度都被 macOS 标题栏钳成 960；`960×760` 是本轮可取证的最窄布局。
8. 截图：新增 `docs/screenshots/mospace-narrow.png`（960×760，2× → 1920×1520）。

### 已知缺口

- 小于 960pt 的窗口宽度由 macOS 标题栏钳制，无法实机取证；极窄 `‹ ›` 翻页仍未逐张点击。
- 非活动栏正文内的链接当时要先点标签聚焦；这条交互已在「分栏聚焦与纸面宽度统一复验」里改成整块背景栏可聚焦、链接先聚焦再跳转。
- Windows/Linux、光标形状与触控板手势未验收。

## 2026-11-20 分栏聚焦与纸面宽度统一复验

### 自动化

- `moon fmt`：退出 0，无待格式化输出。
- `moon info`：退出 0，无待更新接口。
- `moon check --target native --deny-warn`：退出 0，无警告/错误。
- `moon test --target native`：144/144 通过，0 失败；新增 `a click in the body of a background split pane focuses it` 与 `a link click in a background pane focuses it before navigating`。
- `moon build --target native`：退出 0，产出 macOS/Linux/Windows/main 四个入口。
- `git diff --check`：退出 0。

### macOS 真机视觉与交互（960×760）

窗口 960×760、位置 (320,78)，工作空间 `/tmp/mospace-demo`，侧栏收起，分栏两栏各约 250pt，检查器停在「大纲」，截图按 2× 采集：

1. 背景栏聚焦：右栏活动（状态栏「组 2/2」）时点左栏正文 (455,363)，左栏工具栏从「只读预览」变「编辑 / 源码」，右栏改成「只读预览」，检查器大纲换成左栏 README 的 H1/H2，状态栏变「组 1/2」。
2. 幂等：再点已经是活动栏的右栏正文，截图与基线 md5 相同（无重排、无视觉变化）；`FocusGroup` 对已激活/越界组原样返回的空操作由白盒测试断言。
3. 背景栏链接：回到右栏活动后，在左栏 README 正文点 WikiLink「产品设计」 (465,616)，左栏先成为活动栏、再把标签切到 `notes/产品设计.md` 并停在编辑态（工具栏为 `↶ ↷ 阅读 源码`，说明链接打开的新标签默认落在编辑视图），状态栏「已打开 notes/产品设计.md」，检查器大纲换成该笔记的 4 个标题；右栏 `notes/研究记录.md` 仍是「只读预览」，目标没有落进右栏。
4. 纸面宽度：同一份 README 在 250pt 左栏里，阅读态纸面与右栏只读预览的文本行盒逐条相同（两处都走 `markdown_pane` + `markdown_viewer`；14 条行带，x/y 端点差 ≤1px，例：y557-587 x178-522、y607-634 x178-534、y656-684 x177-533），聚焦前后不重排；编辑态与阅读态的逐行对比见下一节第 4 条。
5. 右侧裁切：去掉 240pt 纸面下限后正文完整落在卡片圆角内；此前每行右端有 4–8pt 被 `rounded_clip` 裁掉。
6. 截图：新增 `docs/screenshots/mospace-pane-focus.png`（背景栏点击后聚焦的编辑态）与 `docs/screenshots/mospace-pane-link.png`（背景栏链接先聚焦再跳转）。

### 已知缺口

- 两栏同时停在阅读态时的滚动位置与选区未逐项复核。
- 小于 960pt 的窗口仍被 macOS 标题栏钳制；Windows/Linux、光标形状与触控板手势未验收。

## 2026-11-20 顶栏命令胶囊与编辑 / 阅读行带复验

### 自动化

- `moon fmt`：退出 0，无待格式化输出。
- `moon info`：退出 0，无待更新接口。
- `moon check --target native --deny-warn`：退出 0，无警告/错误。
- `moon test --target native`：144/144 通过，0 失败；本轮只改视图，未新增测试。
- `moon build --target native`：退出 0，产出 macOS/Linux/Windows/main 四个入口。
- `git diff --check`：退出 0。

### macOS 真机视觉与交互（960×760）

窗口 960×760、位置 (320,78)，工作空间 `/tmp/mospace-demo`，侧栏收起，分栏两栏各约 250pt，检查器停在「大纲」，截图按 2× 采集：

1. 命令胶囊：顶栏原来只有一个 32×30pt 的幽灵 `⌘` 按钮，与 196pt 搜索胶囊不是同一套视觉语法。现在换成 88×30pt 胶囊：`ui_surface_alt` 底、7pt 圆角、1pt `ui_border_soft` 描边、6pt 内边距，内部是「命令」标签（11.5pt）与 40pt「⌘⇧P」键帽（白面 + 1pt 描边、等宽 9.5pt）；整块 `.on_tap(PaletteOpen(PaletteMode::Commands))`，无障碍标签「命令面板 ⌘⇧P」。
2. 960pt 预算：加胶囊但未压缩时顶栏把「打开目录」挤出窗口。为把两枚胶囊（196 + 88pt）连同右侧动作压回 960pt，搜索胶囊 238→196pt、其文案 150→120pt、品牌副标题 150→128pt；2× 截图上两枚胶囊的描边外框分别约 392px 与 176px（196/88pt），右端仍留约 10pt 内边距，「打开目录」完整可见。
3. 点击：胶囊在屏幕坐标约 x 871.5–959.5、y 90.5–119（窗口原点 (320,78)），用 (915,105) 点击。外部脚本只把窗口置前时，第一次点击被 macOS 用作激活窗口（截图 md5 不变），第二次点击才打开命令面板（md5 `230ffceb26aef84bb0c1d3c365e7e19f`）；点面板输入框后按 Esc 关闭，回到基线 md5 `c47fe7691a822603f4384777873cb099`。
4. 编辑 / 阅读行带：同一份 `notes/产品设计.md` 停在 250pt 左栏，先在编辑态截图（md5 `fce8ecafdd2a99b605d2c45cc4f4fb0d`），再点工具条「阅读」截图（md5 `7e36b476220ad841c5cd7ae0aa9ca6ea`）；两态各 15 条墨迹行带，14 条 x/y 端点差 ≤1px（例：y596-626，编辑 x177-539、阅读 x178-538），只有最底部被裁的最后一行不同：编辑 y1400-1413 x178-534、阅读 y1399-1417 x178-535，阅读态多露出约 4pt。
5. 截图：新增 `docs/screenshots/mospace-command-pill.png`（960×760 窗口，2× 采集 1920×1520）。

### 已知缺口

- 合成 ⌘P / ⌘⇧P 在本机脚本环境不触发（同一脚本的纯 Esc 能到达应用），本轮命令胶囊只做真实鼠标点击复核，未宣称快捷键路径回归。
- 小于 960pt 的窗口仍被 macOS 标题栏钳制；Windows/Linux、光标形状与触控板手势未验收。

## 2026-11-20 侧栏图标网格列宽与窄分栏预览行带复验

### 自动化

- `moon fmt`：退出 0，无待格式化输出。
- `moon info`：退出 0，无待更新接口。
- `moon check --target native --deny-warn`：退出 0，无警告/错误。
- `moon test --target native`：146/146 通过，0 失败；新增 `app/layout_wbtest.mbt` 的 2 个布局测试。
- `moon build --target native`：退出 0，产出 macOS/Linux/Windows/main 四个入口。
- `git diff --check`：退出 0。

### macOS 真机视觉与交互（960×760）

窗口 960×760、位置 (320,78)，工作空间 `/tmp/mospace-demo`，侧栏展开并切到图标视图，分栏两组加检查器「大纲」，截图按 2× 采集：

1. 侧栏图标网格：默认 224pt 侧栏的内容盒是 197.5pt（10pt 内边距 + 1pt 边框，`inner = width − 22`）。旧算式把卡片宽写成 `width / 2.0 − 4`，同时底栏提示固定 230pt、空态文案固定 220/240pt，居中列因此被撑到 246pt，整列右移后第二列只剩约 73.5pt，`研究记录.md` 在卡片边被切断。改用 `grid_cell_width(width) = ((width − 6) / 2 − 2).max(56)` 后，实测两列内容盒 x 67.5–162 与 168–261.5（94.5 / 93.5pt），两列等宽、名称完整，右端距 265pt 内容边 3.5pt。
2. 预览行带：960pt 下同时打开侧栏、两栏分栏（约 163 / 161pt）与检查器时，只读岛内容盒约 127pt。旧行宽 `(width − 84).max(80)` 取到 144pt，超出内容盒后尾部「只读预览」被 `rounded_clip` 切掉；新预算为 `width − 64`，`产品设计.md` 与「只读预览」都完整落在卡片圆角内。3× 放大图（1200×345，`docs/screenshots/mospace-preview-header.png`）确认标签右端仍在 1pt 边框以内，右侧仍有余量。
3. 空态与提示：网格空态文案改为 `(width − 20).max(120)`、底栏提示改为 `(width − 32).max(120)`，两者不再用固定 220/230pt；窄侧栏下文案自行裁短，列宽只由内容盒决定。
4. 截图：新增 `docs/screenshots/mospace-grid-columns.png`（960×760 全窗，2× 采集 1920×1520，含图标网格两列、只读预览与检查器）与 `docs/screenshots/mospace-preview-header.png`（只读行带 3× 放大 1200×345）。

### 已知缺口

- 960pt 三栏并排时每栏约 160pt，正文按字符折行；本轮未强制最小栏宽，长行阅读体验待专门设计。
- 小于 960pt 的窗口仍被 macOS 标题栏钳制；Windows/Linux、光标形状与触控板手势未验收。

## 2026-11-20 侧栏视图开关收成一枚与标签栏尾部实测预留复验

### 自动化

- `moon fmt`：退出 0。
- `moon info`：退出 0，无待更新接口。
- `moon check --target native --deny-warn`：退出 0，无警告/错误。
- `moon test --target native`：152/152 通过，0 失败；新增侧栏轨道/开关预留 2 个白盒测试，另有窄头部行宽与堆叠按钮测试。
- `moon build --target native`：退出 0。
- `git diff --check`：退出 0。

### macOS 真机视觉与交互（960×760）

窗口 960×760、位置 (320,78)，工作空间 `/tmp/mospace-demo`，截图按 2× 采集 1920×1520：

1. 根因：MoUI 的按钮布局宽度取 `max(min_size.width, 字形 advance + control_padding_x * 2)`，桌面端内边距 12pt，所以单字形图标按钮实际约 33–34pt、`‹ ›` 约 30pt。此前把 `width=26/30` 当成布局预算，尾部控件比预算大 3–7pt：侧栏第二枚开关越过内容盒、标签栏 `▤` 顶到卡片圆角，被 `rounded_clip` 切掉右侧。
2. 侧栏：两枚按钮 + 轨道在 198pt 内容盒需要 132 + 6 + 4 + 6 + 34 + 2 + 34 = 218pt，必然溢出。现在收成一枚切换（列表态 `▦`、网格态 `☰`），并按实测 34pt 预留；960×760 实测侧栏岛 55.5–296.5pt、内容盒右界 285.5pt，`▦` 字形 x 263.5–272.5pt，右端余 13pt。点击（屏幕 588,192）切到图标视图后按钮变 `☰` 胶囊，再点回列表视图，两种宽度都不压边框。
3. 标签栏：右端群组按 60pt（两枚 30pt 翻页）+ 34pt（`+`）+ 34pt（`▤`）预留，`toggle_width` / `add_width` 同实测一致。960×760 单栏、检查器收起时编辑岛 305.5–951.5pt，`▤` 字形 x 929–938pt，距岛右界 13.5pt；2× 放大图中字形与 1pt 边框之间仍有一条纸面空隙。
4. 窄分栏头部：点活动栏 `◫` 拆成两栏后，右岛 176.5pt、编辑岛内容盒 142.5pt（<206pt 阈值），头部改成两行——路径 `notes/研究记录.md` 独占一行，`阅读 / 源码` 两枚 48pt 按钮 + 4pt 间距共 100pt 占第二行；两行都落在岛内。实机点 `源码`（屏幕 940,239）切到源码态，按钮变成 `预览` 胶囊；再点同一处回到渲染态，窄头部仍保持两行。
5. 截图：新增 `docs/screenshots/mospace-icon-slot.png`（全窗）、`docs/screenshots/mospace-icon-slot-zoom.png`（上：侧栏开关与卡边；下：标签栏 `▤` 与岛边）、`docs/screenshots/mospace-narrow-header.png`（分栏两岛堆叠头部）、`docs/screenshots/mospace-narrow-header-zoom.png`（右岛头部 3× 放大）。

### 已知缺口

- 侧栏拖到 180pt 最小宽度时未逐档截图；`sidebar_track_width` / `sidebar_shows_view_toggle` 已有 120–420pt 白盒断言，但真实拖动后的视觉未逐张留存。
- 合成 ⌘\ 在脚本注入下没有触发拆分编辑区（同一脚本的纯 Esc 可达应用），实机改用活动栏 `◫`；快捷键路径未在本轮宣称通过。
- 单栏 + 检查器收起时点 `◫` 曾让窗口消失一次，本轮多次拆分/合并均未复现，缺少崩溃报告，暂记为未解释观察。
- 小于 960pt 的窗口仍被 macOS 标题栏钳制；Windows/Linux、光标形状与触控板手势未验收。

## 已实现但未完成全量验收

- **三平台运行时**：Windows/Linux 只在 macOS 上交叉编译，未启动真实系统验证。
- **中文 IME / 组合输入 / emoji 字体回退 / 拖放 / 剪贴板 / DPI**：未做人工与自动化矩阵。
- **代码查看选择复制**：当前提供“复制全文”，未实现逐段选择复制；代码编辑和语义跳转明确后置。
- **文件监视**：已实现事件合并状态机，但未接平台 watcher；当前依赖手动刷新和重新打开目录。
- **笔记查找/历史**：已接入 `MarkdownDocumentSession`，查找匹配数/选区/滚动与每文档撤销重做已通过模型测试；真实 UI 的撤销/重做与选区视觉高亮尚未人工逐项复核。
- **UI 保存路径**：窗口保存已改为同目录临时文件 + 原子 rename，并保留磁盘 revision 冲突检查；单元测试与真实 UI 保存均验证。
- **布局恢复**：已实现 JSON 序列化与 settings 读写接线，标签的编辑/阅读视图也随布局保存；2026-11-20 已做一次跨进程重启验证：`show_right=false`、活动标签 `研究记录.md` 与 `产品设计.md` 的 `note-read` 均恢复（见「检查器显隐与重启恢复」）。分栏比例、窗口尺寸与滚动位置仍未逐一复核。
- **阅读模式**：按标签保存编辑/阅读视图，阅读行宽 680pt、字号 15pt，纸面宽度与编辑态同源（编辑岛内容盒 − 34pt，无宽纸面下限），250pt 分栏内两种渲染的行盒逐条一致；阅读切换先后用 AX 点击与 ⌘⇧R 实机验证；`⌘⇧R` 此前不触发的原因是 Shift 键位注册缺陷，已在「专注模式与 Shift 快捷键」一节修复；阅读内链接点击已由 2026-11-20 真实鼠标复验补齐。
- **链接跳转**：编辑器 ⌘/Ctrl+点击、阅读模式与分栏只读栏的 WikiLink / Markdown 点击已接入；编辑预览由 vendor 分叉的 RichText 会话编辑器承载，WikiLink 与 Markdown 链接均按强调色渲染，普通点击只展开源码、不跳转；分栏背景栏的链接先聚焦该栏再在该栏打开目标，不会替换另一栏的文档；失效/歧义链接仅状态栏提示，无悬浮预览。
- **表格内链接偏移**：段落、标题、列表项、引用内的内联 span 已重算为文档绝对偏移并有回归测试；`mizchi/markdown` 0.8.4 的表格单元格不携带绝对 span，表格内 WikiLink 的反链上下文仍按表格块起点近似，需要在提取阶段自行扫描单元格文本才能精确到字符。
- **回收站**：服务层与检查器第 4 页签已完成列表、恢复（冲突自动 `-1`、`-2`）、两次确认清空；真实窗口内点击按钮尚未人工复核。
- **AI 真实 provider**：已完成 OpenAI-compatible 请求、超时、错误解析和取消状态机；本地 fake endpoint 的真实 HTTP 请求与 UI 插入链路已验证；未使用真实第三方 API key，真实 provider 兼容性未验证。
- **AI UI 传输**：AI 请求经后台 `Job::Ai` worker 执行，UI 不再同步阻塞；worker 单线程串行处理全部文件、回收站与 AI 任务，队列忙时缺少显式反馈。
- **AI 流式**：当前是非流式整包响应；未实现 SSE 逐段显示，也不模拟假流式。
- **性能目标**：1 万篇笔记、5 万路径、1 MB 笔记、10 万行代码的 p95 目标未测量。
- **SQLite**：未使用；当前索引用内存索引，重建路径已实现但未做大规模持久化验证。
- **无障碍**：Windows/Linux 原生 accessibility readiness 在 MoUI 源码中为 false；未宣称完整屏幕阅读器兼容。

## 复现实验的最小样例

建议建立固定工作空间：

```text
notes/设计.md
notes/引用.md
notes/子/移动.md
src/save.mbt
assets/图.png
```

重点检查：

1. 打开 `notes/设计.md`，修改后保存，确认原文件未被重排。
2. 将 `notes/设计.md` 重命名为 `notes/设计-v2.md`，检查 `notes/引用.md` 中的 WikiLink 和相对链接。
3. 移动 `notes/子/移动.md` 到 `notes/移动.md`，检查其相对链接。
4. 删除索引后重启，确认搜索与反链从文件重建。
5. 配置模型 endpoint 后提问，检查回答中的 `[src:S1]` 能跳转到来源。
6. 在 Windows/Linux 干净环境重复上述流程，并补 IME/字体/打包验收。