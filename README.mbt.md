# MoSpace

![MoSpace 工作台](docs/screenshots/mospace.jpg)

MoSpace 是一个使用 [MoUI](https://github.com/wzzc-dev/MoUI) 构建的本地知识工作台。一个工作空间就是一个本地目录：Markdown 笔记、代码和附件共享文件树、搜索、双链与导航。

## 界面

界面采用浅色纸张工作台：左侧紧凑资源树、中央标签与文档卡片、右侧上下文/AI 面板。视觉参考 Winc 的工作台密度与 momark 的阅读卡片。

## 功能

- 笔记编辑、阅读、查找与可靠保存（UTF-8/BOM/CRLF、原子写、冲突检测、草稿恢复）。
- 代码只读查看：MoonBit 词法高亮、行号、全文复制。
- 文件树、全文/路径/标签搜索、快速打开。
- WikiLink / Markdown 链接、标题锚点、反向链接、重命名与移动时的引用更新。
- AI 辅助：基于本地检索的问答（附来源）、选区整理、代码解释、预览后插入笔记。
- macOS、Windows、Linux 原生入口。

## 构建与运行

```sh
moon check --target native
moon test --target native
moon build --target native
```

运行 macOS 版本：

```sh
MOUI_FIRST_FRAME_EXIT=1 ./_build/native/debug/build/cmd/macos/macos.exe /path/to/workspace
```

Windows/Linux 入口分别在 `cmd/windows`、`cmd/linux`；当前按用户决定暂不测试。注意：在 macOS 上产出的这两个文件仍是 Mach-O，不是目标平台二进制；必须在目标系统重新构建与验收。

首次构建需要下载 Skia 预编译产物；如网络受限，可为构建命令设置代理：

```sh
export https_proxy=http://127.0.0.1:7897 http_proxy=http://127.0.0.1:7897
moon build --target native
```

## AI 配置

AI 功能使用 OpenAI-compatible endpoint。右侧 AI 面板可填写 endpoint、模型名和 API key；密钥只保存在当前会话内存中，不写入工作空间或普通日志。没有配置时，笔记、文件、双链和搜索仍可独立使用。

## 数据布局

```text
<workspace>/
  notes/            普通 Markdown 笔记
  src/              代码与文本
  assets/           图片和附件
  .mospace/         工作空间配置、草稿、操作日志、回收站（应用数据）
```

索引和布局是可重建/本机状态；原始文件始终是内容权威来源。索引损坏可删除重建，`.mospace/recovery` 与 `.mospace/trash` 不能当缓存清理。

## 架构与验证

- [架构说明](docs/architecture.md)
- [验证记录与已知限制](docs/verification.md)

## 已知限制

- 代码查看器提供全文复制，尚未实现逐段选择复制；代码编辑、语义跳转、终端、Git、调试后置。
- 文件监视事件合并逻辑已实现，但平台 watcher 尚未接线，当前以手动刷新为主。
- 窗口保存使用带冲突检查的同步写入；临时文件 + rename 的原子写路径已实现并测试，但尚未接回 UI effect。
- 回收站已实现移入，恢复按钮尚未提供。
- AI 当前为非流式整包响应；真实 provider 兼容性、性能和三平台 IME/无障碍行为仍待验收。

## 许可

MoSpace 代码为 Apache-2.0。依赖许可见各上游项目；发布前需按实际依赖闭包补齐 NOTICE 与第三方许可审核。