---
sidebar_position: 1
slug: /intro
---

# 介绍

FastAsp 是一个跑在**经典 ASP（JScript）**上的现代化 MVC 框架。它参考 MoAspEnginer V3.1.1 的入口、控制器、视图约定，用 JScript 重写，并补齐现代框架常用能力。

## 设计目标

- 让只会老 ASP / VBScript、暂时啃不动 C# 的开发者，先用熟悉的 JScript 理解 **MVC 分层思想**；
- 控制器、模型、视图分离，请求统一入口分发，告别到处 `xxx.asp?id=` 的散页面；
- 常用功能开箱即用：Request / Response、表单验证、上传类、安全处理、模型基类、模板视图。

## 核心特性

| 分类 | 能力 |
| --- | --- |
| 架构 | 单入口多应用（可选多入口）、控制器/模型/视图分离、ThinkPHP 风格分组配置 |
| 请求 | GET/POST/PUT/DELETE/Ajax/JSON 判断、混合取值、Cookie、Session、Server 变量、请求头、IP、上传文件 |
| 响应 | 文本输出、JSON、跳转、响应头、状态码、Cookie、文件下载；success/error 自动判断请求类型 |
| 路由 | PATH_INFO / 查询参数 / IIS 重写、URL 后缀剥离、动作参数、静态映射、URL 生成 |
| 视图 | `<% 逻辑 %>` 模板编译、转义输出、布局母版、控制器级布局覆盖、URL 助手 |
| 数据库 | ADO 封装 + ThinkPHP 风格查询构造器：where/field/order/limit/page/group/having/join/聚合；模型 CRUD |
| 缓存 | 文件缓存，模型查询缓存与控制器片段缓存，TTL 可控 |
| 分页 | 分页助手 `FastPager`：页码窗口、上下页、分页 HTML |
| 验证 | required / email / url / int / number / min / max / length / in / regex / same / mobile / alpha / between |
| 验证码 | 纯 SVG 验证码（粗体文本渲染、随机倾斜与干扰，清晰可读），Session 存码、一次性校验，无第三方组件依赖 |
| 上传 | multipart 字节保真解析（兼容无 VBArray 的 IIS）、扩展名校验、大小限制、随机命名、重名避让、目录自动创建 |
| 安全 | HTML 转义、XSS 清洗、SQL 转义、整型安全转换、写操作 CSRF 中间件、口令加盐哈希、动作黑名单、IP 黑白名单、可信代理、固定窗口限流、Cookie HttpOnly/SameSite |

## 适用场景

- 老 ASP 项目维护、内部工具、演示系统、教学示例；
- 作为过渡：先用 FastAsp 理解 MVC，再迁移到 PHP / Node.js / ASP.NET。

## 明确局限

:::warning 请注意

经典 ASP（JScript 5.8）早已停止维护，FastAsp **不建议直接承载公网高并发或强安全要求的业务**：

- 解释执行性能有限，无现代连接池、无包管理生态；
- 框架内置的安全措施是基础防护，生产环境仍需自行加固（输入校验、权限、加密、部署加固等）；
- 语法为 ECMAScript 3 兼容，**不支持**箭头函数、`let` / `const`、模板字符串等现代语法。

:::
