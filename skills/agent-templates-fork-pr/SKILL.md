---
name: agent-templates-fork-pr
description: '处理 agent-templates 派生项目的 fork 流程：判定跟随上游或自己维护、维护 dev/feat/pr 分支并剥掉本地规范提 PR，以及「加上游检测」「查上游」「同步上游」等上游检测操作。适用于用户要向上游提 PR、定 fork 模式或查上游更新时。'
metadata:
  version: '0.1.0'
---

# 用途

适用于使用 agent-templates 三份模板（`astrbot-plugin` / `nextjs-webapp` / `generic`）的 fork 项目：先定 fork 模式，再按分支模型开发、向上游提 PR，以及加上 / 执行上游提交检测。

**使用约定：仅当用户主动提出「提 PR 到上游」「定 fork 模式」「同步上游」「加上游检测」「查上游」等对应任务时使用本 skill，不得在普通改动流程中自动执行。**

## 一、先定 fork 模式（首次提交前定一次）

判 fork：`git remote -v` 有 `upstream` 远端，或 GitHub API 查仓库 `fork` 为 `true`。**不是 fork 就不问模式**，按自己的主分支流程走，不必套用本页。

| 模式 | 判据（任一为「是」） | 分支模型 | 本地规范 |
|---|---|---|---|
| 跟随上游 | 还会从上游拉更新；改动会提回上游；GitHub 上保持 fork 关系 | `main` 上游镜像 + `dev` 本地 + `pr/<name>` 提 PR | 留 `dev`，不进 PR |
| 自己维护 | 以上都没有：仓库归自己，上游只是起点 | 自己的主分支流程 | 跟仓库一起提交 |

- 判定不出就**先按跟随上游起步**：`main` 只快进、`dev` 承载本地提交，随时可以 `git switch main && git merge dev` 转成自己维护；反过来要把 `main` 上的本地规范提交剥出去得重写历史。
- 定完在项目 `AGENTS.md` 写一行：`- **fork 模式**：跟随上游` 或 `- **fork 模式**：自己维护`。
- 自己维护的项目偶尔向上游提 PR，也按下面的提 PR 流程剥离本地规范，只是没有长期 `dev` 分支。

### 初始化（只有第一次）

```bash
git switch -c dev                       # 本地规范提交落在 dev，不上 main
git add AGENTS.md agent-docs
git commit -m "docs: 加入项目规范"
```

已有旧提交压在 `main` 上（先确认没有要提回上游的功能提交）：

```bash
git log --oneline upstream/<上游主分支>..main   # 应只有本地规范提交
git branch dev && git switch dev               # 本地提交原样留在 dev
git switch main && git reset --hard upstream/<上游主分支>   # main 回到上游镜像
```

## 二、分支模型（跟随上游）

- `main`：**上游镜像**，只允许 `git merge --ff-only upstream/<上游主分支>` 快进；不直接提交、不 merge `dev`、不做 PR 源分支。
- `dev`：**本地长期工作分支** = `main` + 只留本地的提交（`AGENTS.md`、`agent-docs/`、`CHANGELOG.md` 等）。
- `feat/<name>`：功能开发分支，从 `dev` 切，开发时工作区里规范文件在。
- `pr/<name>`：基于 `main` 的干净 PR 分支，只含功能提交。

开发从 `dev` 开分支：

```bash
git switch -c feat/<name> dev
```

提 PR 时基于 `main` 另开分支，剥掉本地规范提交：

```bash
git switch -c pr/<name> main
git cherry-pick dev..feat/<name>        # 或 git rebase --onto main dev feat/<name>
git log --oneline main..pr/<name>       # 只有功能提交
git diff --stat main...pr/<name>        # 不得出现 AGENTS.md / agent-docs/
git push -u origin pr/<name>
```

`git push` 仍按项目 `AGENTS.md` 的规则处理：复述用户本轮原话、展示待推提交（hash + 标题）与目标分支、取得确认后才推；上面的命令不构成授权。

上游有新提交（`main` 只快进，`dev` 叠到最新上游上）：

```bash
git fetch upstream
git switch main && git merge --ff-only upstream/<上游主分支>
git switch dev && git rebase main
```

### 禁止

- 在 `main` 上 merge `dev`，或直接拿 `dev` 当 PR 分支。
- 在 `pr/<name>` 上继续开发（它只用于提 PR）；开发回 `feat/<name>`（基于 `dev`）。
- 把 `AGENTS.md` / `agent-docs/` 带进 PR：`git diff --stat main...pr/<name>` 里出现即打回。

### 提 PR 前自查

- [ ] `git log --oneline main..pr/<name>` 里只有功能提交、没有本地规范提交
- [ ] `git diff --stat main...pr/<name>` 不含 `AGENTS.md`、`agent-docs/`
- [ ] PR 的 base 是上游主分支、head 是 `pr/<name>`，不是 `dev`

## 三、上游提交检测

### 用户说「加上游检测」：写进项目 `AGENTS.md`

必须写清上游 `owner/repo`、对比分支、判定命令、提醒句式、静默条件与「不自动同步」——缺一项下次会话就没法照做。按实际 `git remote -v` 的值照下面追加在 `AGENTS.md` 末尾（新开一节、编号顺延，**不得覆盖既有内容，不得改既有章节号**）：

```markdown
## 上游 fork 版本检测（每会话一次，别打扰）

- 上游：`<owner>/<repo>`（`upstream` 远端），对比分支 `upstream/<branch>`。
- 本会话**首次要写文件或准备提交前**做一次（每会话最多一次）：`git -c http.version=HTTP/1.1 fetch upstream --quiet`（连不上退回 GitHub API `https://api.github.com/repos/<owner>/<repo>/commits?sha=<branch>&per_page=1`），再看 `git log --oneline HEAD..upstream/<branch>` 有没有本地未合并的提交（走 API 时用 `git merge-base --is-ancestor <sha> HEAD` 判）。
- **有更新就在本轮回复末尾提醒**：`上游有 N 个新提交（最新 <日期> <标题>），说「同步上游」可拉取`；无更新或取不到（离线 / 非 2xx）一律静默跳过。**不得自动 merge / rebase / cherry-pick**，也不得因此中断任务。
```

正反例：

```markdown
- ✅ 上游 `KimigaiiWuyi/astrbot_plugin_gscore_adapter`，对比 `upstream/master`；有新提交才提醒，平时静默。
- ❌ 注意关注上游仓库的更新。
```

### 用户说「查上游」：立刻查一次并报

1. `git -c http.version=HTTP/1.1 fetch upstream --quiet`；连不上就退回 GitHub API `curl -fsSL https://api.github.com/repos/<owner>/<repo>/commits?sha=<branch>&per_page=1`。
2. `git log --oneline HEAD..upstream/<branch>` 有输出 = 上游有本地未合并的提交，行数为 N；走 API 时取最新 commit 的 `sha` 跑 `git merge-base --is-ancestor <sha> HEAD`，退出码非 0 = 有更新。
3. 有更新 → 本轮回复末尾一句 `上游有 N 个新提交（最新 <日期> <标题>），说「同步上游」可拉取`；无更新、离线或非 2xx → 静默跳过。
4. 只读：**不得自动 merge / rebase / cherry-pick**，不改 git 历史，也不因此中断任务。

### 用户说「同步上游」

才执行上面「上游有新提交」的 `fetch` + `main` 快进 + `dev` rebase；同步前按项目 `AGENTS.md` 的推送 / 提交规则确认。没得到同步指令就不动上游提交。

### 自动规则（与 skill 的分工）

写进 `AGENTS.md` 的检测与版本自检同一时机：本会话首次要写文件或准备提交前一次、每会话最多一次；有上游新提交才提醒，无更新 / 取不到静默跳过。这条自动规则由 `AGENTS.md` 承载，本 skill 只负责用户主动提出的检测与同步操作。
