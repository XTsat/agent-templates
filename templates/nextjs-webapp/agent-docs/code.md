# 代码规范

> 本文件是 [`../AGENTS.md`](../AGENTS.md) 的细则页：技术栈与依赖、样式统一规范、国际化规则、代码风格与注释。
> 不在自动注入范围内，需要时用 `read` 打开。

---

## 技术栈与依赖

- **Next.js**：最新稳定版（App Router）
- **React**：19+
- **TypeScript**：严格模式，**禁止** `any`、`@ts-ignore`、`@ts-expect-error`
- **Tailwind CSS**：v4（`@import "tailwindcss"`），**禁止** v3 的 `tailwind.config` 扩展写法
- **组件库**：shadcn/ui 风格（Radix Primitive + `forwardRef` + CVA `variant`/`size` 变体）
- **国际化**：next-intl（`useTranslations('Namespace')` 或 `getTranslations`）
- **动效**：只使用 `tailwindcss-animate` / CSS transition，不引入新的动效库
- **包管理**：pnpm
- **类名合并**：统一使用 `@/lib/utils` 中的 `cn()`，禁止字符串拼接

## 样式统一规范

### 组件使用规则

- **尽量复用** `src/components/ui/` 中的现有组件（Button / Card / Input / Badge / Dialog / Select 等）与既有页面写法，保持整体风格一致
- 若决定**新建基础组件或更改现有组件/页面写法**，必须先向用户询问确认，再动手实现
- 新 UI 组件建在 `src/components/ui/` 下时，风格对齐现有 shadcn/ui 模式（Radix Primitive + `forwardRef` + CVA `variant`/`size` 变体）

### Tailwind 与样式写法

- 类名合并一律使用 `@/lib/utils` 中的 `cn()`，禁止字符串拼接
- 主题色、圆角、字体全部取自 `src/app/globals.css` 中的 `@theme` 变量（`--color-primary`、`--radius` 等），**禁止**硬编码十六进制颜色或魔数圆角
- 颜色语义化：`primary` / `muted` / `destructive` / `border` / `card` 等，按 Tailwind 语义类（`bg-primary`、`text-muted-foreground`、`border-border`）使用

## 国际化（i18n）规则

- **先判断项目是否已做国际化，再决定本规则是否执行**：动手前先检查项目现状——是否存在 `messages/`（或 `locales/`、`i18n/`）语言文件、是否有 `src/app/[locale]/` 这类 locale 路由、`package.json` 里是否有 `next-intl`（或同类库）依赖与对应配置。**项目本身已做多语言** → 下述各条全部强制执行；**项目本身是单语言**（上述痕迹一个都没有）→ 本规则不适用，**不要**为此引入 i18n 依赖、不要新建语言文件、不要加 locale 路由，文案按项目现有语言写即可。判断不清时先问用户，不得自行改造项目语言架构。
- **所有页面的文本都必须双语言**（仅对已做国际化的项目）：任何面向用户的文案（页面标题、按钮、提示、错误信息、占位符等）必须同时提供中文与英文，**禁止**只写单一语言或硬编码文案到组件里
- 文案统一走 next-intl：`useTranslations('Namespace')` 或 `getTranslations`，禁止把中英文写死在组件中
- 新增文案必须**同步**修改两个语言文件，键名保持一致（camelCase），两个文件缺一不可
- 页面/区块文案按命名空间组织（如 `HomePage`、`RankPage`），新功能追加到对应命名空间，不新建碎片命名空间
- 修改语言文件后必须用 `tsc --noEmit` / `pnpm build` 校验 key 类型

## 代码风格

- TypeScript 严格模式，**禁止** `any`、`@ts-ignore`、`@ts-expect-error`
- 函数组件 + Hook，统一单引号、行尾无分号（与现有代码一致），格式化以 ESLint/Prettier 配置为准
- 文件组织遵循现有目录：页面 `src/app/[locale]/...`、业务组件 `src/components/`、工具 `src/lib/`
- **修改涉及多文件时，必须检查并遵循相邻相似文件的既有写法，保持整体一致性**

## 注释规范

- **注释只写 non-obvious reason**：解释「为什么这么做」，而不是「做了什么」（代码本身应自文档化）
- **禁止残留 intermediate attempts**：不保留被注释掉的旧代码、TODO 但未完成的方案、调试输出
- **不按列宽折行**：一句话写在一行，不为 79/88/100 列硬折——Prettier/ESLint 都不重排注释，硬折只会把限定从句切到下一行，读上半句的人容易把前提当结论。软上限 **200 字符**，超过才折，且只折在 `。；，` 之后，不拆术语、不拆引号内的串、不把条件从句与主句分到两行。
  - ❌ 半句换行：`// ... target_id 仍是` + 下一行 `// 真实群号/QQ, 不能当作 group_openid 使用`
  - ✅ 一句一行：`// ... target_id 仍是真实群号/QQ，不能当作 group_openid 使用`
- **多行只按语义拆**：要陈述多个并列事实就拆成多行分点，每行一个完整语义单元；**禁止句子中途断行、由下一行补完**。自查：下一行是否以连接词或补语开头、接着上一行那句话往下说——是就不合格。
- **注释有长度上限**：行注释连续块 ≤ **4 行**；JSDoc 首行一句话摘要、正文（不含 `@param`/`@returns`）≤ **3 行**、整块 ≤ **8 行**。判据「删掉后半段还影响理解这段代码吗」——不影响就删，别用更碎的断行去压缩体积。
- **设计论证不进代码**：上游怎么实现、为什么这么绕的长篇推演，压成一句结论留在代码里，完整论证写进 PR 描述（[`notes.md`](notes.md)）或项目文档；JSDoc 只写用途、参数、返回与调用方必须知道的约束。
