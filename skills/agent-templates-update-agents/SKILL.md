---
name: agent-templates-update-agents
description: '把 agent-templates 派生项目（AGENTS.md 头部有「来源」「模板版本」行，或带 agent-docs/）合并到上游最新模板：拉上游、跑 sync-check、逐节合并保留回填、展示 diff。仅适用于这类派生项目；普通项目说「更新 AGENTS」是按代码与文档的实际漂移改，不要用本 skill。'
metadata:
  version: '0.1.0'
---

# 用途

把**使用 agent-templates 模板的派生项目**的 `AGENTS.md` 与 `agent-docs/` 合并到 [agent-templates](https://github.com/XTsat/agent-templates) 最新版。**保留项目回填内容，禁止整文件覆盖。**

**先验适用前提（不满足就停）**：项目 `AGENTS.md` 头部有指向 `agent-templates` 的「来源」行与「模板版本」行，或项目内有 `agent-docs/` 目录。

- 满足 → 按下面流程与上游对齐。
- 不满足（普通项目）→ 「更新 AGENTS」意为**按项目实际**（当前代码结构、命令、约定与文档的漂移）改写 `AGENTS.md`；**不要**去对齐 agent-templates 上游，直接说明本 skill 不适用。

**使用约定：仅当用户主动提出「更新 AGENTS」「同步模板规范」等、且确认本项目是派生项目时才使用；不得在普通改动流程中自动执行。**

## 执行流程

1. **确认派生身份、模板类型与本地现状**：先验证上面的适用前提；读本项目 `AGENTS.md` 头部（来源、模板版本）与回填内容。类型判定：AstrBot 插件 / `astrbot_plugin_*` → `astrbot-plugin`；Next.js + TypeScript → `nextjs-webapp`；其余 → `generic`。记下必须保留的项目回填（插件名、显示名、命令前缀、目录结构、技术栈、项目特有约定等）。
2. **取上游最新版**：拉取 `https://github.com/XTsat/agent-templates` 的 `templates/<类型>/AGENTS.md`；优先 `git clone` / `git fetch` 上游仓库到临时目录，取不到再逐文件 `curl`。同时取整个 `agent-docs/` 与 `check-anchors.txt`（只读参考，不复制进项目）。不要拿旧缓存当最新。
3. **跑核验拿缺失清单**：执行 `bash <上游仓库>/tools/sync-check.sh <本项目路径>`，并对照同目录 `check-anchors.txt`。注意**版本号一致 ≠ 正文齐全**：按锚点逐项确认 `AGENTS.md` 的固定短语与 `agent-docs/` 文件都在。
4. **逐节比对合并**：
   - `AGENTS.md`：上游与本地逐节 diff，有变化才改；合并新增 / 修改的规则，保留本地回填与项目特有约定，**禁止把已填内容改回 `{{ 占位 }}`**。
   - `agent-docs/`：**整个目录带走**——缺页 = 那一类规则静默失效；逐页比对合并，索引表随页增删同步更新，不覆盖项目自己的 `docs/`。
   - 只做定位式修改（合并到原文件对应小节），**禁止整文件覆盖**（会冲掉回填内容与其他会话的改动）。
5. **更新版本行**：把 `AGENTS.md` 头部的 `**模板版本**：vX.Y.Z（YYYY-MM-DD）` 改为合并到的上游版本，日期取上游版本行的日期。
6. **展示 diff 与改动清单等确认**：先在临时副本算出合并结果（或先不落盘），把 diff 与「新增 / 修改 / 保留了哪些回填、更新到哪个版本」给用户看；**用户确认后才定稿落盘**。
7. **收尾**：确认后重跑一次锚点核验 / `sync-check.sh`，不改业务代码、不写测试；提交按项目 `AGENTS.md` 的提交规则来（展示提交方案、用户选定标题才 commit、不自动 push）。

## 边界

- 本 skill 只做「更新 AGENTS」**且仅限 agent-templates 派生项目**；普通项目的 AGENTS 更新按项目实际来，不对齐上游。
- 版本自检、上游新提交提醒仍按项目 `AGENTS.md` 里的自动规则执行。
- 上游版本没有比本地新时：如实说明现状，不凭空递增模板版本号。
- 只改规范相关文件（`AGENTS.md`、`agent-docs/` 及必要的项目回填）。
