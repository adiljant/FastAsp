---
sidebar_position: 15
slug: /faq
---

# 常见问题

## FastAsp 和 ASP.NET MVC 是什么关系？

没有关系。FastAsp 跑在**经典 ASP**（JScript 5.8）上，是一个老式 ASP 环境里的 MVC 练习框架；ASP.NET MVC 是 .NET 平台的现代框架。两者只是 MVC 思想相似。

## 为什么用 JScript 而不是 VBScript？

JScript 语法与 JavaScript 同源，老 ASP 开发者学会后向前端、Node.js 迁移更平滑；数组、对象、函数式写法也更灵活。

## 支持哪些数据库？

模型层通过 ADO 连接 ACCESS、SQLITE、MSSQL、MYSQL，也可填自定义连接串（`type: "OTHER"`）。MySQL 需服务器安装对应 ODBC 驱动。

## 模板里能不能用 ES6+ 语法？

不能。IIS 上的 JScript 引擎为 5.8，对应 ECMAScript 3 / 5 早期能力：

- ✅ `var`、函数、原型、数组、对象、正则、`for...in`
- ❌ `let / const`、箭头函数、模板字符串、解构、`Promise`、`JSON` 内置对象（框架自带 `Json` 模块）

## 访问页面提示 500 / 组件未找到？

排查清单：

1. IIS 已开启 **ASP** 功能，允许 JScript；
2. 站点启用**父路径**；
3. 编码为 UTF-8（`CodePage="65001"`）；
4. `public/uploads`、`public/data` 有写入权限；
5. 数据库连接串 / 驱动配置正确；
6. 打开 `debug: true` 查看详细错误位置。

## 上传收不到文件？

- 表单必须加 `enctype="multipart/form-data"`；
- 确认请求头 `Content-Type` 为 `multipart/form-data`；
- 检查 `allowExt` 是否包含对应扩展名；
- 大小限制 `maxSize / maxFileSize` 是否过小；
- 自定义代码不要在框架解析前访问 `Request.Form`（会触发 ASP 0206，导致 BinaryRead 不可用）。

## POST 提交一律返回 403？

写操作 CSRF 中间件拦截：表单缺 `_csrf` 隐藏域（视图里输出 `<%= Sec.field() %>`），或令牌过期 / 会话丢失。纯 Token 鉴权的 API 应用可配 `security: { csrf: false }` 关闭，见 [安全组件](./security)。

## 上传报“缺少 VBArray”？

部分 IIS / JScript 宿主不提供 `VBArray`。框架上传已改用 iso-8859-1 字节保真文本读取，不依赖 VBArray；自行扩展时也不要使用 `new VBArray(...)`，见 [上传类](./upload#字节保真读取iis-兼容)。

## web.config 放上去就 500.19？

多为 IIS 未安装 Request Filtering 模块却配置了 `<requestFiltering>` 节。仓库自带 `web.config` 已改用 URL Rewrite 拦截，不依赖该模块；若仍报错，确认已安装 **URL Rewrite** 模块，见 [调试](./debug#iis-环境特有错误)。

## 会话 Cookie 没有 HttpOnly / SameSite？

框架自身写入的 Cookie（`FA_Cookie` / 文件会话 SID）默认带 `HttpOnly; SameSite=Lax`。但 `session.driver: "native"` 时 IIS 内建会话下发的 `ASPSESSIONID` 由宿主控制，不带这些属性；有要求时切换 `session.driver: "file"`，或在 IIS / 反向代理层统一补属性。

## 为什么不做包管理 / 模板引擎高级语法？

经典 ASP 生态已停止维护，框架定位为教学与内部工具，保持轻量、可读、可控。复杂需求建议迁移到现代技术栈。

## 从 FastAsp 迁移到现代框架的路径

1. 在 FastAsp 中理解：路由 → 控制器 → 模型 → 视图的数据流；
2. 掌握 Request 参数校验、Response JSON、分层职责；
3. 选择目标栈：PHP（ThinkPHP / Laravel）、Node.js（Express / Koa / NestJS）或 C#（ASP.NET MVC）；
4. 概念一一对应，语法与生态补齐即可。

## 安全上能直接用于公网吗？

不建议。经典 ASP 运行环境老化，框架只提供基础转义与校验。公网业务请使用现代框架并配合 WAF、HTTPS、权限与审计体系。

## 概念对照（FastAsp ↔ ThinkPHP）

| 概念 | FastAsp | ThinkPHP |
| --- | --- | --- |
| 入口 | `index.asp` 单入口 | `public/index.php` |
| 应用 | `apps/<app>/` | `app/<应用>/` |
| 控制器 | `Controllers/XxxController.asp` | `app/controller/Xxx.php` |
| 模型 | `Models/XxxModel.asp` | `app/model/Xxx.php` |
| 视图 | `Views/<控制器>/<动作>.asp` | `view/...` |
| 配置 | `Conf/Config.asp` 分组 | `config/` 目录 |
| 请求 | `this.req`（`FastRequest`） | `$request` |
| 响应 | `this.res`（`FastResponse`） | `$response` |
| 数据库 | `FastDb / FastQuery / FastModel` | `Db / 查询构造器 / Model` |
| 验证 | `Validator` | `Validate` |
| 缓存 | `Cache` 文件缓存 | `Cache`（多驱动） |
| 日志 | `Log` | `log` |
| 路由 | `Router` | `Route` |
| 前置钩子 | `beforeAction` | 中间件（前置） |

## 经典 ASP 环境下暂不提供的能力

以下能力是现代框架常见项，但受经典 ASP 宿主限制，FastAsp **未实现**，避免在文档中给出空承诺：

| 能力 | 现状与替代方式 |
| --- | --- |
| 命令行控制台 | ASP 由 IIS 请求驱动，无 CLI 宿主；定时任务用系统计划任务调用 URL 或独立 `.asp` |
| 全局中间件栈 | 内置请求级中间件链（全局限流 → IP 黑白名单 → 写操作 CSRF → 按 IP 限流）+ 控制器 `beforeAction` 前置钩子；无后置 / 管道式中间件 |
| 依赖注入容器 / 门面 | 无容器，模型经 `FastAsp.model(name)` 工厂获取 |
| 数据库迁移工具 | 无迁移命令，表结构变更手工维护 |
| 多语言包机制 | 无语言包；多语言在视图模板内自行处理 |
| ORM 关联预载入 | 支持 `belongsTo / hasOne / hasMany / belongsToMany`（基于已取记录行查询），暂无 `with` 关联预载入 |
| Redis / Memcache 缓存 | 内置文件缓存；Redis/Memcache 需 COM/扩展驱动，宿主未提供，未内置 |
| 图片处理 | 缩略图 / 水印依赖 GDI+ 或 COM 图片组件，宿主未内置；可在控制器调用第三方组件 |
| Markdown 渲染 | 未内置 Markdown 解析器；内容输出前在外部转好 HTML 即可 |
| 连接池 / 异步队列 | 无现代连接池与队列生态；重任务需另起进程或外部服务 |

## 版本说明

| 版本 | 主要内容 |
| --- | --- |
| 1.1.0 | 单入口多应用、查询构造器、分页、日志、Request/Response/上传/验证基础能力 |
| 1.2.0 | ThinkPHP 分组配置、文件缓存、SVG 验证码、请求类型判断、控制器助手、布局覆盖、助手函数、完善文档 |
| 1.3.0 | FastPHP 风格布局/区块/片段、登录守卫、限流、模型关联、数据集 Collection、提示页跳转；安全加固（写操作 CSRF 中间件、口令加盐哈希登录、Cookie HttpOnly/SameSite、上传字节保真、动作黑名单、URL Rewrite 安全拦截）；真机 IIS 冒烟 21/21 与 4200 请求压测通过 |
| 1.3.0（2026-12-27 修复） | 路径越界（mapPath 拒绝 `..` + download 规范化比对）、ACCESS 偏移分页（主键 NOT IN，越界空页）、视图 `viewData`；Ajax 异常 500、`FA_Session.keys`、`X-Rewrite-URL` 默认不采信、路由参数解码、验证码过期、cookie 分组默认、日志真追加无 BOM、随机源统一熵池、JSON 写请求 CSRF 头；冒烟 25/25 |
| 1.3.0（2026-12-27 修复） | 路径越界（mapPath 拒绝 `..` + download 规范化比对）、ACCESS 偏移分页（主键 NOT IN，越界空页）、视图 `viewData`；Ajax 异常 500、`FA_Session.keys`、`X-Rewrite-URL` 默认不采信、路由参数解码、验证码过期、cookie 分组默认、日志真追加无 BOM、随机源统一熵池、JSON 写请求 CSRF 头；冒烟 25/25 |
