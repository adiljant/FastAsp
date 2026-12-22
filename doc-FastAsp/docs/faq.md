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

模型层通过 ADO 连接 ACCESS、MSSQL、MYSQL，也可填自定义连接串（`type: "OTHER"`）。MySQL 需服务器安装对应 ODBC 驱动。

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
- 大小限制 `maxSize / maxFileSize` 是否过小。

## 为什么不做包管理 / 模板引擎高级语法？

经典 ASP 生态已停止维护，框架定位为教学与内部工具，保持轻量、可读、可控。复杂需求建议迁移到现代技术栈。

## 从 FastAsp 迁移到现代框架的路径

1. 在 FastAsp 中理解：路由 → 控制器 → 模型 → 视图的数据流；
2. 掌握 Request 参数校验、Response JSON、分层职责；
3. 选择目标栈：PHP（ThinkPHP / Laravel）、Node.js（Express / Koa / NestJS）或 C#（ASP.NET MVC）；
4. 概念一一对应，语法与生态补齐即可。

## 安全上能直接用于公网吗？

不建议。经典 ASP 运行环境老化，框架只提供基础转义与校验。公网业务请使用现代框架并配合 WAF、HTTPS、权限与审计体系。
