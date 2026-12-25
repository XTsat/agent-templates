---
name: agent-templates-release
description: '按 agent-templates 模板规则发版：确认版本号与 SemVer、把 CHANGELOG 的 [Unreleased] 落成版本段（日期、astrbot 折叠）、同步唯一版本源与辅助版本位置、打 tag 并自检。仅适用于 AGENTS.md 带「来源」「模板版本」行的派生项目；适用于用户说「发版」「发布 vX.Y.Z」「打 tag」的场景。'
metadata:
  version: '0.1.0'
---

# 用途

用户说「发版」「发布 vX.Y.Z」「打 tag」「release」时，按项目所用模板（`astrbot-plugin` / `nextjs-webapp` / `generic`）完成一次发版。

**先验适用前提（不满足就停）**：项目 `AGENTS.md` 头部有指向 `agent-templates` 的「来源」行与「模板版本」行。满足才用本 skill；普通项目按自身发版流程走，不对齐本 skill。

**使用约定：仅当用户明确要求发版 / 打 tag 时使用，不得在普通改动流程中自动执行。**

## 第一步：确认模板类型、版本源与版本号

- 模板类型判定：AstrBot 插件 / `astrbot_plugin_*` → `astrbot-plugin`；Next.js + TypeScript → `nextjs-webapp`；其余 → `generic`。
- 唯一版本源（发版才改）：
  - `astrbot-plugin`：`metadata.yaml` 的 `version` 字段（`vX.Y.Z` 格式）。
  - `nextjs-webapp`：`package.json` 的 `version` 字段。
  - `generic`：项目回填的 `{{ 版本号文件 }}` 里的 version 字段（以项目实际为准）。
- 版本号：用户没指定就根据 `[Unreleased]` 内容按 SemVer 给建议并先问确认（新功能 `minor`，修复 / 小改进 `patch`，破坏性变更按 SemVer 升对应档）。**不得擅自递增或改版本号。**

## 第二步：整理 `[Unreleased]`

- 先读当前 `CHANGELOG.md`，保留他人既有记录，只做定位式修改，不整文件覆盖。
- 把描述同一件事的多条合并；删掉发版前已被撤销的条目（不写「已取消」）；每条按项目的写作硬标准（使用者视角、无内部实现细节）。
- 按模板的 CHANGELOG 形态落盘：
  - `astrbot-plugin` / `generic`：分组式（`### 新增` / `### 修复` …，只保留有内容的分类）。
  - `nextjs-webapp`：扁平前缀式（`- 新增：…`、`- 修复：…`）。
  - 若 `CHANGELOG.md` 由页面 / i18n 渲染，按项目规范同步对应数据与文案（如页面的 entries + `messages` 双语）。

## 第三步：落版本段

- 在 `[Unreleased]` 下方新建 `## vX.Y.Z (YYYY-MM-DD)`，日期用当天。
- 把整理好的条目移入新版本段；`[Unreleased]` 保留在顶部（空段保留亦可）。
- `astrbot-plugin` 还要做**老版本折叠**：把掉出最近 5 个的版本段折成各自的 `<details>`（从第 6 个版本段起）；`<summary>` 写「版本号 (日期) — 一句话重点」；带 `⚠️ 破坏性变更`（或含 `### 移除`）的版本永不折叠；折叠区前插一行 `---` + 说明（只加一次）。完整形态照项目 `agent-docs/changelog-format.md`；`nextjs-webapp` / `generic` 不做折叠。

## 第四步：同步版本号（唯一源 + 辅助位置）

- 写唯一版本源（见第一步）。
- 同步**已存在**的辅助版本位置到同一新版本号，不新增重复版本号，不留旧号：
  - `astrbot-plugin`：`main.py` 的 `@register` 版本号、`README.md` / `README_en.md` 徽章与版本文案、`.astrbot-plugin/i18n` 文案。
  - `nextjs-webapp`：README 徽章、页面 / 文档版本字样、`messages/*.json` 版本文案。
  - `generic`：README 徽章、文档版本字样、i18n 文案。
- 发版一致性：唯一版本源 = CHANGELOG 新版本段号 = `git tag vX.Y.Z`，三者必须一致。

## 第五步：验证与收尾

- 验证：按模板要求跑——`astrbot-plugin` `python -c "import main"`（有 ruff 则格式检查）、`nextjs-webapp` `pnpm build`（或 `pnpm lint`）、`generic` 项目的构建 / 类型检查 / 冒烟命令；已有测试跑到全绿，不新增测试。
- 展示改动清单与 diff（版本号、CHANGELOG 版本段、辅助位置）等用户确认；提交、打 tag、推送都按项目 `AGENTS.md` 的规则：用户确认后才执行，**打 tag / 推送必须取得本轮明确确认**，授权一次性，不自动进行。
- 收尾自检：版本源 = 版本段号 = tag；CHANGELOG 无发版前残留、无内部实现细节；折叠状态正确（`astrbot-plugin`）；无旧版本号残留。

## 边界

- 日常提交不要碰版本号与折叠，那是常驻规则，不是本 skill 的触发范围。
- 本 skill 不写测试、不改业务代码。
