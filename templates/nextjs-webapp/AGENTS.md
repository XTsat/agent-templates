# AGENTS.md — Next.js Web 应用模板

> 本文件是任何 AI 编码代理（agent）进入 **Next.js Web 应用项目** 时的**必读入口**：身份、必须遵守的硬规则、细则索引。规范正文按主题外置在 `agent-docs/`，**动手前按索引读对应页**（不在自动注入范围内，`read` 打开）。
>
> 适用项目：基于 Next.js + React + TypeScript + Tailwind CSS 的 Web 应用（App Router + pnpm）。
>
> **模板版本**：v0.4.10（2026-12-31） —— 本行标记本文件对应的 `nextjs-webapp` 模板版本。回填项目内容时**不要改动本行**；只有从上游合并到新版本时才把它更新为合并到的版本。
> **来源**：本文件是 [agent-templates](https://github.com/XTsat/agent-templates) 的 `templates/nextjs-webapp/AGENTS.md` 副本，最新版见该仓库 `main` 分支。
> 用户说「更新 AGENTS」时：加载 skill `agent-templates-update-agents`（仅适用于本模板派生项目）；没有该 skill 时按来源仓库最新模板逐节合并：跑 `tools/sync-check.sh <本项目路径>` 拿缺失清单、核对 `check-anchors.txt` 与 `agent-docs/` 全部页，保留项目已回填内容（不得改回占位）、**禁止整文件覆盖**，展示 diff 确认后落盘并把「模板版本」改到合并到的版本。
> **版本自检（只在落后时提醒）**：本会话**首次要写文件或准备提交前**做一次（每会话最多一次）——取上游 `https://raw.githubusercontent.com/XTsat/agent-templates/main/templates/nextjs-webapp/AGENTS.md` 头部的「模板版本」行（有 `web_fetch` 用 `web_fetch`，否则 `curl -fsSL --max-time 8 <URL>`），按段比较与本文件的版本行（忽略括号日期）。**只有上游版本比本文件新（major/minor/patch 任一更高）时**，才在本轮回复**末尾**加一句提醒：`nextjs-webapp 模板 vX.Y.Z → 上游 vA.B.C，说「更新 AGENTS」可合并`。**已是最新一律不提**（不得写「已是最新」「已检查更新」之类结论——没提醒 = 无需动作），取不到（离线/无网/404）同样静默跳过。**不得因此中断任务，也不得自动改文件或提交**。**更新提醒里顺带一问（只在这一轮）**：本项目是上游 fork 时（`git remote -v` 有 `upstream` 远端，或 GitHub 上本仓库是 fork），在提醒后加一句：`要不要加上游 fork 版本检测（说「加上游检测」写进本文件；想先看结果就说「查上游」，现在就检测一次）？`。同意后加载 skill `agent-templates-fork-pr` 的「加上游检测」节写进本文件（离线兜底见 [agent-docs/upstream-fork.md](agent-docs/upstream-fork.md)）——加进去的检测与版本自检同一时机，**每会话一次**，有上游新提交才提醒。

---

## 1. 项目概览

基于 Next.js App Router 的全栈 Web 应用：React 服务端/客户端组件 + API 路由 + next-intl 国际化 + Tailwind CSS v4 + shadcn/ui 风格组件库。技术栈清单见 [`agent-docs/code.md`](agent-docs/code.md)，目录树与组件边界见 [`agent-docs/structure.md`](agent-docs/structure.md)。

## 2. 目录结构与架构

标准目录树、组件边界表、新增文件的归属目录：见 [`agent-docs/structure.md`](agent-docs/structure.md)。硬约束：**纯展示组件默认是服务端组件，不加 `'use client'`**——只有含状态/事件/副作用的组件才加。

## 3. 技术栈与依赖

Next.js（App Router）、React 19+、TypeScript 严格模式、Tailwind CSS v4（`@import "tailwindcss"`）、pnpm。硬约束：

- **禁止** `any`、`@ts-ignore`、`@ts-expect-error`；
- **禁止** Tailwind v3 的 `tailwind.config` 扩展写法（v4 用 `globals.css` 的 `@theme`）；
- 类名合并只用 `@/lib/utils` 的 `cn()`，**禁止字符串拼接**；
- 不引入新的动效库（只用 `tailwindcss-animate` / CSS transition）。

完整清单见 [`agent-docs/code.md`](agent-docs/code.md)。

## 4. 核心代码规范

硬规则（细则见 [`agent-docs/code.md`](agent-docs/code.md)）：

- **先复用再新建**：优先用 `src/components/ui/` 的现有组件与相邻页面写法；**新建基础组件、或更改现有组件/页面的写法，必须先问用户**。
- **颜色不用硬编码**：主题色/圆角/字体一律取 `globals.css` 的 `@theme` 变量，按语义类用（`bg-primary`、`text-muted-foreground`）。
- **i18n 先判断后执行**：项目已有 `messages/`、`src/app/[locale]/`、`next-intl` 之一 → 所有面向用户的文案必须中英双份，两个语言文件同步改、键名 camelCase 一致，禁止硬编码到组件；项目完全没有 i18n 痕迹 → **不要**为此引入 i18n、不要新建语言文件或 locale 路由；判断不清先问用户。
- **注释只写 non-obvious reason**，不保留被注释掉的旧代码与调试输出。
- **多文件改动必须参照相邻相似文件的既有写法**（单引号、行尾无分号，以 ESLint/Prettier 为准）。

## 5. 文档维护规范（强制）

**未同步 `README.md` 与 `CHANGELOG.md` = 任务未完成。** 细则按主题外置，动手前读对应页：

| 你要做的事 | 先读 |
|---|---|
| 写 / 改 `CHANGELOG.md`（流程、写作硬标准、格式、版本号联动） | [`agent-docs/changelog.md`](agent-docs/changelog.md) |
| 发版（版本段、版本号同步、tag） | 加载 skill `agent-templates-release`；离线兜底 [`agent-docs/changelog.md`](agent-docs/changelog.md) |
| 写 / 改 `README.md`（板块结构、写作视角、双语） | [`agent-docs/readme.md`](agent-docs/readme.md) |
| 写代码注释 | [`agent-docs/code.md`](agent-docs/code.md) |
| 写 PR 描述 | [`agent-docs/notes.md`](agent-docs/notes.md) |
| 写代码（样式、i18n、代码风格） | [`agent-docs/code.md`](agent-docs/code.md) |
| 定目录结构、组件边界、新文件放哪 | [`agent-docs/structure.md`](agent-docs/structure.md) |
| 提交信息（type / scope / subject / 正文 / 粒度） | [`agent-docs/commit.md`](agent-docs/commit.md) |
| 开新功能前的边界检查、待提交清单、发版前选标题与 squash | [`agent-docs/commit-flow.md`](agent-docs/commit-flow.md) |
| 加 / 查 上游 fork 版本检测（fork 判定、查上游新提交、写进项目的规则） | 加载 skill `agent-templates-fork-pr`；离线兜底 [`agent-docs/upstream-fork.md`](agent-docs/upstream-fork.md) |
| 定 fork 模式（跟随上游 / 自己维护）、向上游提 PR 的 PR 分支流程 | 加载 skill `agent-templates-fork-pr`；离线兜底 [`agent-docs/pr-flow.md`](agent-docs/pr-flow.md) |
| 收尾自查（每次改动 / 提交前 / 按需） | [`agent-docs/checklist.md`](agent-docs/checklist.md) |

> **CHANGELOG 硬标准（写在这里，不必翻页）**：每条必须能回答「使用者手上的版本到这个版本，他**感知到**什么不同」。出现组件/函数/状态管理名、文件路径、源码后缀、请求与缓存策略、重构或依赖升级 = **不合规——格式再对也不合规**。纯内部改动不记入。**上一版用户没见过的行为改动只能记「新增」**——它下面的修复 / 变更只是这个新功能的组成部分，标成修复 / 变更 / 性能 = 不合规。逐条判据、正反例与 30 秒自检见 [`agent-docs/changelog.md`](agent-docs/changelog.md) 的「写作硬标准」。
>
> 索引表中任一文件缺失 = **该节规则整节失效**（不是「少个附件」），按规范缺陷处理：复制模板时 `agent-docs/` 必须整个带走，并跑上游 `tools/sync-check.sh` 核验。

**多会话并行**：改 `CHANGELOG.md` / `README.md` 前必须先读当前内容，只做定位式追加，**严禁整文件覆盖**（会盖掉他人条目）。完整协议见 [`agent-docs/changelog.md`](agent-docs/changelog.md) 的「多会话并行开发」节——**该文件缺失时本句只是残缺提醒，协议本身失效**。

## 6. 提交与发布流程

- **功能完整做完就主动展示提交方案**：任务目标全部达成、验证命令跑通、README / CHANGELOG 已同步、改动可单独描述与回滚时，**不等用户先开口**：待提交文件清单 + `git diff --stat` + **2–3 个候选提交标题**（注明侧重并标出推荐项）。
- **功能未完整就不提提交**：中间态、验证未过、有未完成子项或待用户拍板取舍时，只汇报进度与下一步，不提示提交、也不问「要不要提交」；禁止用「需要提交的话告诉我，我给候选提交标题」被动等待。判定口径见 [`agent-docs/commit.md`](agent-docs/commit.md)「何时展示提交方案」。
- **开新功能前自动提交上一功能**：用户明确说了与上一功能无关的新功能、准备第一次写文件前先看 `git status --short`；上一功能已完整且可提交就**自动 commit**（标题自取，在待提交清单 `.pending-commits.md` 记「未经选标题与审核」），不必提问；同一功能的续改 / 延伸不触发。发版前让用户选发版标题，并复核这些记录、按需 squash。细则见 [`agent-docs/commit-flow.md`](agent-docs/commit-flow.md)。
- **用户选定标题（或自拟并确认）后才 commit**（开新功能前自动提交上一功能除外）；**禁止自动推送**：commit 后停手汇报，不得顺势 push；推送须复述用户本轮原话、展示待推提交（hash + 标题）与目标分支/tag，取得本轮确认后才推；授权一次性，不延续（确认 commit ≠ 授权 push）。
- **版本号只在准备发布时递增**：日常提交不碰 `package.json` 的 `version`；用户说「发版」「打 tag」时加载 skill `agent-templates-release` 执行（版本段、版本号同步、tag；离线兜底见 [`agent-docs/changelog.md`](agent-docs/changelog.md)）；一次发版汇总多个提交后才确认版本号，并把 README 徽章、`messages/*.json` 等辅助位置同步到同一新号。
- **fork 项目先定 fork 模式**：目标是上游 fork（`git remote -v` 有 `upstream` 远端，或 GitHub 上本仓库是 fork）时，**首次提交前**加载 skill `agent-templates-fork-pr` 定「跟随上游 / 自己维护」并写进本文件（判定不出先按跟随）；分支模型、提 PR 与自查见该 skill（离线兜底 [agent-docs/pr-flow.md](agent-docs/pr-flow.md)）。
- **提交前必须跑**：`pnpm build`（或 `pnpm lint`）通过。
- **测试默认不写**：不主动新建测试文件、不为每次改动补测试、不把测试当提交门槛——只有用户明确要求「写测试 / 加单测」时才写。**禁止为「防止某实现被改回去」写测试**锁死内部细节（组件结构、类名、文案字符串），那会让正常改版变红；验证靠 `pnpm build` 通过，不靠断言实现。
- 提交信息的内容标准（各 type 用法、scope、subject 长度、正文与 footer、粒度、正反例）见 [`agent-docs/commit.md`](agent-docs/commit.md)。

## 7. 最终检查清单

三档清单（每次改动完成时 / 提交前 / 按需）见 [`agent-docs/checklist.md`](agent-docs/checklist.md)。每次收尾至少自查三条：样式是否复用而非新造、i18n 是否按「项目是否已国际化」处理、`pnpm build` 是否通过。
