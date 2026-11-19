# 验证记录

本文件记录实际执行的检查与结果。未执行或未验证的项目明确标注，不用推断代替证据。

## 环境

- 日期：2026-11-16
- 主机：macOS 26.3，arm64
- MoonBit：`moon 0.1.20261104 (940aa18)`，`moonc v0.10.20+65efd5b93`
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

- 76 项测试通过，0 失败（含 opt-in 的本地 AI HTTP 探针；默认无 env 时跳过）。
- 覆盖：
  - 路径规范化、越界拒绝、相对链接计算、百分号编解码。
  - 资源分类、内容 revision、工作空间忽略规则。
  - UTF-8/BOM/CRLF 解码与编码往返、非法 UTF-8 拒绝。
  - 原子保存、冲突检测、unchanged 检测、回收站移动、目录列举。
  - 草稿与操作 journal 的 JSON 往返、损坏记录处理。
  - Markdown 标题/标签/别名/链接提取、代码围栏与行内代码排除。
  - 双链解析、反链、断链、草稿覆盖、中文搜索、过滤器、快速打开。
  - 重命名计划、移动笔记相对链接、引用事务、过期快照拒绝。
  - AI 会话取消/迟到事件、引用校验、上下文预算、provider 请求形状、提案 revision 校验。
  - 工作台文档 Store、标签、分栏、布局 JSON、导航历史。
  - app 模型选择文件、草稿更新、provider 状态、分栏/AI 开关。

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

截图保存在 `docs/screenshots/mospace.jpg`。该验证证明最小纵向链路在 macOS 上真实工作，不覆盖 Windows/Linux、IME、拖放或 AI 真实请求。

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

## 已实现但未完成全量验收

- **三平台运行时**：Windows/Linux 只在 macOS 上交叉编译，未启动真实系统验证。
- **中文 IME / 组合输入 / emoji 字体回退 / 拖放 / 剪贴板 / DPI**：未做人工与自动化矩阵。
- **代码查看选择复制**：当前提供“复制全文”，未实现逐段选择复制；代码编辑和语义跳转明确后置。
- **文件监视**：已实现事件合并状态机，但未接平台 watcher；当前依赖手动刷新和重新打开目录。
- **笔记查找/历史**：已接入 `MarkdownDocumentSession`，查找匹配数/选区/滚动与每文档撤销重做已通过模型测试；真实 UI 的撤销/重做与选区视觉高亮尚未人工逐项复核。
- **UI 保存路径**：窗口保存已改为同目录临时文件 + 原子 rename，并保留磁盘 revision 冲突检查；单元测试与真实 UI 保存均验证。
- **布局恢复**：已实现 JSON 序列化与 settings 读写接线；跨重启的实际恢复未做端到端运行验证。
- **回收站恢复 UI**：已实现移入 `.mospace/trash`，未提供恢复按钮。
- **AI 真实 provider**：已完成 OpenAI-compatible 请求、超时、错误解析和取消状态机；本地 fake endpoint 的真实 HTTP 请求与 UI 插入链路已验证；未使用真实第三方 API key，真实 provider 兼容性未验证。
- **AI UI 传输**：窗口 update 是同步的，当前 AI 使用同步 curl 桥，请求期间会短暂阻塞 UI；异步 provider 保留给未来 worker 集成。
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