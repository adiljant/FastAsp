---
sidebar_position: 3
slug: /download
---

# 获取框架与 IDE 扩展

## 获取框架源码

FastAsp 源码全部托管在 GitHub，可通过 Git 克隆或直接下载压缩包。

### Git 克隆

```bash
git clone https://github.com/adiljant/FastAsp.git
```

### 直接下载

除 GitHub 外链外，文档站 `static/downloads/` 目录下也预置了一份框架源码压缩包，由文档服务器（GitHub Pages 或本地文档服务）直接下发，访问内网、无法连接 GitHub 时也能下载：

<div style={{display:'flex',gap:'12px',flexWrap:'wrap',margin:'12px 0'}}>
  <a className="button button--primary button--lg" href="/FastAsp/downloads/FastAsp.zip" download>下载 FastAsp.zip（本地静态包）</a>
  <a className="button button--secondary button--lg" href="https://github.com/adiljant/FastAsp/archive/refs/heads/main.zip">下载 main 分支压缩包（GitHub）</a>
  <a className="button button--secondary button--lg" href="https://github.com/adiljant/FastAsp/releases">查看 Releases 打包版本</a>
  <a className="button button--secondary button--lg" href="https://github.com/adiljant/FastAsp">浏览 GitHub 仓库</a>
</div>

> 包内顶层为 `FastAsp/` 源码目录（核心 + home / admin / api 示例应用 + `web.config` 重写与安全拦截规则 + `deny.asp` + `tests/` 测试脚本），已排除运行时数据库、缓存、日志、会话与上传文件；本地静态包随 `main` 分支快照更新，正式版本以 [Releases](https://github.com/adiljant/FastAsp/releases) 为准。

### 仓库目录说明

| 目录 | 说明 |
| --- | --- |
| `FastAsp/` | 可部署的框架核心 + home / admin / api 示例应用，部署时复制这一份到站点目录 |
| `doc-FastAsp/` | 本文档站源码（Docusaurus），线上部署不需要 |
| `fastasp-vscode/` | VS Code 语法高亮与代码片段扩展源码 |

> 部署时只需要 `FastAsp/` 子目录；复制到 IIS 站点后按 [安装与部署](./installation) 配置应用程序、父路径与目录写权限。

## VS Code 扩展

仓库附带一个专用的 VS Code 扩展 **FastAsp (Classic ASP + JScript)**，为 `.asp` 文件提供语法高亮和代码片段，无 Node 侧车、不占用语言服务进程。

### 功能

- **语法高亮**：ASP 外壳（`<%@ %>`、`<%= %>`、`<% %>`）、JScript 5.8 关键字、注释、字符串、数值，以及 FastAsp 全局类、框架助手和 MVC 结构；视图模板中的 HTML 标签与属性按 HTML 规则高亮，属性值或 `<script>` 块内的 `<%= %>` 仍按 ASP 脚本着色，`<script runat="server">` 内的代码按 JScript 高亮；纯脚本 `.asp`（控制器 / 模型 / 路由 / 配置）直接按 JScript 高亮；
- **代码片段**：输入前缀即可生成控制器、模型、验证器、路由、配置、公共模块、入口、视图模板骨架，以及带 CSRF 令牌的表单 / AJAX 请求和 `authRules` 权限规则。

### 安装方式

#### 方式一：开发模式试用

1. 在 VS Code 中打开仓库内的 `fastasp-vscode/` 目录；
2. 按 `F5` 启动扩展开发宿主，在新窗口打开 FastAsp 项目即可看到高亮。

#### 方式二：打包为 .vsix 安装

在 `fastasp-vscode/` 目录下执行：

```bash
npm install
npx vsce package
code --install-extension fastasp-0.3.0.vsix
```

扩展源码位置：[`fastasp-vscode/` 目录](https://github.com/adiljant/FastAsp/tree/main/fastasp-vscode)。

### 内置代码片段

| 前缀 | 生成内容 |
| --- | --- |
| `fasp-controller` | 继承 `FastController` 的控制器骨架 |
| `fasp-auth-controller` | 继承 `FastAuthController` 的后台守卫控制器骨架 |
| `fasp-model` | 继承 `FastModel` 的模型骨架（构造函数 + 原型链） |
| `fasp-validate` | 独立验证器骨架（rule / message / scene） |
| `fasp-route` | 应用独立路由文件骨架 |
| `fasp-config` | 应用 `Conf/Config` 配置骨架 |
| `fasp-common` | `Common/` 或 `extensions/` 的 exports 模块骨架 |
| `fasp-entry` | 站点根单入口 `.asp` 骨架 |
| `fasp-view` | 视图模板骨架（裸变量输出 + `e()` 转义 + `U()` 生成链接） |
| `fasp-action` | 控制器内单个动作（取数 + 分配 + 渲染） |
| `fasp-form` | 带 `<%= Sec.field() %>` 隐藏域的表单骨架 |
| `fasp-ajax` | AJAX 写请求示例（`X-CSRF-Token` 请求头 + JSON 体） |
| `fasp-auth-rules` | 控制器 `authRules` 权限规则映射 |

### 与旧 Classic ASP 扩展冲突

如果 VS Code 里已安装 `ilich8086.classic-asp` 或 `jtjoo.classic-asp-html`，它们也会认领 `.asp` 文件，且规则面向 VBScript（`If/Then/Dim/Sub`、单引号注释），对 JScript 识别不准确。建议在扩展面板**禁用这两个旧包**，仅保留 FastAsp 扩展。

## 版本与更新

- 源码以仓库 `main` 分支为准；
- 正式打包版本在 [Releases 页面](https://github.com/adiljant/FastAsp/releases) 提供；
- 框架语法为 ECMAScript 3 兼容，编写代码时不要使用箭头函数、`let` / `const`、模板字符串等现代语法。
