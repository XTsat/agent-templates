---
name: astrbot-plugin-views-preview
description: '用 DSH 设计工作台预览/批阅 AstrBot 插件的 views 视图：用本地 mock bridge 与生成脚本在设计台看效果，避开 localhost 与直开源页的坑。适用于用户要「预览视图」「批阅 views」的场景。'
metadata:
  version: '0.1.0'
---

# 用途

在 AstrBot 插件仓库（`astrbot_plugin_*`）用 DSH 右侧「设计工作台」预览、批阅 `views/<name>` 插件视图。**不改 `views/<name>` 源码来适配预览**：预览副本和工具另放本机的 `design/preview/`，**整个目录不进版本库**（根 `.gitignore` 排除 `/design/preview/`）。

**使用约定：仅当用户主动提出（如「预览视图」「批阅 views」「看下页面效果」）时才使用本 skill，不得在普通改动流程中自动执行。**

## 先知道的三件事

- `views/<name>/index.html` 依赖 AstrBot Dashboard 注入的 `window.AstrBotPluginView`（别名 `AstrBotPluginPage`）bridge 和插件后端 API；直接打开只会显示「请从 AstrBot 插件详情页打开」。
- DSH 跑在服务器、浏览器在别的设备时：设计工作台「开发服务器（localhost:端口）」的 iframe 指向 127.0.0.1，远端浏览器访问不到（显示「这里看不到预览」）。**只用本地 HTML 文件目标**——服务端会打包成 srcdoc 交给浏览器。
- 设计工作台只把目录顶层 `*.html` 认作「屏」。一屏走「单看」最大最清楚，多屏并排会被缩得很小、字会糊。用视图自己的导航切页即可，通常只生成一屏 `index.html`。

## 搭一套 `design/preview/`（每台机器 / 工作区一次，不入库）

先读 `views/<name>` 的源码，列出用到的 bridge 方法与后端 endpoint，再写 mock 与构建脚本。

- `mock-bridge.js`：用内存模拟数据顶替真实 bridge + 后端接口，实现视图用到的 `window.AstrBotPluginView` 方法（`ready` / `getContext` / `getLocale` / `getI18n` / `t` / `onContext` / `apiGet` / `apiPost` / `upload` / `download` / `subscribeSSE` / `unsubscribeSSE`）和每个接口的返回；交互（启停、保存、队列…）全部走内存，刷新即恢复初始数据。模拟数据要覆盖正常、空、断连等分支。
- `build.py`：把 `views/<name>` 复制到 `design/preview/`，并在 `<head>` 注入 `mock-bridge.js`；**不改源文件**。`--watch` 时看 `views/<name>` 与 `mock-bridge.js` 的 mtime / 大小，变了自动重建。**`--watch` 必须带空闲时限**：支持 `--watch [MINUTES]`，默认闲置例如 30 分钟**无改动**才打印提示并自动退出，期间有改动就继续监听并重新计时（不要用无限循环常驻后台，也不要按启动起的硬时限）。写 `design.json` 的 `screens` 列表。
- 预览专用状态变体（`state: disconnected | empty | ...`、`theme: dark`、`locale: en-US`）只在生成的副本里注入，别改源码。
- **消除 `backdrop-filter` 发糊**：设计台把整页 `transform: scale()` 缩小时，带 `backdrop-filter` 的元素被 Chrome 单独栅格化，文字会糊。在生成的副本里注入覆盖样式，把用到的类（`.card` 等）的 `backdrop-filter` 设 `none !important`；**新加毛玻璃类名要同步进这段覆盖样式**。真实视图不动。
- `.gitignore`：在**根** `.gitignore` 排除整个 `/design/preview/`——工具脚本、生成物、`refs/` 截图全部只做本机预览用，都不进版本库（不要只忽略其中一部分）。
- 目录里放 `README.md` 写清用法和坑。
- 同机调试可选 `serve.py`（`http://127.0.0.1:端口`，支持 `?page=...&state=...`）；**服务器上的 DSH 用不到**，文档要写明。

## 启动与日常循环

1. 启动自动重建：`python3 design/preview/build.py --watch`（默认闲置 30 分钟无改动自动退出，期间有改动会继续监听并重新计时；需要更久用 `--watch MINUTES`；一次性生成用不带 `--watch` 的命令）。闲置退出后还在改 views 就重新跑一次；不要起没有时限的后台监听。
2. 设计台打开**目录**的绝对路径：`preview_page(target="<仓库绝对路径>/design/preview", kind="web", size="1440x900")`。
   不要传 `http://127.0.0.1:端口/preview/` 这类 localhost 地址，不要传 `views/<name>/index.html`（没有 mock bridge）。
3. 改 `views/<name>/*`（唯一真相）→ `--watch` 约 1 秒后重建 → 设计台检测目录变化自动重新打包刷新（没刷就重新调 `preview_page`）；闲置超时退出后，继续改就重跑一次。
4. **设计台里「改字 / 调样式」保存的是 `design/preview` 的副本，不是源码修改**：下次 rebuild 会被覆盖。要改就改 `views/<name>`（或把改好的值搬回去）。
5. 看最清楚：右下角缩放百分比 →「实际大小」(100%)，或拖宽右栏 / 面板全屏。

## 自校验

`look_design` / `check_design` 需要服务器上配无头 Chromium（设计台「更多 → 无头浏览器」填路径；`/tmp` 下的路径可能随重启消失），没配会报找不到 Chrome。没有无头浏览器时，按远程链路自查：用设计台库的 `bundle()` 打包 `design/preview/index.html` → 放进 `sandbox="allow-scripts allow-forms"` 的 srcdoc iframe → 检查无 console 报错、数据与交互正常（Playwright）。

## 排查

- 显示「这里看不到预览」→ 用了 localhost dev server 目标，改文件目录目标。
- 显示「请从 AstrBot 插件详情页打开」→ 打开了 `views/<name>/index.html`（没注入 mock bridge）。
- 改完没变化 → watch 没在跑（含闲置超时自动退出）或还没重建完（等 1–2 秒 / 重调 `preview_page`）；需要时重跑 `build.py --watch`。
- 文字发糊 → 用缩放看带 `backdrop-filter` 的元素（100% 看，或把该类的覆盖样式补上）。
- 设计台的回调状态（session → target）在 `~/.dsh/cache/dsh-design-studio.json`，排查时可看。
- mock 数据不连真实后端；整个 `design/preview/`（工具、生成物、`refs/` 截图）都不提交。
