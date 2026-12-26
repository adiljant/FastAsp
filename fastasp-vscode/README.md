# FastAsp for VS Code

FastAsp（Classic ASP + JScript 5.8）框架专用的 VS Code 语言扩展：语法高亮 + 代码片段。
无 Node 侧车、无语言服务进程，纯 TextMate 语法包，开箱即用。

## 功能

- **语言关联**：`.asp`、`.asa` 文件识别为 FastAsp 语言。
- **语法高亮**：
  - ASP 外壳：`<%@ %>`、`<%= %>`、`<% %>` 脚本分隔符；
  - 纯脚本 `.asp` 文件（控制器 / 模型 / 路由 / 配置，无 `<%` 包裹）：直接按 JScript 规则高亮；
  - 视图模板 `.asp`：HTML 标签 / 属性 / 内嵌 `<script>` / `<style>` 按 HTML 规则高亮，`<%= %>` / `<% %>` 在正文、属性值（含单双引号）、`<script>` 块内均可识别为 ASP 脚本；`<script runat="server">` 内的代码按 JScript 高亮；
  - JScript 5.8：关键字（`var / function / return / this / new / typeof …`）、注释 `//` 与 `/* */`、单双引号字符串、数值；
  - FastAsp 全局类：`FastAsp`、`FastController`、`FastAuthController`、`FastModel`、`FastDb`、`FastQuery`、`FastCollection`、`FastRequest`、`FastResponse`、`FastRouter`、`FastView`、`FastUploader`、`FastAccess`、`FastPager`、`FastError`、`FastImage`、`Validator`、`Cache`、`Captcha`、`Config`、`Security`、`Json`、`FA_Session`、`FA_Cookie`、`Request`、`Response`、`Server`、`F` 等；
  - 框架助手：`session / cookie / config / input / url / e / isset / empty / is_* / trim / explode / implode / md5 / password_hash / password_verify / captcha_check / U / require` 等；
  - MVC 结构：`XxxController = FastController.extend(...)`、`exports.xxx = ...`、`this.<方法>(...)`。
- **编辑体验**：`{ } ( ) [ ]` 括号自动配对与环绕、注释/括号折叠、`if/for/function/{` 回车自动缩进。
- **代码片段**：输入前缀即可生成控制器 / 模型 / 验证器 / 路由 / 配置 / 公共模块 / 入口 / 视图模板骨架，以及带 CSRF 令牌的表单与 AJAX 请求、动作权限规则。

## 代码片段

| 前缀 | 生成内容 |
| --- | --- |
| `fasp-controller` | 继承 `FastController` 的控制器骨架 |
| `fasp-auth-controller` | 继承 `FastAuthController` 的后台守卫控制器骨架 |
| `fasp-action` | 控制器内单个动作（方法）骨架：取数 + 分配 + 渲染 |
| `fasp-model` | 继承 `FastModel` 的模型骨架（构造函数 + 原型链） |
| `fasp-validate` | 独立验证器骨架（rule / message / scene） |
| `fasp-route` | 应用独立路由文件骨架 |
| `fasp-config` | 应用 `Conf/Config` 配置骨架 |
| `fasp-common` | `Common/` 或 `extensions/` 的 exports 模块骨架 |
| `fasp-entry` | 站点根单入口 `.asp` 骨架 |
| `fasp-view` | 视图模板骨架（裸变量输出 + `e()` 转义 + `U()` 生成链接） |
| `fasp-form` | 带 `<%= Sec.field() %>` 隐藏域的表单骨架（POST 写操作必带 CSRF 令牌） |
| `fasp-ajax` | AJAX 写请求示例（`X-CSRF-Token` 请求头 + JSON 体） |
| `fasp-auth-rules` | 控制器 `authRules` 权限规则映射（"*" 仅登录 / false 放行 / 权限名） |

## 安装与试用

### 方式一：开发模式（推荐本地调试）

1. VS Code 打开本目录 `fastasp-vscode`；
2. 按 `F5` 启动扩展开发宿主；
3. 在新窗口打开任意 FastAsp 项目，`.asp` 文件即按本扩展高亮。

### 方式二：打包为 .vsix

```bash
npm i -g @vscode/vsce
vsce package
```

然后在 VS Code 里「扩展 → 从 VSIX 安装」选择生成的 `.vsix`。

## 与现有 Classic ASP 扩展的冲突处理

本机如已安装 `ilich8086.classic-asp`、`jtjoo.classic-asp-html`，它们也会认领 `.asp`，可能与本扩展互相覆盖高亮。
建议在扩展面板**禁用**这两个旧包，仅保留 FastAsp 扩展；它们的规则面向 VBScript（`If/Then/Dim/Sub`、单引号注释），对 JScript 识别不准确。

## 目录结构

```
fastasp-vscode/
├── package.json                  # 语言 / 语法 / 片段注册
├── language-configuration.json    # 注释、括号、自动配对、分词规则
├── syntaxes/
│   └── fastasp.tmLanguage.json   # TextMate 语法规则
└── snippets/
    └── fastasp.json               # 代码片段
```

## 说明

- 本扩展只做高亮与片段，不做语法诊断；后续如需括号配平、未闭合提示等基础校验，可再叠加诊断提供方。
- 作用域名 `source.fastasp`，可在主题的 token 着色设置里按 `*.asp` 规则微调颜色。
