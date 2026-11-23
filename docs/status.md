# 任务状态审计（A00–A09）

本文件按实施计划的 DoD 逐项记录当前状态。`completed` 仅表示该任务的交付物和验收证据已满足；平台或外部服务未验证时标记 `partial` 或 `blocked`。

| ID | 状态 | 已交付证据 | 未完成/阻塞 |
|---|---|---|---|
| A00 基础验证 | partial | 依赖锁定 MoUI 0.6.2、RichText 0.6.2、`mizchi/markdown` 0.8.4；`moon check/build` 通过；macOS 首帧与真实交互通过；许可清单见 `NOTICE.md` | Windows/Linux 按用户决定暂不测试；SQLite 未验证；模型传输仅完成请求形状测试，未真实请求；三端 IME/无障碍矩阵未建立 |
| A01 领域与交互契约 | completed | `domain/` 路径、资源、revision、链接、标题 slug、工作空间策略；相关测试通过 | — |
| A02 文件与恢复 | partial | 严格 UTF-8/BOM/CRLF、冲突判定、原子写（异步与同步路径均测试通过）、目录策略、回收站列表/恢复/清空（冲突自动改名）、草稿/操作 journal、watch 合并状态机；真实 UI 保存已验证原子替换 | 平台 watcher 未接线；真实窗口内点击恢复/清空按钮尚未人工复核 |
| A03 工作台 | partial | 文档 Store、单资源唯一缓冲、标签、两个编辑组、每标签视图状态、树、导航历史、布局 JSON 与 settings 读写；2026-11-20 实测重启恢复检查器收起状态、活动标签与每标签阅读视图；鼠标切换标签已复核；标签条 `▤` 与活动栏共用 `ToggleInspector` | 分栏比例、窗口尺寸与滚动位置等整窗几何未逐一复核 |
| A04 笔记与代码 Viewer | partial | Markdown 编辑/阅读、`MarkdownDocumentSession` 事务、每文档历史、笔记查找与选择定位、代码只读查看、按扩展名选择高亮、行号；macOS 真实验证：代码查找/选择复制、笔记查找“保存”得到 1/1、笔记编辑后原子保存 | 大文件/长文窗口化、IME/emoji、性能未验收；笔记查找的选区视觉高亮未人工复核 |
| A05 索引与搜索 | partial | CST 提取（wikilinks、span、frontmatter）、全库启动索引、草稿覆盖、中文子串搜索、路径/类型/标签过滤、快速打开、反链/断链；测试通过 | 搜索在 UI 线程同步执行；查询取消与旧 revision 丢弃未实现；SQLite/FTS5 未验证 |
| A06 双链与引用事务 | partial | 链接解析/歧义/断链、反链/出链 UI（出链排除自引用与外部链接）、编辑区普通点击展开源码 / ⌘/Ctrl+点击跳转、阅读视图直接点击跳转、标题锚点定位、rename/move 计划、最小 destination 补丁、预检、journal、失败回滚；核心与 app 测试通过；真实鼠标点击矩阵已复核；重命名 UI 已接线 | `[[` 自动补全未实现；失效/歧义仅状态栏提示；rename UI 未做端到端人工验证；外部 rename 识别未实现 |
| A07 AI 基础服务 | partial | 会话状态机、取消/迟到事件、上下文预算、引用校验、OpenAI-compatible 请求构造、超时/错误解析、提案 revision 校验；测试通过；本地 fake endpoint 真实 HTTP 探针通过；AI 请求已迁移后台 `Job::Ai` worker，结果异步回传 UI | 未使用真实第三方 endpoint；非流式；凭据库未接入（仅内存）；worker 单线程串行处理全部文件与 AI 任务，队列忙时缺少显式反馈 |
| A08 AI 知识交互 | partial | 右侧问答/代码解释/整理选区/建议链接入口；检索来源；引用校验；本地 fake endpoint 端到端验证：回答插入笔记并保存到磁盘；无凭证降级 | 选区整理/代码解释/关联建议仅完成入口与请求构造，未逐一做 UI 端到端；真实模型质量未验证；插入后撤销未单独验收 |
| A09 三平台集成与 MVP | partial | macOS 真实闭环完成：目录、笔记编辑/保存、代码查找/复制、双链反链与链接跳转、回收站恢复、AI 问答插入、笔记查找与每文档历史；首帧 smoke 退出 0 | 用户明确决定 Windows/Linux 暂不测试，本迭代按 macOS 单平台交付；`cmd/linux`/`cmd/windows` 在 macOS 上产出仍是 Mach-O；三平台安装包、IME/DPI/无障碍未验收。不能宣称三平台 MVP 完成 |

## 当前最小纵向闭环（macOS）

1. 启动并打开目录。
2. 展开文件树，打开 Markdown 笔记。
3. 编辑正文并保存（同步适配器 + 冲突检查）。
4. 全库索引后查看反链。
5. 打开代码文件，查看行号与 MoonBit 高亮。
6. 右侧面板输入重命名目标并执行引用更新（核心事务已测试）。
7. 点击文档内链接跳转到标题锚点；删除文件后从回收站恢复，并验证清空确认。

## 下一步优先级

1. 在 Windows 与 Linux 真机启动并完成同一闭环，记录输入法、字体、文件对话框与打包问题。
2. 按需恢复 Windows/Linux 真机验收（当前用户决定暂缓）。
3. 将 UI 保存切回原子写 effect，并解决异步任务 emit 生命周期。
4. 接入平台 watcher 与查询取消。
5. 补 `[[` 补全与选择复制；继续人工复核编辑器/阅读视图的链接跳转体验。
6. 用真实或本地 OpenAI-compatible endpoint 验证 AI 问答、取消与插入。
7. 建立 1 万笔记/10 万行代码性能基准与 SQLite 索引验证。

## 2026-11-16 导航与命令层迭代

| 能力 | 状态 | 证据 |
|---|---|---|
| 命令目录 × 全局快捷键 × 命令面板 | completed | `app/commands.mbt` 单源；⌘P/⌘⇧P/⌘⇧F、方向键、Enter、Esc 实机验证 |
| 快速打开 / 全库搜索 / 最近文件 | completed | `quick_open` 接入 UI；最近文件去重、上限与 JSON 设置持久化；单测覆盖 |
| 大纲 | completed | 右侧大纲随光标高亮、点击跳转；`active_outline_index` 单测 |
| 标签聚合 | completed | frontmatter + 行内 `#tag` 提取；左侧「文件/标签」页签；实机验证 #架构 |
| 链接页 | completed | 反链点击定位、出链点击跳转、当前文档标签、断链提示 |
| 导航历史 | completed | Alt+←/→ 跨文件后退/前进；`OpenLocation(path, offset)` |
| 双栏分屏 | completed | 两个编辑组独立标签；非聚焦栏只读预览；点击标签聚焦；标签条窗口化 |
| 右侧检查器布局 | completed | 固定高度、顶部对齐，修复多标签/分屏后短内容被垂直居中的问题 |
| 文档安全 | completed | 再次打开已打开脏文档保留草稿；保存路径改为原子写；新建笔记创建后直接打开 |
| 命令面板输入聚焦 | partial | 方向键/Enter/Esc 无需聚焦；MoUI 0.6.2 未提供程序化聚焦，输入筛选需先点击输入框 |
| 分屏双栏同时编辑 | deferred | 当前非聚焦栏只读，避免共享选择/撤销状态互相污染 |
| Windows/Linux | deferred | 维持用户既有决定，未做真机验收 |


## 2026-11-17 文件管理增强

| 能力 | 状态 | 证据 |
|---|---|---|
| 文件图标视图 | completed | 侧栏列表/图标切换；文件夹卡片、类型着色、活动文件高亮、返回上一级；实机验证 |
| 拖放导入 | completed | 树文件夹行、图标卡片、侧栏、编辑区、全窗口均可接收；`ImportFilesRequested` 单测覆盖复制/刷新；实机导入按钮验证 |
| 导入冲突命名 | completed | 同名文件自动 `-1`、`-2`；服务层单测 |
| 导入刷新 | completed | 同步刷新 `tree_children`、图标网格、索引与状态栏，避免异步 list_dir 竞态 |
| 文件排序 | completed | 文件夹优先、名称升序；`compare_text` 单测 |
| 目录/内部文件拖放 | partial | 目录跳过提示；工作空间内文件不移动（避免绕过引用事务） |
| 大文件导入 | partial | 当前同步复制，未做进度条/后台取消 |


## 2026-11-17 UI 完成度迭代

| 能力 | 状态 | 证据 |
|---|---|---|
| 可拖拽文件栏/检查器 | completed | 8px 分隔条 `on_drag`；实机拖动左/右栏并重绘；布局持久化 |
| 可拖拽分栏比例 | completed | 分栏中间分隔条实机拖动；`split_ratio` 更新 |
| 双击重置布局 | completed | `ResetPaneSize`；宽度/比例恢复默认 |
| 窄窗口自适应 | completed | 两侧列按预算缩放，中心保持 320pt；AI/侧栏/标签宽度自适应 |
| 悬停反馈 | completed | 分隔条 hover 高亮，文件视图按钮/活动栏带语义标签 |
| 鼠标指针形状 | deferred | MoUI 0.6.2 未暴露 cursor API |


## 2026-11-19 链接导航 / 回收站 / AI worker 迭代

| 能力 | 状态 | 证据 |
|---|---|---|
| 编辑区链接跳转 | completed | RichText 的 `on_command_click`（⌘/Ctrl+点击）携带源 offset；`LinkAtOffsetClicked` 用索引中的 occurrence span 定位精确链接；app 单测覆盖歧义与普通偏移 |
| 阅读视图链接跳转 | completed | `markdown_viewer` 的 `on_link_click` 接到 `LinkTargetClicked`；WikiLink 先改写成内部 `mospace-wiki:` 链接再交给 viewer，点击解码后走与编辑区相同的解析路径；app 测试覆盖 |
| 标题锚点定位 | completed | 先按原始 fragment 匹配 slug，再按 `heading_slug` 回退；解析到 `HeadingRecord.from` 后经 `open_location` 定位；单测覆盖 `#保存流程` |
| 失效/歧义链接反馈 | completed | `resolve_link` 的 Ambiguous/Missing/External/Invalid 不切换标签，在状态栏说明原因；app 单测覆盖缺失目标与重名 WikiLink |
| 回收站服务 | completed | `list_trash_sync` / `restore_trash_entry_sync` / `empty_trash_sync`；恢复保留原相对路径，冲突自动 `-1`、`-2`；服务层 2 项测试通过 |
| 回收站检查器 | completed | 第 4 页签「回收站」列出批次、路径、恢复与两次确认清空；`ListTrash/RestoreTrash/EmptyTrash` 走后台 worker；app 测试覆盖 job 列表/恢复/清空与确认状态机 |
| AI 后台 worker | completed | `request_ai_completion` 改为入队 `Job::Ai`；worker 调用 `@ai.complete` 并 emit `AiFinished`；request id 隔离迟到结果，取消后结果丢弃 |
| 命令入口 | completed | 命令面板新增「显示回收站」（`inspector-trash`） |
| 真实交互复核 | pending | 尚未用合成鼠标事件实测编辑器 ⌘+点击、阅读视图链接和恢复/清空按钮 |
| Windows/Linux | deferred | 维持用户既有决定，未做真机验收 |

## 2026-11-20 Motty × Winc 视觉综合

| 能力 | 状态 | 证据 |
|---|---|---|
| 设计令牌 | completed | `app/theme.mbt` 单源：颜色、字体、间距与 `app_theme()`；palette 注入 MoUI 桌面主题 |
| 令牌测试 | completed | `design_wbtest` 校验 palette 与令牌一致、画布背景同值、关键令牌两两不同、`path_glyph` 字形 |
| 顶栏 | completed | 品牌区前 66pt 交通灯留白；⌘P 搜索胶囊；后退/前进；新建/保存/打开目录分层 |
| 活动栏 | completed | 48pt 图标轨、固定节奏、顶部文件/源码/分栏/刷新、AI 沉底、选中态用令牌 |
| 文件栏 | completed | 列表/图标分段、页签计数、搜索、分区标题 2pt 强调条 + 计数胶囊 |
| 标签条 | completed | 40pt 高、白色活动标签 + 2pt 顶线、脏/固定标记、`‹ ›` 溢出与尾部 `＋` |
| 编辑工具条 | completed | 路径面包屑 + 脏点、查找控制、撤销/重做 ghost、源码/预览分段 |
| 检查器 | completed | 32pt 轨道、白色活动段 + 发丝描边；大纲统计宽度修复；大纲/标签/回收站行 hover 与选中态 |
| 行悬停 | completed | `RowHover(key, entered)` 驱动 `model.hover_key`，最内层 key 获胜；app 单测覆盖 |
| 状态栏 | completed | 路径 / 状态 / 统计 / 索引四段、等宽路径、1pt 竖分隔；切换已打开标签时状态跟随 |
| 空状态 | completed | 衬线 MoSpace 字标、三个入口、⌘P/⌘⇧P/⌘⇧F/⌘S 键帽提示、拖放提示与最近文件 |
| 截图更新 | completed | `docs/screenshots/mospace.png`、`mospace-files.png` 由本轮界面重新生成 |
| 衬线标题 | deferred | RichText 仅暴露单一 base font；标题目前为粗体无衬线，需要自定义 block view |
| 真实鼠标悬停/链接 | pending | 仍以合成事件抽查，未做完整人工矩阵 |

## 2026-11-20 命令面板重构

| 能力 | 状态 | 证据 |
|---|---|---|
| 面板框架 | completed | 640pt 对话框、发丝描边 + 9pt 圆角；文件/命令/搜索三段范围轨道；右端显示当前范围快捷键 |
| 自适应列表高度 | completed | `palette_list_height` 由可见行数推导；0 结果收敛到 104pt 空态，不再预留固定 350pt |
| 行密度 | completed | 命令 7 行 × 38pt、文件 6 行 × 46pt、搜索 6 行 × 52pt 双行；`palette_visible_rows` / `palette_row_height` 单测 |
| 行视觉 | completed | 2pt 左强调条 + `ui_accent_soft` 选中、`ui_hover` 悬停、分组字形 `→ ¶ ▤ ✎ ✧`、等宽快捷键列 |
| 输入框 | completed | 白色 42pt、`⌕` 字形、非空时强调色描边与 `×` 清除、placeholder 随范围变化 |
| 空态 | completed | 34pt 字形圆盘 + 标题 + 上下文提示，文件/命令/搜索三套文案 |
| 页脚 | completed | 计数胶囊、`第 N 项`、`↑↓ 选择 ↵ 打开 esc 关闭` 键帽 |
| 搜索片段 | completed | `palette_snippet` 去 markdown 标记，再由 `fit_text` 按 1/10 em 宽度单位裁剪（ASCII 7 / CJK 10 / 紧凑空格 3，省略号预留 10 单位）；搜索行右列 `文件名:行号` 区分同名标题 |
| 范围切换 | completed | `PaletteModeChanged` 保留查询、只重置选中项；app 单测覆盖 |
| 输入聚焦 | blocked | MoUI 0.6.2 无程序化聚焦 API；打开面板后方向键/Enter/Esc 可用，输入筛选仍需点击输入框 |
| 无障碍驱动 | blocked | overlay 子树不进入 AX 树，面板内部无法用辅助功能或合成坐标驱动；本轮搜索态截图借助临时 seed 查询后回退 |
| 截图 | completed | `docs/screenshots/mospace-palette.png`、`docs/screenshots/mospace-quick-open.png` 由实机重新生成 |

## 2026-11-20 链接检查器与文本裁剪

| 能力 | 状态 | 证据 |
|---|---|---|
| 反链卡片 | completed | `backlink_card`：标题、右对齐来源标签、围绕真实链接截取的上下文、hover 描边、整卡 `OpenLocation` 跳转 |
| 出链/标签/断链 | completed | 与反链卡片共用行组件，断链用 `ui_danger`；行 hover 由 `RowHover(key, entered)` 驱动 |
| 内联 span 重算 | completed | `extract_markdown` 把段落、标题、列表项、引用与表格内的内联 span 重算为文档绝对偏移（标题跳过 `#` 标记）；测试 `inline link spans are absolute offsets into the document` |
| 反链上下文 | completed | 窗口由 `(from-60, to+60)` 收紧为 `(from-16, to+44)`，按宽度 `…` 截断；测试 `backlink context is centered on the real link offset` |
| 文本裁剪 | completed | `app/text_fit.mbt` 统一 `fit_budget`/`fit_text`：1/10 em 单位、ASCII 7 / CJK 10 / 紧凑空格 3、省略号预留 10 单位；面板、搜索命中与检查器共用 |
| 裁剪回归 | completed | `fit_text` 白盒测试；面板裁剪快照随规则更新（CJK 50→49、短 ASCII 71→69） |
| 截图 | completed | `docs/screenshots/mospace-links.png` 实机采集；命令面板/快速打开截图在避开系统通知遮挡后重新采集 |
| 表格内链接偏移 | pending | `mizchi/markdown` 0.8.4 的表格单元格不带绝对 span，反链上下文按表格块起点近似 |
| 真实鼠标悬停/点击 | pending | 仍以合成事件与模型测试抽查，未做完整人工矩阵 |

## 2026-11-20 阅读模式与 WikiLink 渲染

| 能力 | 状态 | 证据 |
|---|---|---|
| 阅读模式 | completed | 编辑工具条新增「阅读 / 编辑」按钮，并由 `commands.mbt` 增加 ⌘⇧R 命令；只读视图渲染 Markdown，编辑态仍用 RichText 会话编辑器；该模式随后从全局开关改为按标签视图（见下一节） |
| 模式互斥 | completed | `ToggleReadMode` 打开时关闭源码态，`ToggleSourceMode` 关闭阅读态；`navigation_wbtest` 覆盖三态往返 |
| WikiLink 渲染 | completed | `app/wiki_link.mbt` 把 `[[目标#片段|别名]]` 改写为内部 `mospace-wiki:` 链接，片段分隔符编码为 `%23`；行内代码、围栏代码块、`![[…]]` 保持原样；4 项白盒测试 |
| WikiLink 点击 | completed | `LinkTargetClicked` 先按前缀识别 scheme，再 `percent_decode` + `split_fragment`，按 `@domain.Wiki` 解析；`app_test` 覆盖点击打开 `notes/设计.md#保存流程` |
| 分栏只读滚动 | completed | 只读栏改走 `markdown_pane`（`scroll_view` + `markdown_viewer`），长文不再被固定高度裁切 |
| 编辑预览内 WikiLink | completed | 2026-11-20 通过 `vendor/moui_richtext` 分叉让解析器启用 `wikilinks=true` 并把 WikiLink 投影为带 `mospace-wiki:` 标记的 Link span；编辑预览与阅读都按强调色渲染（见「岛屿式布局、链接色与 RichText 分叉」） |
| 截图 | completed | 当轮显示器休眠未采到；后续在「阅读模式按面板化」重采 `docs/screenshots/mospace-reading.png` 与 `mospace-reading-top.png` |
## 2026-11-20 阅读模式按面板化

| 能力 | 状态 | 证据 |
|---|---|---|
| 标签视图状态 | completed | `DocumentView`（`NoteEdit`/`NoteRead`）挂在 `Tab.view` 上；`ToggleReadMode` 只改活动标签，不再有全局 `note_read_mode`；`EditorGroupState::open` 重新打开时保留阅读状态（固定标签仍优先固定） |
| 布局持久化 | completed | `layout_io` 把每个标签序列化为 `"note-edit"`/`"note-read"`；`document_test` 覆盖 note-read→note-edit 往返；`navigation_wbtest` 覆盖分屏右栏阅读、重开后仍阅读 |
| 阅读排版 | completed | 正文最大 680pt 行宽、15pt 字号；分栏只读预览同为 15pt、680pt；阅读面板走 `markdown_pane` + `scroll_view` |
| 工具栏收敛 | completed | 阅读时隐藏查找、撤销/重做，只保留「编辑 / 源码」；按钮无障碍标签为「返回编辑模式」 |
| 标签阅读标记 | completed | 标签条以 `阅`（强调色、9pt、14pt 宽）标记阅读标签；标记优先级 固定 > 脏 > 阅读 |
| 回归测试 | completed | `moon test --target native` 133 项通过；新增 `reading view is a pane state that survives reopening` 与 `reading mode is per pane and survives reopening and restart` |
| 截图 | completed | `docs/screenshots/mospace-reading.png`（阅读行宽 + 可点击 WikiLink）、`mospace-reading-top.png`（编辑入口与 `阅` 标记） |
| 真实鼠标复核 | completed | 2026-11-20 补齐真实鼠标矩阵：普通点击展开 `[[…]]` / `[]()` 源码，⌘-点击 `研究记录 → 产品设计` 跳转，阅读模式直接点击跳转；见「岛屿式布局、链接色与 RichText 分叉」 |

## 2026-11-20 专注模式与 Shift 快捷键

| 能力 | 状态 | 证据 |
|---|---|---|
| 专注模式 | completed | `⌘⇧D` 切换；根视图收起 48pt 活动栏、文件栏与检查器，编辑纸面居中在 1040pt 列内、编辑态正文 760pt；顶栏按钮在「专注 / 退出专注」间切换并加描边 |
| 列显隐叠加 | completed | `focus_mode` 只叠加在 `layout.show_left/show_right` 之上，退出即恢复原布局；检查器现在也遵循 `layout.show_right` |
| Shift 快捷键修复 | completed | macOS 对 Shift+字母报大写键文本，命令目录新增大写变体注册；`⌘⇧D`、`⌘⇧P`、`⌘⇧R` 均在真实窗口触发 |
| 回归测试 | completed | 新增「focus mode hides columns without rewriting the saved layout」「shifted shortcuts also register the uppercase key macOS reports」；`moon test --target native` 135 项通过 |
| 截图 | completed | `docs/screenshots/mospace-focus.png` 由窗口级实机截取 |
| 专注持久化 | deferred | 有意不写布局设置；重启后回到上次保存的三栏布局 |
| 检查器显隐入口 | completed | 活动栏 `▤`、⌘⌥I 与命令面板「显示 / 隐藏检查器」接线；`ToggleInspector` 写 `show_right`；命令面板页签命令/打开 AI 自动展开（本轮完成） |

## 2026-11-20 检查器显隐与重启恢复

| 能力 | 状态 | 证据 |
|---|---|---|
| 检查器折叠 | completed | `ToggleInspector` 翻转 `layout.show_right`；活动栏 `▤`、`⌘⌥I`、命令面板三个入口共用同一消息 |
| 状态文案 | completed | 收起显示「检查器已隐藏，⌘⌥I 恢复。」；展开显示「已显示检查器。」 |
| 自动展开 | completed | 命令面板页签命令（`SetInspectorTab`）在隐藏时先展开再切页；`ToggleAiPanel` 隐藏时直接打开 AI，不会误切到链接页 |
| 快捷键 | completed | `primary_alt_shortcut("i")` 注册 `⌘⌥I`；`ShortcutSpec::display` 支持 primary+alt；单测断言 `⌘⌥I` |
| 布局持久化 | completed | `defaults read macos.exe 'mospace:layout:/tmp/mospace-demo'` 得到 `show_right=false`；重启后检查器仍收起、活动标签 `研究记录.md` 与 `产品设计.md` 的阅读视图均恢复 |
| 回归测试 | completed | `moon check --target native --deny-warn` 0/0；`moon test --target native` 136 项通过 |
| 截图 | completed | `docs/screenshots/mospace-inspector-hidden.png` 由实机窗口截取 |
| 整窗几何恢复 | pending | 分栏比例、窗口尺寸与滚动位置未逐一复核 |

## 2026-11-20 岛屿式布局、链接色与 RichText 分叉

| 能力 | 状态 | 证据 |
|---|---|---|
| 岛屿式三栏 | completed | 根视图以 8pt 外边距 + 8pt 岛间空隙排版；文件栏、编辑区（分屏时左右各一张）和检查器统一为 `ui_surface` 卡片、10pt 圆角、1pt `ui_border`，浮在 `ui_background` 纸面上；48pt 活动栏与 26pt 状态栏保留 |
| 标签条 | completed | 40pt 高的编辑岛首行；活动标签白卡片 + 2pt 强调线；窄宽度先压最小宽度再出 `‹ ›`；右端 `▤` 与活动栏共用 `ToggleInspector`，尾部 `＋` 新建笔记 |
| 阅读 / WYSIWYG 一致 | completed | 编辑与阅读都是 15pt；常规均为 680pt measure，专注模式 760pt；在空白行、正文、标题、列表、引用等 8 个行带抽样，阅读与编辑的像素行高一致；阅读正文与编辑预览共用 `rich_text_palette()` |
| 链接调色板 | completed | `app/theme.mbt` 的 `rich_text_palette()` 只覆写 `MarkdownRichTextPalette::light()` 的 link 为 `ui_accent`；`note_session` 与两处 `markdown_pane` 全部注入；编辑与阅读中的 WikiLink / Markdown / Autolink 实测 `(45,106,90)`，默认蓝 `(33,115,240)` 不再出现 |
| 普通点击语义 | completed | 普通点击只落光标并展开 `[[…]]` / `[]()` 源码，不跳转；实机点 `外链` 得到 `[外链](https://example.com)`，标签与状态栏均未切换 |
| ⌘/Ctrl 点击 | completed | `cmdhold` + 真实点击 `Motty 段`，从 `研究记录` 打开 `产品设计`，状态栏显示「已打开 notes/产品设计.md」；阅读模式直接点击 WikiLink 也已实机复核 |
| 出链过滤 | completed | `SearchIndex::outgoing` 只收 `Resolved && target != source`；新增白盒测试覆盖自引用排除；检查器出链 2 行（`研究记录`、`索引与搜索`），有别名时行文「别名 → 目标」，均用 `ui_accent` |
| vendor 分叉 | completed | `vendor/moui_richtext`（Apache-2.0）内联 `wikilinks=true`、⌘/Ctrl-点击跳转与可注入调色板；`moon.mod` 移除 `wzzc-dev/moui_richtext` 依赖，`app/moon.pkg` 改指仓库内路径；补丁与来源写入 `vendor/moui_richtext/README.mospace.md` |
| 回归测试 | completed | `moon check --target native --deny-warn` 0/0；`moon test --target native` 142/142；`moon build --target native` 成功；`MOUI_FIRST_FRAME_EXIT=1` 首帧退出 0 |
| 截图 | completed | 9 张 2560×1600 实机窗口截图重新生成：工作台、文件图标、链接检查器、收起检查器、专注、命令面板、快速打开、阅读、阅读入口 |
| 待复核 | pending | 链接 hover 光标形状、触控板双指手势、Windows/Linux 未验收；vendor 分叉升级上游时需重新对齐补丁 |

## 2026-11-20 窄窗口密度与编辑岛圆角

| 能力 | 状态 | 证据 |
|---|---|---|
| 编辑岛圆角 | completed | `editor_card` 在 10pt 外框内套 `@views.rounded_clip(radius=9.0)`，把 40pt 标签条 + 分隔线 + 正文一起裁进圆角；`container` 只画背景/边框、不裁剪子节点，此前标签条与正文的纯色背景把四角盖成方角；960×760 实机截取四个角均为平滑四分之一圆 |
| 标签条密度 | completed | 标签最小槽宽 118→104pt（低于下限就收起一个标签）；字形 14→13pt、关闭 `×` 16→14pt、名字预算改为 `tab_width - 41pt`、行距 1.5pt、内边距 4pt；250pt 栏内 `研究记录.md` 仍完整可读 |
| 标签条 `▤` 让位 | completed | 栏宽 <420pt 时不渲染标签条右端 `▤`，槽位还给标签；960pt 分栏（单栏 ≈250pt）截图无 `▤`，活动栏的 `▤` 仍在 |
| 编辑工具条三档 | completed | 620pt 以下 `compact` 去查找；430pt 以下 `dense` 只留基名 + `↶ ↷` 字形 + 阅读/源码；`dense_path` 编辑 ≥290pt、阅读 ≥216pt 才显示基名（`fit_text(file_name_of(path))`，72pt 宽）；250pt 编辑栏实测无基名、最右按钮不裁切 |
| 窄窗口实机复核 | completed | 960×760、位置 (320,78)、侧栏收起、分栏两栏 ≈250pt：非活动栏 `README.md` +「只读预览」，活动栏为 dense 工具条；检查器停在「链接」页 |
| 阅读 / WYSIWYG 一致 | completed | 窄栏仍为 15pt + 680pt measure；阅读态直接点击 WikiLink 跳转的结论沿用上一节的真机复验 |
| 回归测试 | completed | `moon fmt` / `moon info` 退出 0；`moon check --target native --deny-warn` 0/0；`moon test --target native` 142/142；`moon build --target native` 退出 0；`git diff --check` 退出 0 |
| 截图 | completed | `docs/screenshots/mospace-narrow.png`：960×760 窗口、2× 采集，1920×1520 |
| 最小窗口 | completed | macOS 标题栏把窗口宽度钳在 960pt：请求 860/800/700/600 均得到 960；未宣称更窄布局 |
| 待复核 | pending | 小于 960pt 的窗口由系统钳制、无法实机取证；极窄 `‹ ›` 翻页未逐张点击；Windows/Linux 未验收 |

## 2026-11-20 分栏聚焦与纸面宽度统一

| 能力 | 状态 | 证据 |
|---|---|---|
| 背景栏整块可点 | completed | `pane_view` 给非活动栏的 `read_only_pane` 和空栏都包了一层 `on_tap(FocusGroup(group_index))`；960×760 实机点左栏正文 (455,363) 后，工具栏从「只读预览」变「编辑 / 源码」，右栏改显「只读预览」，状态栏「组 1/2」 |
| 背景栏链接先聚焦再跳转 | completed | `read_only_pane` 的 `markdown_pane` 传 `group=group_index`，`pane_link_message` 产出 `LinkTargetClickedInGroup`；实机在左栏 README 点 WikiLink「产品设计」，左栏成为活动栏、标签切到 `notes/产品设计.md`（编辑态——链接打开的新标签默认落在编辑视图，工具栏为 `↶ ↷ 阅读 源码`），右栏 `研究记录.md` 仍是只读预览，目标没有落进右栏 |
| 纸面宽度统一 | completed | `note_editor` 与 `read_only_pane` 都改成「编辑岛内容盒 − 34pt」（32pt 卡片内边距 + 2pt 边框），并去掉原来的 240pt 下限；同一份 README 在 250pt 分栏里，阅读态纸面与只读预览的 14 条文本行带 x/y 端点差 ≤1px（y557-587 x178-522、y607-634 x178-534），聚焦不重排；编辑态与阅读态的逐行对比见「顶栏命令胶囊与编辑 / 阅读行带」 |
| 右侧裁切 | completed | 240pt 下限让纸面越过 250pt 栏的卡片、每行右端被 `rounded_clip` 裁掉 4–8pt；去掉下限后正文完整落在圆角内，四角仍是平滑圆角 |
| 焦点切换幂等 | completed | `FocusGroup` 对越界或已激活的组原样返回、不发 `layout_effect`；白盒测试断言重复点击后活动组与活动路径不变，实机点活动栏正文的截图 md5 与基线相同 |
| 回归测试 | completed | `moon fmt` / `moon info` 退出 0；`moon check --target native --deny-warn` 0/0；`moon test --target native` 144/144（新增背景栏聚焦、链接先聚焦后导航 2 个白盒测试）；`moon build --target native` 退出 0；`git diff --check` 退出 0 |
| 截图 | completed | 新增 `docs/screenshots/mospace-pane-focus.png`、`docs/screenshots/mospace-pane-link.png`（960×760 窗口，2× 采集 1920×1520） |
| 待复核 | pending | 两栏同时处于阅读态时的滚动位置/选区未逐项复核；小于 960pt 的窗口由 macOS 钳制；Windows/Linux 未验收 |

## 2026-11-20 顶栏命令胶囊与编辑 / 阅读行带

| 能力 | 状态 | 证据 |
|---|---|---|
| 顶栏命令入口 | completed | 原 32×30pt 幽灵 `⌘` 按钮换成 88×30pt 胶囊：`ui_surface_alt` 底、7pt 圆角、1pt `ui_border_soft` 描边、6pt 内边距，内部「命令」标签（11.5pt）+ 40pt「⌘⇧P」键帽；整块 `.on_tap(PaletteOpen(PaletteMode::Commands))`，无障碍标签「命令面板 ⌘⇧P」，与 196pt 搜索胶囊共用同一套胶囊语法 |
| 960pt 顶栏预算 | completed | 加胶囊后顶栏一度把「打开目录」挤出窗口；搜索胶囊 238→196pt、其文案 150→120pt、品牌副标题 150→128pt 后，960×760 实机顶栏两枚胶囊外框约 392px / 176px（2× 采集，196/88pt），右端仍留约 10pt，「打开目录」完整可见 |
| 点击实测 | completed | 屏幕 (915,105) 第二次点击打开命令面板（md5 `230ffceb26aef84bb0c1d3c365e7e19f`），点面板输入框后 Esc 关闭回到基线 md5 `c47fe7691a822603f4384777873cb099`；首次点击只被 macOS 用作激活窗口 |
| 编辑 / 阅读行带 | completed | 250pt 左栏内同一份 `notes/产品设计.md`：编辑态与阅读态各 15 条墨迹行带，14 条 x/y 端点差 ≤1px（例 y596-626 x177-539），只有最底部被裁的最后一行不同（编辑 y1400-1413 x178-534、阅读 y1399-1417 x178-535，阅读多露出约 4pt） |
| 回归测试 | completed | `moon fmt` / `moon info` 退出 0；`moon check --target native --deny-warn` 0/0；`moon test --target native` 144/144；`moon build --target native` 退出 0；`git diff --check` 退出 0 |
| 截图 | completed | 新增 `docs/screenshots/mospace-command-pill.png`（960×760 窗口，2× 采集 1920×1520） |
| 键盘路径 | pending | 合成 ⌘P / ⌘⇧P 在本机脚本环境不触发（同一脚本的纯 Esc 可达应用），本轮只做真实鼠标复核，未宣称快捷键回归 |
| 待复核 | pending | 小于 960pt 的窗口由 macOS 钳制；Windows/Linux、光标形状与触控板手势未验收 |

## 2026-11-20 侧栏图标网格列宽与窄分栏预览行带

| 能力 | 状态 | 证据 |
|---|---|---|
| 图标网格列宽 | completed | `app/view.mbt` 新增 `grid_cell_width`：`((width - 6.0) / 2.0 - 2.0).max(56.0)`，卡片宽与卡片内字形/名称/类型文本宽全部由它推导；960×760 实机两列内容盒各 94.5 / 93.5pt（x 67.5–162、168–261.5），第二列 `研究记录.md` 完整显示，右端距 265pt 内容边 3.5pt |
| 网格溢出根因 | completed | 底栏提示原为固定 230pt，加 8pt 内边距后把居中列撑到 246pt，比默认 224pt 侧栏的 197.5pt 内容盒宽约 48.5pt；居中列整体右移，第二列被 `rounded_clip` 压到约 73.5pt、名称在卡片边被切断。提示改为 `(width - 32.0).max(120.0)`、空态文案改为 `(width - 20.0).max(120.0)`，不再用固定宽度参与列宽推算 |
| 预览行带裁切 | completed | `preview_header` 原用 `(width - 84.0).max(80.0)` 作路径宽，约 127pt 的只读岛里行宽 144pt，尾部「只读预览」被圆角切掉；现在预算改为 `width - 64.0`（56pt 标签 + 两处 4pt 间距）：预算 <24pt 时只留标签，≥110pt 显示完整路径，否则显示文件名。960pt 三栏并排时标签完整落在卡片边框内 |
| 白盒测试 | completed | 新增 `app/layout_wbtest.mbt`：对 120/140/197.5/224/260/360pt 六档断言 `2*cell + 6 <= width` 且 `cell >= 56`；`grid_cell_width(197.5) == 93.75`、`grid_cell_width(120.0) == 56.0` |
| 回归测试 | completed | `moon fmt` / `moon info` 退出 0；`moon check --target native --deny-warn` 0/0；`moon test --target native` 146/146（较 144 新增 2 个布局测试）；`moon build --target native` 退出 0；`git diff --check` 退出 0 |
| 截图 | completed | 新增 `docs/screenshots/mospace-grid-columns.png`（960×760 全窗，2× 采集 1920×1520）、`docs/screenshots/mospace-preview-header.png`（只读行带 3× 放大 1200×345） |
| 待复核 | pending | 960pt 三栏并排时每栏约 160pt，正文按字符折行，未强制最小栏宽；小于 960pt 的窗口由 macOS 钳制；Windows/Linux、光标形状与触控板手势未验收 |

## 2026-11-20 侧栏视图开关收成一枚与标签栏尾部实测预留

| 能力 | 状态 | 证据 |
|---|---|---|
| 图标按钮实测宽度 | completed | MoUI `@views.button` 的布局宽度是 `max(min_size.width, 字形 advance + control_padding_x * 2)`，桌面端 `control_padding_x = 12pt`：单字形按钮写 `width=26` 仍按约 33–34pt 参与布局，`‹ ›` 约 30pt。此前把 26/30pt 当作布局预算，尾端控件比预算宽 3–7pt，压到卡片边框后被 `rounded_clip` 切掉 |
| 侧栏文件视图收成一枚 | completed | 两枚实测按钮 + 轨道在 198pt 内容盒放不下（132 + 6 + 4 + 6 + 34 + 2 + 34 = 218pt）；`file_view_toggle` 改成单个切换：列表态显示 `▦`、网格态显示 `☰`，`ICON_SLOT_WIDTH = 34.0`，`sidebar_track_width(inner) = (inner - 66.0).max(112.0)`，`inner < 166pt` 时收起按钮。960×760 实机侧栏内容盒 220pt：轨道 154pt、按钮 34pt、内容盒右界 285.5pt，`▦` 字形右端 272.5pt，余 13pt 不碰边框 |
| 标签栏尾部预留 | completed | `toggle_width` / `add_width` 改用 34pt，槽位循环按 60pt（两枚 30pt `‹ ›`）预留，`overflow_width = arrow_count * 30.0`；960×760 单栏且检查器收起时编辑岛 305.5–951.5pt，`▤` 字形 x 929–938pt，距岛右界 13.5pt；点它仍能收起 / 展开检查器 |
| 窄分栏头部堆叠 | completed | 编辑岛内容盒 <206pt 时路径行与控件行分两行：960×760 分栏右岛 176.5pt、内容盒 142.5pt，路径 `notes/研究记录.md` 一行、`阅读 / 源码` 两枚 48pt 按钮加 4pt 间距共 100pt 一行，均未越界；实机点 `源码`（屏幕 940,239）进入源码态且按钮变 `预览` 胶囊，再点回渲染态 |
| 白盒测试 | completed | `app/layout_wbtest.mbt`：`sidebar_track_width(198.0) == 132.0`、`ICON_SLOT_WIDTH == 34.0`、inner 166/180/198/240/300/420 六档断言 `track + 34 + 12 + 4 <= inner`、`!sidebar_shows_view_toggle(165.0)` 与 166 阈值、以及 120/146/158/165 四档 `track + 6 + 4 <= inner` |
| 回归测试 | completed | `moon fmt` / `moon info` 退出 0；`moon check --target native --deny-warn` 0/0；`moon test --target native` 152/152；`moon build --target native` 退出 0；`git diff --check` 退出 0 |
| 截图 | completed | 新增 `docs/screenshots/mospace-icon-slot.png`（960×760 全窗，2× 采集 1920×1520）、`docs/screenshots/mospace-icon-slot-zoom.png`（上：侧栏 `▦` 距卡边；下：标签栏 `▤` 距岛边）、`docs/screenshots/mospace-narrow-header.png`、`docs/screenshots/mospace-narrow-header-zoom.png`（窄分栏堆叠头部 3×） |
| 待复核 | pending | 侧栏拖到 180pt 最小宽度时未逐档截图（算式已被 120–420pt 白盒覆盖）；合成 ⌘\ 在脚本注入下不触发拆分，实机改用活动栏 `◫`；单栏 + 检查器收起时点 `◫` 曾让窗口消失一次，本轮未复现；Windows/Linux 未验收 |

## 2026-11-23 迁移到 moui_richtext 0.8.0

| 能力 | 状态 | 证据 |
|---|---|---|
| 删除本地分叉 | completed | 删 `vendor/moui_richtext`（59 文件 / 38,520 行）；`moon.mod` 改 registry `moui@0.8.0`、`moui_richtext@0.8.0`、`moui_skia_renderer@0.8.0`、`moui_webview@0.8.0`；`app/moon.pkg` 改回 registry import |
| WikiLink | completed | 会话 `with_wiki_links(Some(MarkdownWikiLinkOptions::new("mospace-wiki:")))`；阅读器用 `wiki_links~`、`palette~`、`compact_blank_gaps~=true`；`app/wiki_link_wbtest.mbt` 7 项覆盖 opt-in、默认关闭、embed/行内代码保持字面、片段锚点、调色板刷新保留、scheme 解码，以及 `[[notes/q|队列]]` 增量编辑后仍保持 text/target |
| 验证 | completed | 迁移期先在冻结 `24b2f88`（tree `eba12359`）上跑到 282/282，selection 轮换到冻结 `daa109e9`（tree `696c6b8b`）编译探测全绿；最终切 registry 0.8.0：`moon tree` 同族全 0.8.0，11 个包 `moon check` 全 exit 0，逐包测试 283/283，双链回归 7 项通过，负向验证拆掉 `with_wiki_links` 后 4 项失败 |

## 2026-11-24 B 层第一批：标签溢出、快速打开前缀、焦点环与关闭按钮回归

| 能力 | 状态 | 证据 |
|---|---|---|
| B1 标签溢出下拉 | completed | `app/view.mbt` 标签条在折叠时保留 `‹ / ›` 翻页箭头，并新增 `全部标签`（`chevron-down`）按钮；下拉由 `app/tab_overflow.mbt` 绘制，经 `app_overlay_host` 的 NonModal Popover 呈现，锚点为标签条右下角（窗口坐标），列表按标签条顺序列出被折叠的标签，行可切换、行内 `×` 可单独关闭；`TabOverflowOpened/Closed` 进 `app/update.mbt`，激活标签或关闭标签时自动收起；宽度预算在可见槽循环里预留了一枚 30pt 的下拉槽位，1208pt 窗口下 10 个标签折叠为 4 个可见 + 6 个隐藏 |
| B5 快速打开三个前缀 | completed | `app/palette.mbt` 新增 `PalettePrefix`（None/Line/Symbol/Recent）：`:` 复用行号解析与 `JumpToOffset`，`@` 走 `@index.quick_symbols`（新增 `services/index/search.mbt`，按标题/路径模糊打分，返回标题行号与块起始 offset，接受后 `open_location` 直接定位），`~` 只在 `recent_paths` 里检索并在空查询下按最近顺序排序；`PaletteMode::placeholder` 与空结果提示同步说明前缀，其他页签不受影响 |
| C 焦点态统一 | completed | `app/accessibility.mbt` 的 `FocusFrame` 只在 `keyboard_focus_active()` 时描边；`app/program.mbt` 的运行时事件观察者在 `Pointer Down` 调 `note_pointer_input()`、任意 `Keyboard` 调 `note_keyboard_input()`，因此鼠标点过的控件不再留焦点环，Tab 进入时恢复；树行、标签、活动栏、工具栏图标按钮本来就共享 `action_control → focus_frame`，这一层改动同时覆盖它们 |
| B4 关闭按钮回归 | completed | 新增 `app/tab_chrome_wbtest.mbt`：窄标签条（7 个标签、560pt）断言可见标签各有 `关闭 x.md` 按钮且存在 `全部标签`，被折叠标签不出现在条上；打开下拉后断言被折叠的 `a.md…d.md` 各有 Tab 行和独立 `关闭` 按钮；另断言 picker 的打开/激活/关闭状态机与非法组号不改变状态。未改 `app/view.mbt` 的关闭按钮实现 |
| 验证 | completed | `moon fmt --check` 退出 0；11 个包 `moon check` 全 exit 0、0 error；逐包 `moon test` 297/297（app 145、domain 26、ai 10、filesystem 20、index 10、recovery 3、refactor 7、remote 4、terminal 42、workbench 30；较 A 层 288 新增 9：app 8 + index 1）；`moon info` 后 `.mbti` 只新增 `PalettePrefix`、`quick_symbols`、三个 `AppModel` 字段与两条 `Msg` |
| 截图 | completed | `01-tab-overflow-picker.png`（10 标签折叠、下拉 6 项含关闭）、`02-quickopen-symbol.png`（`@` 26 个标题）、`03-quickopen-recent.png`（`~` 最近 10 个按打开顺序）、`04-quickopen-line.png`（`:5` 单行跳转）、`05-focus-ring.png`（Tab 走到侧栏工具栏，焦点环可见），均为 1280×800 |
| 待复核 | pending | 下拉在窄分栏（单栏 < 700pt）时的锚点位置未逐档截图；`~` 只覆盖已建索引的文件；MoUI 侧 `markdown_find_bar` 紧凑布局与树/标签键盘导航仍待 0.9.0 |

## 2026-11-24 B 层第二批：文件树动作与窄分栏下拉锚点

| 能力 | 状态 | 证据 |
|---|---|---|
| B2 文件树动作 | completed | `app/commands.mbt` 的 `ContextFile` 菜单新增「新建文件、新建文件夹、重命名、移动到文件夹、打开所在目录」，同一批消息 `NewFileInFolderRequested` / `NewFolderInFolderRequested` / `RenamePathRequested` / `MovePathRequested` / `RevealPathRequested` 同时写进命令面板（`new-file` / `new-folder` / `rename-file` / `move-file` / `reveal-folder`，补了 `command_english_label` 的英文标签，可用英文名检索）；文件行以父目录为目标，文件夹行以自身为目标 |
| 名称提示框 | completed | 新增 `app/prompt.mbt`：一个 Modal 提示框承载新建文件/文件夹、重命名、移动到文件夹四种动作，标题/提示/占位/确认按钮按 `PromptKind` 分派；`app/update.mbt` 做单段名校验（空、`.`、`..`、`/`、`\\` 拒绝）、同名冲突检查（`@filesystem.path_exists_sync`）、移动防自嵌套，错误就地显示且提示框不关；Enter 提交、Esc/点空白取消 |
| 重命名 / 移动事务 | completed | 接受后写 `rename_source` / `rename_target` 再走既有的 `RenameApplyRequested` 异步事务（`@refactor.plan_rename` + journal + 引用更新）；实机验证 `demo-new.md → demo-renamed.md`，再 `notes → docs` 移动，磁盘与标签栏同步 |
| 服务层新增 | completed | `services/filesystem/sync_fs.mbt` 新增 `path_exists_sync`（文件或目录是否存在，创建/移动前的冲突判断）与 `create_empty_file_sync`（父目录自动建、以零 revision 写入空 UTF-8 文件）；移动复用既有 `rename_path_sync` |
| 新文件创建 | completed | `prompt_create_effect` 在 worker 任务里创建并回 `PromptCreated`，随后展开父目录、列目录、打开新文件；实机新建 `notes/demo-new.md` 后标签栏与面包屑立即切到空文件 |
| 打开所在目录 | completed | 新增 `reveal_folder_effects`：逐级展开祖先目录并只对未缓存子项的目录发 `list_dir_effect`，然后展开左侧栏、切回文件页签；实机执行后 `notes` 展开并列出 9 个文件 |
| C 剩余 hover / cursor | completed | 文件树行、标签、命令面板行、溢出下拉行、欢迎页最近文件行统一补 `CursorStyle::CursorPointer`；欢迎页最近文件行补 `RowHover` 悬停底色；标签行与欢迎页行在指针悬停/U 键路径上都可读 |
| 窄分栏下拉锚点 | completed | 双分栏（单栏约 290pt）下点「全部标签」：下拉左缘贴住该分栏左侧、右缘不越过分栏边界，不覆盖右侧检查器；表头「更多标签 / 10 个隐藏」在 264pt 宽内完整显示（此前 184+64+间距超出 248pt 内宽被裁） |
| 白盒测试 | completed | 新增 `app/prompt_wbtest.mbt` 7 条：单段名校验、重命名交接与无操作关闭、移动保留文件名与自嵌套拒绝、打开所在目录展开祖先、同名冲突就地报错、新文件夹默认名与分隔符拒绝；`commands_wbtest` 新增 1 条断言文件菜单含五项且文件行以其父目录为目标；全量 305/305（app 153，A 层 288 → +17，其中 B1/B5/C/B4 九条、本批八条） |
| 截图 | completed | 目录 `/home/chuang/.dsh/bot/workspace/mospace-b2-shots/`：`01-new-file-prompt.png`、`02-new-file-created.png`、`03-rename-prompt.png`、`04-renamed.png`、`05-file-moved.png`、`06-reveal-folder.png`、`07-narrow-picker.png`，均 1280×800 |
| 待复核 | pending | Linux 的 MoUI 后端没有原生右键菜单宿主（`ShowMenu` 只在 macOS/Windows 实现），本机只能从命令面板触发同一批动作；右键菜单项本身由 `context_menu_commands` 的白盒测试覆盖，macOS 实机未复测。提示框打开时输入框不会自动获得键盘焦点，需点一下或用 Tab 走过去 |

## 2026-11-24 B 层收尾：提示框自动聚焦、文件夹选择器与 Linux 菜单宿主评估

| 能力 | 状态 | 证据 |
|---|---|---|
| 提示框自动聚焦 | completed | 输入框加稳定键 `prompt-input`（`View::key`），`prompt_show` 置 `prompt_focus_pending`，`app/program.mbt` 的事件观察者在下一个事件前调 `AppRuntime::focus_key("prompt-input")`；实机从命令面板打开「新建文件」后**不点输入框**直接键入 `kbd-created.md` 并回车，`docs/kbd-created.md` 写入成功 |
| 新建默认名 | completed | 提示框打开时输入框为空、占位符显示默认名（`untitled.md` / `untitled-folder`）；空提交即采用默认名，避免文本控件光标落在开头时键入内容被前缀到默认名之前（此前出现 `auto-focus.mduntitled.md`）|
| 移动文件夹选择器 | completed | `PaletteMode` 新增 `Folders`：`MovePathRequested` 置 `move_source` 后以文件夹模式打开命令面板；列表由 `palette_folder_results` 生成（根目录 + 文件树目录 + 索引文档父目录，去重排序，过滤掉源目录与源目录子树），行显示文件夹图标/名称/路径，面板头改成「移动 <文件> 到哪个文件夹？」；方向键选择、回车移动、Esc 取消；实机把 `docs/auto-focus.md` 移回 `notes` 成功，磁盘与标签栏同步 |
| 代码整理 | completed | `PromptKind` 去掉 `MovePath`（改由选择器承担）；`.mbti` 新增 `PaletteMode::Folders`、两个 `AppModel` 字段，删除 `PromptKind::MovePath` |
| Linux 右键菜单宿主评估 | assessed | MoUI 的 Linux 宿主**已有** `ShowMenu` 实现：`moui/backend/linux/linux_service_host.c:935` 的 `moui_linux_show_menu` 把命令表转成 zenity / kdialog 的命令行并捕获选中行，两者都不存在时返回 -2（不可用）。本机没有 zenity/kdialog；noble 的 zenity 4 依赖 `libgtk-4`/`libadwaita`（未装），zenity 3.42/3.28 依赖 `libwebkit2gtk-4.0`（未装），只有 `libgtk-3.so.0` 在。因此不是 MoUI 缺实现，而是依赖一个可选的外部对话框程序；桌面发行版自带 zenity 时右键菜单可用，无头服务器/CI 不可用 |
| 白盒测试 | completed | `prompt_wbtest` 调整为选择器语义（2 条：列表过滤与接受移动、源目录子树不出现在列表），新增默认名与自动聚焦状态断言；全量 **306/306**（app 154，上一批 305 → +1 净增，移动用例从 1 条改为 2 条） |
| 截图 | completed | `/home/chuang/.dsh/bot/workspace/mospace-b2.1-shots/`：`01-new-file-autofocus.png`（未点击直接键入）、`02-move-folder-picker.png`（移动选择器，notes 选中）、`03-kbd-created.png`（`docs/kbd-created.md` 已创建并打开），均 1280×800 |
| 建议 | pending | 0.9.0 若要 Linux 右键菜单在任何环境可用，需要 MoUI 增加「不依赖 zenity/kdialog 的视图级菜单回退」（复用 `context_menu_region`/命令表，估 1–1.5d）；否则只能把 zenity/kdialog 作为 Linux 运行依赖写进文档，并在桌面发行版上验收。MoSpace 侧两种方案都不用再改 |

## 2026-11-24 依赖切到 registry 0.9.0

| 能力 | 状态 | 证据 |
|---|---|---|
| 依赖切换 | completed | `moon.mod` 的五个 MoUI 族 pin 全部改 `0.9.0`（`moui`、`moui_richtext`、`moui_markdown`、`moui_skia_renderer`、`moui_webview`），`moui.project.json` 的 `mouiVersion` 同步为 `0.9.0`；本机 registry 索引此前没有 0.9.0，先跑 `moon update`（`Registry index updated successfully`）再解析 |
| 解析证据 | completed | `moon tree` exit 0，MoUI 族 11 行全部 0.9.0（`moui@0.9.0`、`moui_markdown@0.9.0`、`moui_richtext@0.9.0`、`moui_skia_renderer@0.9.0`、`moui_skia@0.9.0`、`moui_webview@0.9.0`），没有 0.8.x 残留、没有指向本地源码副本的路径依赖；完整树 `/home/chuang/.dsh/bot/workspace/mospace-b3-shots/moon-tree-0.9.0.txt` |
| 门禁 | completed | `moon fmt --check` exit 0；11 个包 `moon check` 全部 exit 0、0 error；逐包 `moon test` **306/306**（app 154、domain 26、ai 10、filesystem 20、index 10、recovery 3、refactor 7、remote 4、terminal 42、workbench 30），与切依赖前的 0.8.0 基线一致，说明 0.9.0 的纯增量改动没有行为漂移 |
| 双链回归 | completed | `app/wiki_link_wbtest.mbt` 7 条全过（opt-in、默认关闭、片段锚点、embed 与行内代码保持字面、palette 刷新保留、`[[notes/q\|队列]]` 增量编辑后 text/target 仍保留）；`moon test app -f "*wiki*"` 8/8（含 `navigation_wbtest` 的 `wiki link text uses a path target and readable alias`），`*embeds*` 1/1 |

## 2026-11-24 B3 文件树键盘导航

| 能力 | 状态 | 证据 |
|---|---|---|
| 键盘走查 | completed | 新增 `app/tree_nav.mbt`：`tree_items_from_rows` 把扁平可见行按缩进重建成嵌套 `TreeItem` 骨架，`tree_nav_step` 调 0.9.0 的 `@data.tree_navigation_target` 得到目标行；Up/Down 逐行、Home/End 到首末可见行，折叠子树不会被当成落点；光标锚点用「收到按键的那一行」而不是模型里的旧光标，Tab 焦点换行后不会错位 |
| 折叠分支展开 | completed | 可见行重建看不到折叠目录的子行，MoUI 对 ArrowRight 返回 None；app 侧补一条规则：目标行是目录且未展开时给 `ExpandRow`，复用 `expand_tree_dir`（push `expanded` → `refresh_tree_rows` → `list_dir_effect`）|
| 左右键语义 | completed | 展开目录 ArrowLeft 折叠（`CollapseRow`），文件或已折叠目录 ArrowLeft 退到父行（`FocusRow`）；ArrowRight 在展开目录上进第一子行、在折叠目录上展开 |
| active / selected 分离 | completed | `AppModel` 新增 `tree_active`（键盘光标）与 `tree_focus_pending`（待落位行），`active_path()`（当前打开文档）不变；行底色：打开文档 `ui_accent_soft()`、键盘光标 `ui_hover()`，焦点环仍由 `FocusFrame` 按 `ctx.focused` 画。实机点 `docs` 再按两次 Down，光标停在 `index.md` 且编辑器仍开 `kbd-created.md`，再按 Enter 才切标签 |
| 焦点落位 | completed | `focus_frame` / `action_control` 增加可选 `on_key`（返回 `Msg?`，未认领的键继续走 Enter/Space 回退和全局快捷键）；树行用 `TreeNavKey(path, event)` 上报。`app/program.mbt` 的事件观察者消费 `tree_focus_pending`：`AppRuntime::focus_key("tree:<path>")` 再 `scroll_to_key(..., alignment=Nearest)` |
| 滚动跟随 | completed | 在 `docs/bulk/` 的 40 行里连按 30 次 Down，光标到 `item-30.md` 时侧栏自动滚到中段（滚动条可见）；Home 回 `docs` 并滚到顶，End 到 `notes` 并滚到底 |
| 白盒测试 | completed | 新增 `app/tree_nav_wbtest.mbt` 7 条：可见行顺序走查（折叠子树不可落点）、Home/End、左折叠与退父、右展开与进子（含折叠目录回退）、未按下与无关键不移动、方向键只移光标不开文档、右箭头原地展开分支；全量 **313/313**（app 161，上一批 306 → +7）|
| 截图 | completed | `/home/chuang/.dsh/bot/workspace/mospace-b3-shots/`：`01-tree-cursor.png`（光标 `auto-focus.md`、打开文档 `kbd-created.md`）、`02-cursor-separate-from-open.png`（光标第三行 `index.md`）、`03-enter-opens-row.png`（Enter 打开并切换标签）、`04-left-steps-out.png`、`05-left-collapses.png`、`06-right-expands.png`、`07-walk-scrolls.png`（30 步滚动）、`08-home-to-top.png`、`09-end-to-bottom.png`，均 1280×800 |
| 待复核 | pending | 折叠目录尚未加载子项时 ArrowRight 靠 app 侧回退（MoUI 可见行重建看不到隐藏子行）；`tree_active` 在 Tab 焦点离开树后仍留浅色底（与 VSCode 的暗选中一致，是否要随焦点淡出待定）；0.9.0 的 `markdown_find_bar` 紧凑布局本轮未接 |
