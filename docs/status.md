# 任务状态审计（A00–A09）

本文件按实施计划的 DoD 逐项记录当前状态。`completed` 仅表示该任务的交付物和验收证据已满足；平台或外部服务未验证时标记 `partial` 或 `blocked`。

| ID | 状态 | 已交付证据 | 未完成/阻塞 |
|---|---|---|---|
| A00 基础验证 | partial | 依赖锁定 MoUI 0.6.2、RichText 0.6.2、`mizchi/markdown` 0.8.4；`moon check/build` 通过；macOS 首帧与真实交互通过；许可清单见 `NOTICE.md` | Windows/Linux 按用户决定暂不测试；SQLite 未验证；模型传输仅完成请求形状测试，未真实请求；三端 IME/无障碍矩阵未建立 |
| A01 领域与交互契约 | completed | `domain/` 路径、资源、revision、链接、标题 slug、工作空间策略；相关测试通过 | — |
| A02 文件与恢复 | partial | 严格 UTF-8/BOM/CRLF、冲突判定、原子写（异步与同步路径均测试通过）、目录策略、回收站、草稿/操作 journal、watch 合并状态机；真实 UI 保存已验证原子替换 | 平台 watcher 未接线；回收站恢复 UI 未提供 |
| A03 工作台 | partial | 文档 Store、单资源唯一缓冲、标签、两个编辑组、树、导航历史、布局 JSON 与 settings 读写 | 命令面板/完整快捷键未实现；布局跨重启恢复未做端到端运行验证；标签条视觉与切换未完整验收 |
| A04 笔记与代码 Viewer | partial | Markdown 编辑/阅读、`MarkdownDocumentSession` 事务、每文档历史、笔记查找与选择定位、代码只读查看、按扩展名选择高亮、行号；macOS 真实验证：代码查找/选择复制、笔记查找“保存”得到 1/1、笔记编辑后原子保存 | 大文件/长文窗口化、IME/emoji、性能未验收；笔记查找的选区视觉高亮未人工复核 |
| A05 索引与搜索 | partial | CST 提取（wikilinks、span、frontmatter）、全库启动索引、草稿覆盖、中文子串搜索、路径/类型/标签过滤、快速打开、反链/断链；测试通过 | 搜索在 UI 线程同步执行；查询取消与旧 revision 丢弃未实现；SQLite/FTS5 未验证 |
| A06 双链与引用事务 | partial | 链接解析/歧义/断链、反链 UI、rename/move 计划、最小 destination 补丁、预检、journal、失败回滚；核心测试通过；重命名 UI 已接线 | `[[` 自动补全未实现；链接点击跳转未接入编辑态；rename UI 未做端到端人工验证；外部 rename 识别未实现 |
| A07 AI 基础服务 | partial | 会话状态机、取消/迟到事件、上下文预算、引用校验、OpenAI-compatible 请求构造、超时/错误解析、提案 revision 校验；测试通过；本地 fake endpoint 真实 HTTP 探针通过；UI 同步 curl 桥已完成端到端请求 | 未使用真实第三方 endpoint；非流式；UI 同步请求会短暂阻塞；凭据库未接入（仅内存）；worker 异步 emit 路径未采用 |
| A08 AI 知识交互 | partial | 右侧问答/代码解释/整理选区/建议链接入口；检索来源；引用校验；本地 fake endpoint 端到端验证：回答插入笔记并保存到磁盘；无凭证降级 | 选区整理/代码解释/关联建议仅完成入口与请求构造，未逐一做 UI 端到端；真实模型质量未验证；插入后撤销未单独验收 |
| A09 三平台集成与 MVP | partial | macOS 真实闭环完成：目录、笔记编辑/保存、代码查找/复制、双链反链、AI 问答插入、笔记查找与每文档历史；首帧 smoke 退出 0 | 用户明确决定 Windows/Linux 暂不测试，本迭代按 macOS 单平台交付；`cmd/linux`/`cmd/windows` 在 macOS 上产出仍是 Mach-O；三平台安装包、IME/DPI/无障碍未验收。不能宣称三平台 MVP 完成 |

## 当前最小纵向闭环（macOS）

1. 启动并打开目录。
2. 展开文件树，打开 Markdown 笔记。
3. 编辑正文并保存（同步适配器 + 冲突检查）。
4. 全库索引后查看反链。
5. 打开代码文件，查看行号与 MoonBit 高亮。
6. 右侧面板输入重命名目标并执行引用更新（核心事务已测试）。

## 下一步优先级

1. 在 Windows 与 Linux 真机启动并完成同一闭环，记录输入法、字体、文件对话框与打包问题。
2. 按需恢复 Windows/Linux 真机验收（当前用户决定暂缓）。
3. 将 UI 保存切回原子写 effect，并解决异步任务 emit 生命周期。
4. 接入平台 watcher 与查询取消。
5. 补 `[[` 补全、链接点击跳转、文档查找、选择复制。
6. 用真实或本地 OpenAI-compatible endpoint 验证 AI 问答、取消与插入。
7. 建立 1 万笔记/10 万行代码性能基准与 SQLite 索引验证。

## 2026-11-16 导航与命令层迭代

| 能力 | 状态 | 证据 |
|---|---|---|
| 命令目录 × 全局快捷键 × 命令面板 | completed | `app/commands.mbt` 单源；⌘P/⌘⇧P/⌘⇧F、方向键、Enter、Esc 实机验证 |
| 快速打开 / 全库搜索 / 最近文件 | completed | `quick_open` 接入 UI；最近文件去重、上限与 JSON 设置持久化；单测覆盖 |
| 大纲 | completed | 右侧大纲随光标高亮、点击跳转；`active_outline_index` 单测 |
| 标签聚合 | completed | frontmatter + 行内 `#tag` 提取；左侧「文件/标签」页签；实机验证 #架构 |
| 链接页 | completed | 反链点击定位、出链、当前文档标签、断链提示 |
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
