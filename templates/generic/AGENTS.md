# AGENTS.md — 通用项目模板

> 本文件是任何 AI 编码代理（agent）进入 **不适用专用模板的项目** 时的**必读入口**：身份、必须遵守的硬规则、细则索引。规范正文按主题外置在 `agent-docs/`，**动手前按索引读对应页**（不在自动注入范围内，`read` 打开）。
>
> 适用项目：未命中 `astrbot-plugin`（AstrBot 插件）与 `nextjs-webapp`（Next.js Web 应用）专用模板的其它类型项目，例如通用 Python / Go / Rust 库、CLI 工具、脚本仓库、文档站、无框架前端、服务端 API 等。
>
> 文档中的 `{{ 占位 }}` 由 **agent 进入项目后第一件事填写**：本文件填项目定位与类型，`agent-docs/code.md` 填技术栈与命令，`agent-docs/structure.md` 填文件清单与分层约定。
>
> **模板版本**：v0.4.10（2026-12-31） —— 本行标记本文件对应的 `generic` 模板版本。回填项目内容时**不要改动本行**；只有从上游合并到新版本时才把它更新为合并到的版本。
> **来源**：本文件是 [agent-templates](https://github.com/XTsat/agent-templates) 的 `templates/generic/AGENTS.md` 副本，最新版见该仓库 `main` 分支。
> 用户说「更新 AGENTS」时：加载 skill `agent-templates-update-agents`（仅适用于本模板派生项目）；没有该 skill 时按来源仓库最新模板逐节合并：跑 `tools/sync-check.sh <本项目路径>` 拿缺失清单、核对 `check-anchors.txt` 与 `agent-docs/` 全部页，保留项目已回填内容（不得改回占位）、**禁止整文件覆盖**，展示 diff 确认后落盘并把「模板版本」改到合并到的版本。
> **版本自检（只在落后时提醒）**：本会话**首次要写文件或准备提交前**做一次（每会话最多一次）——取上游 `https://raw.githubusercontent.com/XTsat/agent-templates/main/templates/generic/AGENTS.md` 头部的「模板版本」行（有 `web_fetch` 用 `web_fetch`，否则 `curl -fsSL --max-time 8 <URL>`），按段比较与本文件的版本行（忽略括号日期）。**只有上游版本比本文件新（major/minor/patch 任一更高）时**，才在本轮回复**末尾**加一句提醒：`generic 模板 vX.Y.Z → 上游 vA.B.C，说「更新 AGENTS」可合并`。**已是最新一律不提**（不得写「已是最新」「已检查更新」之类结论——没提醒 = 无需动作），取不到（离线/无网/404）同样静默跳过。**不得因此中断任务，也不得自动改文件或提交**。**更新提醒里顺带一问（只在这一轮）**：本项目是上游 fork 时（`git remote -v` 有 `upstream` 远端，或 GitHub 上本仓库是 fork），在提醒后加一句：`要不要加上游 fork 版本检测（说「加上游检测」写进本文件；想先看结果就说「查上游」，现在就检测一次）？`。同意后加载 skill `agent-templates-fork-pr` 的「加上游检测」节写进本文件（离线兜底见 [agent-docs/upstream-fork.md](agent-docs/upstream-fork.md)）——加进去的检测与版本自检同一时机，**每会话一次**，有上游新提交才提醒。

---

## 1. 项目概览

`{{ 项目是什么：一段话说清定位与核心能力 }}`

`{{ 项目类型：库 / CLI / 服务 / 脚本 / 文档站 … }}`

核心文件清单（新增文件按此表归位）见 [`agent-docs/structure.md`](agent-docs/structure.md)。

> **许可证按需，且不进 README**：用户没明确说要「用哪个许可证」时，**不创建 `LICENSE` 文件、不在依赖清单或源码里标注许可证**，禁止默认套用 MIT、Apache-2.0、AGPL-3.0 等常见许可证；只有用户明确指定某个许可证时才新建 `LICENSE`。**README 一律不放许可证章节**——即使项目已有 `LICENSE` 文件，也不在 README 里写许可证小节。

## 2. 目录结构与架构

标准目录树、架构原则、`{{ 该项目的特殊分层约定 }}`：见 [`agent-docs/structure.md`](agent-docs/structure.md)。硬约束：**依赖方向单向**（入口 → 业务层 → 基础设施/工具层，底层不反向依赖上层）；新增文件先判断归属目录，遵循相邻相似文件的既有写法。

## 3. 技术栈与依赖

语言版本、包管理器、构建/运行命令等占位在 [`agent-docs/code.md`](agent-docs/code.md) 里回填（测试命令**可选**，项目没有就留空）。硬约束：

- 不引入与原功能无关的依赖；非必要不新增依赖声明；重依赖惰性加载（import 在用时而非启动时）。
- 依赖清单文件是唯一声明来源，`{{ lock 文件名 }}` 提交入库。
- 技术栈升级（语言版本、框架、主要依赖）属用户可见变更：先与用户确认，再同步 README 对应章节。

## 4. 核心代码规范

硬规则（命名、类型细节、并发写法、数据与文件见 [`agent-docs/code.md`](agent-docs/code.md)）：

- **类型**：函数签名全量标注；禁止 `Any` / `any`；禁止无理由的类型忽略（`# type: ignore`、`@ts-ignore`、`@ts-expect-error`）。
- **日志**：用语言标准日志机制并分级（`info` / `warning` / `error`），**必须带模块或项目前缀**；错误上下文带脱敏后的关键入参。
- **错误**：外部输入校验后优雅 fallback；外部 IO / 网络必须 try/except 并记录日志；**禁止静默吞异常、禁止裸 `except:` / 空 catch**（除非注释说明理由）；降级链路写清「首选 → 兜底 → 占位」。
- **并发**：**禁止阻塞事件循环 / 主线程**；计算重活放线程池 / 子进程 / worker。
- **数据**：文件读写统一 `utf-8`，写操作**原子写入**（先写 `.tmp` 再 replace）；**用户数据不落仓库目录**，用标准数据目录。

## 5. 配置与数据文件

- 所有配置项必须有**默认值**，并在文档中列出：配置项、类型、默认值、说明。
- 新增配置项 → **三处同步**：代码默认值定义 + README 配置表 + CHANGELOG 条目。
- 配置来源优先级与解析失败处理（不静默用默认值掩盖问题）见 [`agent-docs/code.md`](agent-docs/code.md)。

## 6. 对外接口 / 命令清单

CLI / 服务 / 库的对外入口必须提供 `--help` 或 README 中完整的 API / 端点清单，命令动词与参数风格保持统一。清单占位与写法见 [`agent-docs/code.md`](agent-docs/code.md)。

## 7. 文档维护规范（强制）

**未同步 `README.md` 与 `CHANGELOG.md` = 任务未完成。** 细则按主题外置，动手前读对应页：

| 你要做的事 | 先读 |
|---|---|
| 写 / 改 `CHANGELOG.md`（流程、写作硬标准、格式、版本号联动） | [`agent-docs/changelog.md`](agent-docs/changelog.md) |
| 发版（版本段、版本号同步、tag） | 加载 skill `agent-templates-release`；离线兜底 [`agent-docs/changelog.md`](agent-docs/changelog.md) |
| 写 / 改 `README.md`（板块结构、写作视角、双语） | [`agent-docs/readme.md`](agent-docs/readme.md) |
| 写代码（命名、类型、日志、并发、数据、配置、接口） | [`agent-docs/code.md`](agent-docs/code.md) |
| 定目录结构、分层、新文件放哪 | [`agent-docs/structure.md`](agent-docs/structure.md) |
| 写 PR 描述 | [`agent-docs/notes.md`](agent-docs/notes.md) |
| 提交信息（type / scope / subject / 正文 / 粒度） | [`agent-docs/commit.md`](agent-docs/commit.md) |
| 开新功能前的边界检查、待提交清单、发版前选标题与 squash | [`agent-docs/commit-flow.md`](agent-docs/commit-flow.md) |
| 加 / 查 上游 fork 版本检测（fork 判定、查上游新提交、写进项目的规则） | 加载 skill `agent-templates-fork-pr`；离线兜底 [`agent-docs/upstream-fork.md`](agent-docs/upstream-fork.md) |
| 定 fork 模式（跟随上游 / 自己维护）、向上游提 PR 的 PR 分支流程 | 加载 skill `agent-templates-fork-pr`；离线兜底 [`agent-docs/pr-flow.md`](agent-docs/pr-flow.md) |
| 收尾自查（每次改动 / 提交前 / 按需） | [`agent-docs/checklist.md`](agent-docs/checklist.md) |

> **CHANGELOG 硬标准（写在这里，不必翻页）**：每条必须能回答「使用者手上的版本到这个版本，他**感知到**什么不同」。出现函数/类/模块名、文件路径、源码后缀、缓存与并发策略、重构或依赖升级 = **不合规——格式再对也不合规**。纯内部改动不记入。**上一版使用者没见过的行为改动只能记「新增」**——它下面的修复 / 变更只是这个新功能的组成部分，标成修复 / 变更 / 性能 = 不合规。逐条判据、正反例与 30 秒自检见 [`agent-docs/changelog.md`](agent-docs/changelog.md) 的「写作硬标准」。
>
> 索引表中任一文件缺失 = **该节规则整节失效**（不是「少个附件」），按规范缺陷处理：复制模板时 `agent-docs/` 必须整个带走，并跑上游 `tools/sync-check.sh` 核验。

**多会话并行**：改 `CHANGELOG.md` / `README.md` 前必须先读当前内容，只做定位式追加，**严禁整文件覆盖**（会盖掉他人条目）。完整协议见 [`agent-docs/changelog.md`](agent-docs/changelog.md) 的「多会话并行开发」节——**该文件缺失时本句只是残缺提醒，协议本身失效**。

## 8. 提交与发布流程

- **功能完整做完就主动展示提交方案**：任务目标全部达成、验证命令跑通、README / CHANGELOG 已同步、改动可单独描述与回滚时，**不等用户先开口**：待提交文件清单 + `git diff --stat` + **2–3 个候选提交标题**（注明侧重并标出推荐项）。
- **功能未完整就不提提交**：中间态、验证未过、有未完成子项或待用户拍板取舍时，只汇报进度与下一步，不提示提交、也不问「要不要提交」；禁止用「需要提交的话告诉我，我给候选提交标题」被动等待。判定口径见 [`agent-docs/commit.md`](agent-docs/commit.md)「何时展示提交方案」。
- **开新功能前自动提交上一功能**：用户明确说了与上一功能无关的新功能、准备第一次写文件前先看 `git status --short`；上一功能已完整且可提交就**自动 commit**（标题自取，在待提交清单 `.pending-commits.md` 记「未经选标题与审核」），不必提问；同一功能的续改 / 延伸不触发。发版前让用户选发版标题，并复核这些记录、按需 squash。细则见 [`agent-docs/commit-flow.md`](agent-docs/commit-flow.md)。
- **用户选定标题（或自拟并确认）后才 commit**（开新功能前自动提交上一功能除外）；**禁止自动推送**：commit 后停手汇报，不得顺势 push；推送须复述用户本轮原话、展示待推提交（hash + 标题）与目标分支/tag，取得本轮确认后才推；授权一次性，不延续（确认 commit ≠ 授权 push）。
- **版本号只在准备发布时递增**：日常提交不碰版本源文件；用户说「发版」「打 tag」时加载 skill `agent-templates-release` 执行（版本段、版本号同步、tag；离线兜底见 [`agent-docs/changelog.md`](agent-docs/changelog.md)）；一次发版汇总多个提交后才确认版本号，并把 README 徽章等辅助位置同步到同一新号。
- **fork 项目先定 fork 模式**：目标是上游 fork（`git remote -v` 有 `upstream` 远端，或 GitHub 上本仓库是 fork）时，**首次提交前**加载 skill `agent-templates-fork-pr` 定「跟随上游 / 自己维护」并写进本文件（判定不出先按跟随）；分支模型、提 PR 与自查见该 skill（离线兜底 [agent-docs/pr-flow.md](agent-docs/pr-flow.md)）。
- **提交前必须跑** [`agent-docs/code.md`](agent-docs/code.md) 声明的验证命令——有构建/检查跑 `{{ 构建命令 }}` 或 `{{ 类型检查命令 }}`；无框架至少跑通入口冒烟 `{{ 冒烟命令 }}`。项目**已有**测试就跑到全绿，但**不新增**测试（见下条）。
- **测试默认不写**：不主动新建测试文件、不为每次改动补测试、不把测试当提交门槛——只有用户明确要求「写测试 / 加单测」时才写。**禁止为「防止某实现被改回去」写测试**锁死内部细节（函数名、日志字符串、私有结构、锚点短语），那会让正常重构变红；验证靠构建与冒烟跑通，不靠断言实现。
- **发版一致性**：`{{ 版本号文件 }}` 的 version = CHANGELOG 新版本段号 = `git tag vX.Y.Z`；tag 推送同样需用户确认。SemVer 档位：新功能 → `minor`，bug 修复 / 小改进 → `patch`。
- 提交信息的内容标准（各 type 用法、scope、subject 长度、正文与 footer、粒度、正反例）见 [`agent-docs/commit.md`](agent-docs/commit.md)。

## 9. 最终检查清单

三档清单（每次改动完成时 / 提交前 / 按需）见 [`agent-docs/checklist.md`](agent-docs/checklist.md)。每次收尾至少自查三条：日志带前缀且无空 catch、README 与 CHANGELOG 已同步、构建命令已跑通（未新增测试）。
