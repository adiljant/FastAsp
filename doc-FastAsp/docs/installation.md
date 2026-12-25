---
sidebar_position: 2
slug: /installation
---

# 安装与部署

## 获取源码

从 GitHub [克隆](https://github.com/adiljant/FastAsp) 或[下载 ZIP 压缩包](https://github.com/adiljant/FastAsp/archive/refs/heads/main.zip)；部署时使用仓库内的 `FastAsp/` 子目录。VS Code 可安装配套的语法高亮与片段扩展，详见[下载与 IDE 扩展](./download)。

## 环境要求

- Windows + IIS（IIS 7 及以上均可）；
- 已在「Windows 功能」中开启 **ASP（Active Server Pages）**；
- IIS 站点 / 应用程序池允许 **JScript** 脚本；
- 站点启用**父路径**（Enable Parent Paths）；
- 全站编码统一 UTF-8；
- 使用仓库自带 `web.config`（美化 URL + 安全拦截）需安装 **IIS URL Rewrite** 模块；未安装时裸入口 URL（`/index.asp/...`）仍可用，详见[路由](./routing#美化-url-重写)。

> 框架不依赖 Request Filtering 模块与 VBArray：安全拦截用 URL Rewrite 实现，上传用字节保真文本读取，兼容精简安装的 IIS。环境差异排查见[调试 · IIS 环境特有错误](./debug#iis-环境特有错误)。

## 部署步骤

1. 将仓库中的 `FastAsp` 目录整体复制到 IIS 站点目录，例如 `C:\inetpub\wwwroot\FastAsp`；
2. 在 IIS 管理器中把该目录设为**应用程序**；
3. 确认站点 ASP 选项：
   - 启用父路径：`True`；
   - 默认编码 / CodePage 为 `65001`（UTF-8）；
4. 给 `public/uploads`、`public/data`、`public/cache`、`public/session`、`public/logs` 目录授予写入权限；
5. 访问入口文件：

| 入口 | 绑定应用 | 说明 |
| --- | --- | --- |
| `index.asp` | 按路径识别（默认 `home`） | 统一单入口 |
| `admin.asp` | `admin` | 后台（演示账号 `admin / 123456`） |
| `api.asp` | `api` | JSON 接口 |
| `captcha.asp` | — | 验证码图片（SVG） |

## 目录一览

```
FastAsp/
├── index.asp / admin.asp / api.asp / captcha.asp   # 入口
├── default.asp                      # 默认文档回退入口
├── deny.asp                         # URL Rewrite 拦截落地页（统一 404）
├── web.config                       # IIS 重写规则 + 安全拦截 + 安全响应头
├── core/                            # 框架核心（一般不修改）
├── extensions/                      # 框架级扩展模块（自动加载）
├── apps/                            # 多应用目录
│   ├── home/
│   ├── admin/
│   └── api/
├── tests/                           # 冒烟 / 压测 / 数据库对比脚本
└── public/
    ├── uploads/                     # 上传目录
    ├── data/                        # 数据库文件
    ├── cache/                       # 文件缓存
    ├── session/                     # 文件型会话
    └── logs/                        # 运行日志
```

## 验证安装

访问 `index.asp`，看到 FastAsp 首页即安装成功；访问 `api.asp/api/Index/index`（或启用重写后的 `/api/Index/index`）应返回 JSON：

```json
{
  "code": 1,
  "msg": "ok",
  "data": { "name": "FastAsp", "version": "1.3.0" }
}
```

## 入口与路由

- **单入口**：页面请求统一进入 `index.asp`，路径格式 `/index.asp/[应用]/控制器/动作/参数`，例如 `index.asp/home/Article/show/3`；`default.asp` 为同内容默认文档回退。
- **多入口**：`admin.asp` 固定绑定 `admin` 应用、`api.asp` 固定绑定 `api` 应用，路径格式 `/admin.asp/控制器/动作`、`/api.asp/控制器/动作`。
- **路由规则**：按应用独立维护在 `apps/<应用名>/route.asp`（精确映射、`:id` 参数化映射、URL 后缀、查询参数键名）；未写 `route.asp` 时回落 `Conf/Config.asp` 内的 `route` 段。

各入口脚本内容、新增自定义入口、路由映射写法详见 [路由 - 入口模式](./routing#入口模式) 与 [路由 - 路由配置文件](./routing#路由配置文件)。

## IIS 美化 URL（可选）

框架支持从 `HTTP_X_REWRITE_URL`、`REQUEST_URI` 或 IIS 404 转发中读取路径。如需去掉入口脚本名，可在 URL 重写模块中配置规则，把 `/home/Article/show/3` 内部转发到入口脚本 `index.asp`（站点根目录 `web.config` 已含现成规则），框架自行从 `REQUEST_URI` 还原段式路径。

完整的 URL Rewrite 规则（`web.config` XML）、IIS 404 转发步骤与 ASPPY 引擎说明，详见 [路由 - 美化 URL 重写](./routing#美化-url-重写)。

## 常见问题排查

### 访问 `/` 是空白，只剩 HTML 注释

入口脚本里 `FastAsp.run({...})` 的对象属性之间**必须用逗号分隔**。漏逗号会导致 JScript 编译失败，`<script runat="server">` 块静默不执行，页面只剩注释和静态文本，看起来像空白。

```js
/* 错误：app 与 entry 之间漏了逗号 */
FastAsp.run({ app: "home" entry: "index" });

/* 正确：属性之间用逗号 */
FastAsp.run({ app: "home", entry: "index" });
```

判断方法：若 `/default.asp`、`/index.html` 能正常出页面，而 `/` 与 `/index.asp` 只剩注释，基本就是 `index.asp` 入口脚本的语法问题，先检查逗号、引号与括号是否配对。

### 根路径不执行入口脚本

- **IIS**：站点「默认文档」列表中需包含 `index.asp`、`default.asp`，否则访问 `/` 不会自动执行入口；
- **ASPPY 参考引擎**：默认依次识别 `default.asp`、`index.asp` 作为前端控制器；根路径 `/` 与美化后缀路径（如 `/index.html`）都会回退到该入口；
- 确认站点物理根目录下确实存在入口 `.asp` 文件，且 `core/Bootstrap.asp` 的 include 相对路径正确。
