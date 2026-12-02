# 最终检查清单

> 本文件是 [`../AGENTS.md`](../AGENTS.md) 的细则页：三档检查清单——每次改动完成时、提交前、按需（改动涉及该区域时）。
> 不在自动注入范围内，需要时用 `read` 打开。

---

## 每次改动完成时（写完代码就查）

- [ ] 样式：优先复用现有 ui 组件与相邻页面写法；新建/更改组件或页面写法前已询问用户（见 [`code.md`](code.md)）
- [ ] i18n：项目做多语言时，页面文案双语言、两个语言文件同步新增 key、无硬编码文案；单语言时未引入 i18n 依赖、未新建语言文件或 locale 路由
- [ ] 注释：只写 non-obvious reason，无残留中间状态、无被注释掉的旧代码
- [ ] README：涉及用户可见变更时已同步（多语言项目需同步两文件），且面向用户书写
- [ ] 构建：`pnpm build` 通过

## 提交前（只在 commit 前查一次，不提交就不用过）

- [ ] CHANGELOG：`[Unreleased]` 已同步且**只写相对上一版的变化**，同一变化合并为一条，条目面向用户，保留他人既有记录
- [ ] 提交信息：Conventional Commits + 内容标准——type 按「用户得到什么」选、scope 一个页面/模块词或无、subject ≤ 28 汉字只讲一件事、正文只在 diff 看不出来时才写、空话已删（见 [`commit.md`](commit.md)）
- [ ] 提交粒度：一个提交只做一件事，文档与代码同提交，i18n 两语言文件的同一 key 同提交，无半成品 / 中间态
- [ ] 提交前展示：已给出文件清单、`git diff --stat`、2–3 个候选标题，并取得本轮明确确认
- [ ] 推送：未在本轮取得 push 授权不得推送，commit 后即停手汇报

## 按需检查（只在改动涉及该区域时）

- [ ] 发版 → 只改 `package.json` 的 `version`（与 CHANGELOG 版本段、tag 一致），并同步 README 徽章、正文版本字样、`messages/*.json` 版本文案
- [ ] 新建项目 → 未自行创建 `LICENSE`、README 无许可证章节
- [ ] 改了目录或组件组织 → 页面仍落 `src/app/[locale]/`、业务组件落 `src/components/`、工具落 `src/lib/`（见 [`structure.md`](structure.md)）
