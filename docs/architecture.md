# MoSpace 架构

## 目标与边界

MoSpace 是一个本地优先的知识工作台：一个工作空间对应一个本地目录，Markdown 笔记、代码与附件共享同一套资源身份、搜索、链接和导航。原始文件是内容权威来源；索引、布局和缓存都是派生或本机状态。

首版范围：

- 笔记编辑、阅读、查找与可靠保存。
- 代码只读查看、MoonBit 词法高亮、行号与全文复制。
- 文件树、搜索、标签、双链与反向链接。
- 基于本地检索的 AI 问答、选区整理与预览后插入笔记。
- macOS、Windows、Linux 的原生入口。

代码编辑、语义跳转、终端、构建运行、Git、调试、块引用、嵌入、图谱、同步和协作不在首版实现。

## 包结构与职责

```text
domain/                路径、资源、revision、链接与解析契约
services/filesystem/   编码、原子写、冲突检测、目录、回收站、watch 合并
services/recovery/     草稿与文件操作日志
services/index/        Markdown CST 提取、搜索、反链、草稿覆盖
services/refactor/     重命名/移动的引用补丁计划与事务
services/ai/           会话生命周期、上下文、引用校验、provider、提案
workbench/             文档 Store、标签、编辑组、导航、布局
app/                   MoUI 模型、更新、视图与 Program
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

### workbench

- `DocumentStore` 为每个资源路径保存唯一 `OpenDocument`；标签和编辑组只引用路径，避免多个缓冲区互相覆盖。
- `LayoutState` 保存最多两个编辑组、侧栏宽度、分栏比例和面板显隐；`layout_io` 提供版本化 JSON。
- `NavigationHistory` 保存路径与 UTF-16 offset，返回/前进时恢复位置。

### app

- `AppModel` 持有工作空间、文档 Store、索引、树、搜索、AI 会话和 provider 配置。
- `update` 是纯状态迁移；磁盘、索引和网络工作通过 `Effect::task` 投递到 async 队列。
- `view` 构造三栏工作台：文件/搜索、编辑区、反链/AI。
- 平台入口创建 `aqueue.Queue`，在 `with_task_group` 中运行 worker 与窗口泵。

## 界面设计

界面参考两类成熟产品：

- **Winc**：紧凑的活动栏、文件树、标签、状态栏和高信息密度的工作台结构。
- **momark**：浅色纸张感的编辑区、居中的文档卡片、克制的 chrome 与阅读优先的排版；macOS 使用透明标题栏，让原生窗口标题栏与暖白画布连成一体。

MoSpace 采用暖白背景、白色编辑卡片、细边框与单一青绿色强调色；侧栏和标签保持紧凑，笔记正文使用更宽松的行高与居中的阅读宽度。Activity rail 提供目录、拆分、刷新与 AI 开关；右侧上下文面板承载重命名、反向链接或 AI，避免同时堆叠。

## 关键数据流

### 打开与保存

```text
SelectFile → load_text_file → FileLoaded → DocumentStore.open / replace_saved
DraftChanged → DocumentStore.set_draft → SearchIndex.set_draft
SaveRequested → write_text_atomic(expected=revision) → FileSaved → mark_saved
```

### 双链

```text
Markdown CST → LinkOccurrence(source, target, fragment, span)
SearchIndex.resolve_context → resolve_link
SearchIndex.backlinks(target) → Backlink(source, occurrences)
RenameApplyRequested → plan_rename → apply_rename → journal + file writes
```

### AI

```text
question → SearchIndex.search → collect_sources → build_context
→ provider.complete → validate_citations → AiFinished
→ EditProposal → apply_proposal → DocumentStore.set_draft
```

## 关键决策

1. **文件优先**：选择 Markdown/源码文件作为权威内容，避免引入块数据库和迁移成本。
2. **索引可重建**：索引损坏可以删除重建；恢复草稿与操作日志不能当缓存清理。
3. **源文本保真**：普通保存写当前源文本，不用 AST 序列化重写用户文件。
4. **引用最小补丁**：只改 destination 区间，保留标签、标题和未知语法。
5. **AI 受控**：有限检索、来源校验、无答案反馈、提案预览、revision 校验；模型不持有文件写入或 shell 工具。
6. **诚实的能力边界**：未验证的平台、性能、无障碍和 provider 行为在 `docs/verification.md` 中明确列出。

## 平台事实

- MoUI 0.6.2 的 Linux 服务桥已接入文本/二进制文件、目录和设置；旧文档中的 Linux text-file unavailable 不适用于当前源码。
- Windows UIA 与 Linux AT-SPI 的原生 accessibility readiness 仍为 false；首版只验收基础键盘访问、缩放和对比度，不宣称完整屏幕阅读器兼容。
- 三平台入口均已在 macOS 上交叉编译为 native 可执行文件；Windows/Linux 的运行时行为尚未在本机验证。

## 许可与来源

- MoUI、MoUI Studio：Apache-2.0。
- `mizchi/markdown`：MIT。
- `moonbitlang/async`、`moonbitlang/x`：Apache-2.0。
- momark 应用层未查到明确 license 字段；本计划只复用其设计思路和许可证明确的底层组件，未直接抽取 momark 应用源码。
- 思源笔记为 AGPL-3.0；本项目只借鉴产品设计，不引入其代码。

发布前仍需按实际依赖闭包补齐第三方许可与 NOTICE 审核。