# agent-templates

[![astrbot-plugin](https://img.shields.io/badge/astrbot--plugin-v0.4.18-blue?style=flat-square)](templates/astrbot-plugin/AGENTS.md)
[![nextjs-webapp](https://img.shields.io/badge/nextjs--webapp-v0.4.10-blue?style=flat-square)](templates/nextjs-webapp/AGENTS.md)
[![generic](https://img.shields.io/badge/generic-v0.4.10-blue?style=flat-square)](templates/generic/AGENTS.md)

> 一套**可直接被 AI 编码代理（agent）自动读取并遵循**的项目规范模板仓库。
> 每个模板目录都是**自包含**的：agent 只需读取对应模板的 `AGENTS.md`，即可一次性学会该类项目的全部约定（架构、代码规范、文档维护、提交流程）。

本仓库是**个人开源项目规范收敛中心**，用于消除各项目之间 AGENTS.md 的碎片化与不一致。

---

## 为什么需要这个仓库

有多类项目，各自有独立的 AGENTS.md 规范，但存在规范不一致：

| 项目类型 | 代表仓库 | 现状 |
|---|---|---|
| AstrBot 插件（Python） | `astrbot_plugin_*` | 部分有 AGENTS.md，但 CHANGELOG/README 格式不统一 |
| Web 应用（TypeScript/Next.js） | `LM-Speed-X` | 有完整 AGENTS.md（i18n 双语、changelog 三件套） |
| 其它类型（库 / CLI / 脚本 / 文档站） | — | 无规范，使用 `generic` 通用模板兜底 |

本仓库把每类项目的规范**收敛成一份权威模板**，新项目直接引用对应模板即可，老项目逐步对齐。

---

## 模板选择指南

| 你的新项目是… | 使用模板 | 说明 |
|---|---|---|
| AstrBot 插件（Python，`astrbot_plugin_*`） | [`templates/astrbot-plugin/`](templates/astrbot-plugin/) | 入口只留身份、硬规则与索引，正文按主题外置 `agent-docs/`（18 页）：Star 插件与分层架构、命令组与配置 schema（含分组折叠、`hint` 只留必要信息与 README 配置板块）、metadata（`category` 市场分类、`views` 页面显示名，title 写插件名或短变体、`dependencies` 插件依赖）、WebUI 视图（`views/` + bridge + 沙箱）、视图样式与文案（配色、徽章只标外部服务连接状态、切 tab 防滚动条跳动、标题与 i18n 文案）、日志（只用 `astrbot.api.logger`，存量全仓扫描不豁免）、注释（不按列宽硬折行、docstring 有行数上限）、生图与中文字体（自带字体、缺字体画成方块不报错、优先精简子集字体）、模型调用（取 Provider、text_chat/流式、多模态、失败语义）、LLM 工具（`@filter.llm_tool` 把插件功能交给模型调用，含权限自判）、插件间服务调用（`ctx.service` 的 provide / require / attach，禁止 import 其他插件目录）、CHANGELOG/README（面向用户，含折叠）、提交信息内容标准与展示时机、功能边界与待提交清单、三档检查清单、多会话并行协议、上游 fork 版本检测（更新提醒时顺带问要不要加）、fork 模式（跟随上游 / 自己维护）与 PR 分支流程（向上游提 PR 时本地规范不进 PR）、工作时版本自检并提醒更新 |
| Web 应用（Next.js + TypeScript + Tailwind） | [`templates/nextjs-webapp/`](templates/nextjs-webapp/) | 入口只留身份、硬规则与索引，正文外置 `agent-docs/`（10 页）：App Router 目录与组件边界、Tailwind v4 与 shadcn/ui 样式统一、i18n 双语规则、注释（不按列宽硬折行、JSDoc 有行数上限）、changelog/README（面向用户）、提交信息内容标准与展示时机、功能边界与待提交清单、三档检查清单、多会话并行修改协议、上游 fork 版本检测（更新提醒时顺带问要不要加）、fork 模式（跟随上游 / 自己维护）与 PR 分支流程（向上游提 PR 时本地规范不进 PR）、工作时版本自检并提醒更新 |
| 其它类型（Python/Go/Rust 库、CLI、脚本、文档站等） | [`templates/generic/`](templates/generic/) | 通用兜底模板，同样是「入口 + `agent-docs/` 10 页」结构：技术栈等占位由 agent 进入项目后回填，覆盖目录结构、代码规范（命名/类型/日志/注释/错误/并发/数据，注释不按列宽硬折行且有行数上限）、配置、对外接口、CHANGELOG/README（面向用户）、Conventional Commits 提交信息标准与展示时机、功能边界与待提交清单、三档检查清单、多会话并行修改协议、上游 fork 版本检测（更新提醒时顺带问要不要加）、fork 模式（跟随上游 / 自己维护）与 PR 分支流程（向上游提 PR 时本地规范不进 PR）、工作时版本自检并提醒更新 |

> 判定顺序：项目名含 `astrbot_plugin_` 前缀 → 用 `astrbot-plugin`；Next.js + TypeScript → 用 `nextjs-webapp`；其余类型一律用 `generic`。
> 版本号约定（全模板统一）：**只在准备发布时递增**——日常每个功能/修复各自独立提交、不带版本号变更，一次发版汇总多个提交后合并到指定版本时才确认版本号，避免版本号随提交次数突进。发版时先改**唯一版本源文件**（`astrbot-plugin` → `metadata.yaml`；`nextjs-webapp` → `package.json`；`generic` → `{{ 版本号文件 }}`），再把 README 徽章、正文版本字样、i18n 文案等**辅助位置同步到同一个版本号**（辅助位置不决定版本号，但发版不能落下）。
> 模板版本约定：每个模板另有一个**独立维护的模板版本**，写在该模板 `AGENTS.md` 头部一行（`> **模板版本**：vX.Y.Z（YYYY-MM-DD）`），三个模板各自编号、互不牵扯；改动涉及模板内容时推送前递增，只改本仓库自身文件（根 `README.md` / 根 `AGENTS.md` / `skills/`）不递增。派生项目通过比对自己 `AGENTS.md` 顶部的这一行判断是否需要更新，规则细则见 [`docs/templates-writing.md`](docs/templates-writing.md) 的「模板版本」条。派生项目里的模型也会**自检**这一行：本会话首次写文件或提交前比对上游同名模板，只要上游版本比本文件新（任意 major/minor/patch 更高）时，在回复末尾提醒「更新 AGENTS」，离线静默跳过、不阻塞任务；同一条提醒里还会顺带问一句要不要加上游 fork 版本检测（仅本项目是上游 fork 时）；加上后与版本自检同一时机，每会话自检一次。本 README 标题下的三枚版本徽章是模板版本的**辅助展示位**（不决定版本号）：递增哪个模板的版本，就同步把对应徽章改成新号，首页不得留旧号。

---

## 如何让 agent 自动学习规范

### 方式一：新项目直接引用（推荐）

在新项目仓库里放一个 `AGENTS.md`，内容指向本模板：

```markdown
# AGENTS.md

> 本项目遵循 agent-templates 模板规范。
> 请先阅读并遵守：https://github.com/XTsat/agent-templates/blob/main/templates/<对应模板>/AGENTS.md
> （判定顺序：astrbot-plugin → nextjs-webapp → generic）
> 然后连同 `agent-docs/` 与 `scaffold/` 初始化本项目。
```

agent 打开新项目时，会先读到这份 `AGENTS.md`，再跳转到模板仓库学习完整规范。

### 方式二：直接告诉 agent

在对话中直接指示：

> 去 https://github.com/XTsat/agent-templates 仓库，读取 `templates/astrbot-plugin/AGENTS.md`，并严格遵循其中的全部约定来开发本项目。

### 方式三：复制模板到项目

把 `templates/<类型>/` 下的 `AGENTS.md`、`agent-docs/` 与 `scaffold/` 骨架文件复制到新项目根目录，作为项目自身的规范文件（适合需要离线/独立维护的项目）；`check-anchors.txt` 是模板侧核验清单，**不复制**。

复制后的 `AGENTS.md` 顶部带有来源与更新流程说明，之后在项目里直接说「更新 AGENTS」，agent 就会拉取本仓库最新模板、逐节比对合并（保留项目已回填的内容）并展示 diff 等你确认。

---

## 目录结构

```
agent-templates/
├── README.md                    # 本文件：总索引 + 模板选择指南
├── AGENTS.md                    # 本仓库自身的维护规范（身份 + 硬规则 + 索引，≤ 10 KB）
├── docs/                        # 细则页（不在自动注入范围内，需要时用 read 打开）
│   ├── templates.md             #   模板结构细则（必含章节、为何入口 + 细则）
│   ├── templates-writing.md     #   模板正文编写规范（措辞、示例、版本号与 tag、agent-docs 页结构）
│   ├── git.md                   #   提交信息每个字段该写什么、何时主动展示提交方案、功能边界与待提交清单
│   ├── workflow.md              #   把模板用到新项目、往派生项目复制、根 README 同步
│   └── derived-check.md         #   派生项目巡检：五个判定轴的口径、传播期与退出码
├── tools/
│   ├── check-derived.sh         # 扫描本机派生项目：版本/内容/代码/提交/写法五轴
│   ├── scan-style.py            # 写法轴：hint 是否偏长多段、注释是否折行成块（只查最近新增行）
│   └── sync-check.sh            # 单个派生项目一条命令拿差异（= --project）
├── LICENSE
├── templates/
│   ├── astrbot-plugin/          # AstrBot 插件（Python）
│   │   ├── AGENTS.md            #   入口规范（身份 + 硬规则 + 索引，agent 必读）
│   │   ├── agent-docs/          #   细则页（18 页；名字与项目自己的 docs/ 区分开）
│   │   ├── check-anchors.txt    #   内容/代码核验锚点清单（text|agent-docs|code；不占正文预算）
│   │   └── scaffold/            #   项目骨架文件
│   │       ├── main.py.template
│   │       ├── metadata.yaml.template
│   │       ├── _conf_schema.json.template
│   │       ├── CHANGELOG.md.template
│   │       ├── README.md.template
│   │       ├── README_en.md.template
│   │       ├── requirements.txt.template
│   │       ├── i18n.example     #   .astrbot-plugin/i18n 国际化示例
│   │       └── views/example/   #   WebUI 视图示例（index.html / style.css / app.js）
│   ├── nextjs-webapp/           # Web 应用（Next.js + TS + Tailwind）
│   │   ├── AGENTS.md            #   入口规范（身份 + 硬规则 + 索引，agent 必读）
│   │   ├── agent-docs/          #   细则页（10 页；名字与项目自己的 docs/ 区分开）
│   │   └── scaffold/            #   项目骨架文件
│   │       ├── CHANGELOG.md.template
│   │       ├── README.md.template
│   │       └── i18n.example     #   i18n 语言文件示例（zh-CN / en 成对）
│   └── generic/                 # 通用兜底模板（库 / CLI / 脚本 / 文档站等）
│       ├── AGENTS.md            #   入口规范（身份 + 硬规则 + 索引，agent 必读）
│       ├── agent-docs/          #   细则页（10 页；名字与项目自己的 docs/ 区分开）
│       └── scaffold/            #   项目骨架文件
│           ├── CHANGELOG.md.template
│           └── README.md.template
└── skills/
    ├── astrbot-plugin-hot-reloading-rsync/ # 热重载 AstrBot 插件，rsync 写宿主目录（需宿主写权限）
    │   ├── SKILL.md               #   说明、通过标准与失败处置
    │   └── run.sh                 #   一步执行脚本（跑完同步→重载→验证）
    ├── astrbot-plugin-hot-reloading-exec/ # 同上，经容器内进程写入（宿主无写权限也能用）
    │   ├── SKILL.md               #   说明、通过标准与失败处置
    │   └── run.sh                 #   一步执行脚本（跑完写入→哈希校验→重载→验证）
    ├── astrbot-plugin-readme-cleaner/ # 精简 AstrBot 插件 README（SKILL.md，仅用户主动提出时使用）
    │   └── SKILL.md
    ├── astrbot-plugin-views-preview/ # DSH 设计工作台预览/批阅插件 views（SKILL.md，仅用户主动提出时使用）
    │   └── SKILL.md
    ├── agent-templates-update-agents/ # 把派生项目规范合并到上游最新版（SKILL.md，仅用户主动提出时使用）
    │   └── SKILL.md
    ├── agent-templates-fork-pr/ # fork 模式、向上游提 PR、上游提交检测（SKILL.md，仅用户主动提出时使用）
    │   └── SKILL.md
    └── agent-templates-release/ # 按模板规则发版（CHANGELOG 版本段、版本号同步、tag）
        └── SKILL.md
```

---

## Skills

| Skill | 用途 | 触发方式 |
|---|---|---|
| [`astrbot-plugin-hot-reloading-rsync`](skills/astrbot-plugin-hot-reloading-rsync/SKILL.md) | 热重载 AstrBot 插件：用 rsync 直接写宿主挂载目录（需宿主侧写权限，沙箱环境需一次授权），附一步执行脚本 `run.sh` | **仅用户主动提出时使用**（如「热重载插件」），不自动触发 |
| [`astrbot-plugin-hot-reloading-exec`](skills/astrbot-plugin-hot-reloading-exec/SKILL.md) | 部署 AstrBot 插件并热重载：源码经容器内进程写入挂载目录（不写宿主路径、不用 rsync），宿主侧无写权限时也能用 | **仅用户主动提出时使用**（如「部署插件」「热重载插件」），不自动触发 |
| [`astrbot-plugin-readme-cleaner`](skills/astrbot-plugin-readme-cleaner/SKILL.md) | 精简 AstrBot 插件 README（删原理、留功能，双语同步） | **仅用户主动提出时使用**（如「精简文档」「README 太复杂」），不自动触发 |
| [`astrbot-plugin-views-preview`](skills/astrbot-plugin-views-preview/SKILL.md) | 用 DSH 设计工作台预览/批阅 AstrBot 插件 `views`：本地 mock bridge + `build.py`、文件目录目标、显示与排查 | **仅用户主动提出时使用**（如「预览视图」「批阅 views」），不自动触发 |
| [`agent-templates-update-agents`](skills/agent-templates-update-agents/SKILL.md) | 更新 agent-templates 派生项目的规范（先验「来源」「模板版本」行）：合并上游模板与 `agent-docs/`，保留回填、展示 diff；普通项目不适用 | **仅用户主动提出时使用**（如「更新 AGENTS」「同步模板规范」），不自动触发 |
| [`agent-templates-fork-pr`](skills/agent-templates-fork-pr/SKILL.md) | fork 派生项目定 fork 模式、向上游提 PR 的分支流程，以及「加上游检测」「查上游」 | **仅用户主动提出时使用**（如「提 PR 到上游」「查上游」），不自动触发 |
| [`agent-templates-release`](skills/agent-templates-release/SKILL.md) | 按 agent-templates 模板规则发版：CHANGELOG 版本段与折叠、唯一版本源与辅助版本位置同步、tag 与自检 | **仅用户主动提出时使用**（如「发版」「发布 vX.Y.Z」「打 tag」），不自动触发 |

`skills/` 下的 `SKILL.md` 与运行环境 `dsh-data/skills/` 保持同步。每个 skill 的 `SKILL.md` frontmatter 用 `metadata.version` 标版本（SemVer）；改 skill 时递增，对比不同环境的这个值即可判断是否最新。

---

## 维护本仓库

修改本仓库时，请遵循根目录的 [`AGENTS.md`](AGENTS.md)。
