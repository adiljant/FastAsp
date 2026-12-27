---
sidebar_position: 3
slug: /structure
---

# 目录结构与生命周期

## 核心目录 `core/`

| 文件 | 职责 |
| --- | --- |
| `Bootstrap.asp` | 引导装配：加载核心库、读取配置、连接数据库、解析路由、分发控制器动作 |
| `Helpers.asp` | 全局工具函数 `F`：字符串、类型、路径、FSO、随机数、日期、大小换算 |
| `Security.asp` | 安全组件：HTML 转义、XSS 清洗、SQL 转义、CSRF Token |
| `Session.asp` | Session 薄封装 `FA_Session(key[, value])` |
| `Cookie.asp` | Cookie 薄封装 `FA_Cookie(name[, value, opts])` |
| `Json.asp` | 极简 JSON 编解码（JScript 5.8 无内置 JSON） |
| `Request.asp` | 请求封装 `FastRequest` |
| `Response.asp` | 响应封装 `FastResponse` |
| `Router.asp` | 路由解析与 URL 生成 |
| `Controller.asp` | 控制器基类 `FastController`、登录守卫基类 `FastAuthController` 与 `extend` 继承助手 |
| `Model.asp` | ADO 封装 `FastDb`、查询构造器 `FastQuery`、模型基类 `FastModel` |
| `View.asp` | 模板引擎：编译 `.asp` 模板、注入数据、套母版 |
| `Upload.asp` | multipart 上传解析与保存 |
| `Validate.asp` | 表单验证类 `Validator`（含 csrf / captcha 规则） |
| `Access.asp` | 权限控制组件 `FastAccess`：登录态、用户组、权限规则、CSRF 令牌、IP 限制 |
| `Pager.asp` | 分页助手 `FastPager` |
| `Log.asp` | 文件日志 `Log` |
| `Cache.asp` | 文件缓存 `Cache` |
| `Date.asp` | 日期扩展类 `FastDate`：解析、格式化、偏移、差值、判断 |
| `File.asp` | 文件系统类 `FastFile`：读写、目录、大小与路径信息 |
| `Str.asp` | 字符串类 `FastStr`：裁剪、截取、查找、拆分、截断、填充 |
| `Arr.asp` | 数组类 `FastArr`：键名、去重、合并、切片、取列、过滤、扁平化 |
| `Captcha.asp` | SVG 验证码 `Captcha`（粗体文本渲染，清晰可读） |
| `Hash.asp` | 摘要与口令哈希 `Hash`：MD5、加盐口令哈希 / 恒定时间校验 |
| `Throttle.asp` | 固定窗口限流器 `FastThrottle`（基于缓存计数） |
| `Collection.asp` | 数据集 `FastCollection`：链式集合操作 |
| `Functions.asp` | 全局常用助手函数 |
| `Error.asp` | 统一异常页与 404 处理 |

框架级页面模板位于 `core/tpl/`（不随应用视图目录变化，由视图引擎直接渲染）：

| 文件 | 说明 |
| --- | --- |
| `core/tpl/jump.tpl` | 统一提示 / 跳转页（`success()` / `error()` / `jump()` 页面模式输出），自带样式、倒计时跳转与返回入口 |

## 应用目录 `apps/<app>/`

```
FastAsp/
├── extensions/            # 框架级扩展模块（自动加载，跨应用复用）
│   └── demo.asp
├── apps/
│   ├── config/            # 跨应用公共配置（数据库 / 验证码 / 日志等）
│   │   └── common.asp
│   └── home/
│       ├── Conf/Config.asp    # 应用配置（覆盖公共配置，只写差异项）
│       ├── Controllers/        # 控制器
│       ├── Models/             # 模型（自动加载，注册到 FastAsp.models）
│       ├── Validate/           # 独立验证器（自动加载，注册到 FastAsp.validators）
│       ├── Views/              # 模板视图 + 母版
│       └── Common/             # 应用公共模块（目录下所有 .asp 自动加载）
│           └── Function.asp
```

配置分四级合并，优先级由低到高：`core/Bootstrap.asp` 默认值 < `apps/config/common.asp` 公共配置 < `apps/<app>/Conf/Config.asp` 应用配置 < 入口 `FastAsp.run(options)`。详见 [配置](./configuration)。

模块加载顺序：先加载框架 `extensions/`，再加载当前应用 `Common/`；两者都通过 `exports` 导出，可在控制器 / 模型 / 验证器中 `require("模块名")` 取用，详见 [扩展开发](./extend)。

## 请求生命周期

```
浏览器请求
   │
   ▼
入口 .asp（index.asp / admin.asp / api.asp）
   │  include core/Bootstrap.asp
   ▼
FastAsp.run(options)
   │
   ├─ 读取公共配置 apps/config/common.asp
   ├─ 读取应用配置 apps/<app>/Conf/Config.asp
   ├─ 读取应用路由 apps/<app>/route.asp
   ├─ 装配 Request / Response / Router / View / Uploader
   ├─ multipart 请求自动解析上传
   ├─ 配置可用时建立数据库连接
   ├─ 自动加载 Models
   ├─ 自动加载 extensions/ 框架扩展模块
   ├─ 自动加载当前应用 Common/ 公共模块
   ▼
Router.resolve()  解析 应用 / 控制器 / 动作 / 参数
   ▼
中间件链（动作执行前）
   ├─ 全局限流（throttle.enabled，超限 429）
   ├─ Access IP 黑白名单（access.enabled）
   ├─ 写操作 CSRF（POST/PUT/PATCH/DELETE，失败 403）
   └─ 按 IP 限流（throttle.enabled，超限 429）
   ▼
加载 Controllers/<Name>Controller.asp，实例化控制器
   │  （动作名命中基类黑名单 → 404）
   ├─ ctrl.beforeAction()
   ▼
ctrl.<动作>(...路由参数)
   │
   ├─ 读取 Model 数据 → assign 到 View
   ├─ display() 渲染模板（可套母版）→ Response 输出
   └─ 异常统一交给 FastError 处理
   ▼
关闭数据库连接，请求结束
```

## 全局对象速览

| 全局 | 说明 |
| --- | --- |
| `FastAsp` | 框架容器：`config / request / response / router / view / uploader / db / models / validators / modules / version` |
| `require(name)` | 按名加载模块（先 `extensions/` 后应用 `Common/`，结果缓存） |
| `F` | 工具函数集 |
| `Security` | 安全组件 |
| `Json` | JSON 编解码 |
| `FA_Session` | Session 读写函数 |
| `FA_Cookie` | Cookie 读写函数 |
| `FastController` | 控制器基类 |
| `FastAuthController` | 登录守卫基类（Session 键 + 免登录白名单） |
| `FastAccess` | 权限组件（登录态 / 用户组 / 权限规则 / CSRF 令牌 / IP 限制），启用后挂 `FastAsp.access` |
| `FastModel` / `FastDb` / `FastQuery` | 模型基类 / 数据库封装 / 查询构造器 |
| `FastCollection` | 数据集链式集合 |
| `FastPager` | 分页助手 |
| `FastThrottle` | 固定窗口限流器 |
| `Hash` | MD5 摘要与加盐口令哈希 |
| `Validator` | 验证类 |
| `Cache` | 文件缓存助手 |
| `Captcha` | 验证码助手 |
| `Config` | 全局配置读写助手 |
| `Log` | 日志助手 |
