# 目录结构与架构

> 本文件是 [`../AGENTS.md`](../AGENTS.md) 的细则页：标准目录树与组件边界约定。
> 不在自动注入范围内，需要时用 `read` 打开。

---

## 标准目录结构

```
project-root/
├── src/
│   ├── app/
│   │   ├── [locale]/           # 国际化路由
│   │   │   ├── page.tsx
│   │   │   ├── layout.tsx
│   │   │   └── ...
│   │   ├── globals.css         # Tailwind 主题变量（@theme）
│   │   └── ...
│   ├── components/
│   │   ├── ui/                 # 基础 UI 组件（shadcn/ui 风格）
│   │   │   ├── Button.tsx
│   │   │   ├── Card.tsx
│   │   │   └── ...
│   │   └── ...                 # 业务组件
│   ├── lib/
│   │   ├── utils.ts            # cn() 工具函数
│   │   └── ...
│   └── ...
├── messages/                   # 国际化语言文件
│   ├── en.json
│   └── zh-CN.json
├── public/
│   └── ...
├── package.json
├── tsconfig.json
├── next.config.ts
├── tailwind.config.ts          # 仅 Tailwind v3 兼容；v4 用 globals.css 的 @theme
├── agent-docs/                 # 模板细则页（随模板复制而来，不是项目文档）
├── docs/                       # 项目自己的额外文档（若有；与 agent-docs 是两回事）
├── CHANGELOG.md
├── README.md                   # 中文 README（权威版本）
└── README_en.md                # 英文 README（可选，有则必须与中文版同步）
```

新增文件先判断归属目录，页面落 `src/app/[locale]/...`、业务组件落 `src/components/`、工具落 `src/lib/`，并**遵循相邻相似文件的既有写法**。

## 组件边界

| 类型 | 约定 |
|------|------|
| 服务端组件 | 默认，纯展示组件不加 `'use client'` |
| 客户端组件 | 交互组件以 `'use client'` 开头，包含状态/事件/副作用 |
| 页面组件 | 默认导出 `export default function Page()` |
| 其它组件 | 命名导出 `export const X = ...` |
