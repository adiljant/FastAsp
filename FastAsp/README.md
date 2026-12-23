# FastAsp

> 跑在经典 ASP（JScript）上的现代化 MVC 框架 —— 为熟悉老 ASP 的开发者平滑过渡 MVC 思想而设计。

FastAsp 参考 [MoAspEnginer](https://github.com/) V3.1.1 的入口、控制器、视图约定，用 **JScript（ECMAScript 3 兼容）** 重写，配置与分层风格对齐 ThinkPHP，补齐现代框架常用能力：单入口多应用、Request/Response 封装、表单验证、上传类、文件缓存、SVG 验证码、安全处理、模型基类、查询构造器与模板视图引擎。

## 适用场景

- 老 ASP 项目维护、内部工具、演示与教学
- 先用熟悉的 JScript 理解 **路由 / 控制器 / 模型 / 视图分离**，再过渡到 PHP / Node / C#

> ⚠️ 经典 ASP 已停止维护，本框架**不建议直接承载公网高并发业务**。安全防护需自行评估。

## 环境要求

- Windows + IIS，已开启 **经典 ASP（Active Server Pages）** 功能
- ASP 脚本语言允许 **JScript**；站点启用父路径（Enable Parent Paths）
- 编码统一 UTF-8（`CodePage="65001"`）

## 目录结构

```
FastAsp/
├── index.asp                 # 单入口（按路径识别应用，默认 home）
├── admin.asp                 # 后台入口（绑定 admin 应用）
├── api.asp                   # API 入口（绑定 api 应用）
├── captcha.asp               # SVG 验证码图片入口
├── core/                     # 框架核心
│   ├── Bootstrap.asp         # 引导装配 + 分组配置 + 路由分发
│   ├── Helpers.asp           # 全局工具函数 F
│   ├── Security.asp          # XSS / SQL 转义 / CSRF Token
│   ├── Session.asp / Cookie.asp
│   ├── Json.asp              # 极简 JSON 编解码
│   ├── Request.asp           # 请求封装（方法 / 类型判断）
│   ├── Response.asp         # 响应封装
│   ├── Router.asp            # 路由解析（后缀剥离 / URL 生成）
│   ├── Controller.asp         # 控制器基类
│   ├── Model.asp             # ADO 封装 + 查询构造器 + 模型基类
│   ├── View.asp              # 模板引擎 + 母版布局
│   ├── Upload.asp            # multipart 上传类
│   ├── Validate.asp          # 表单验证
│   ├── Pager.asp             # 分页助手
│   ├── Cache.asp             # 文件缓存
│   ├── Captcha.asp           # SVG 验证码
│   ├── Functions.asp          # 全局助手函数
│   ├── Log.asp               # 文件日志
│   └── Error.asp             # 异常 / 404 处理
├── apps/                     # 多应用目录
│   ├── home/                 # 前台应用
│   │   ├── Conf/Config.asp
│   │   ├── route.asp         # 独立路由规则（routeMap / :参数 / 后缀）
│   │   ├── Controllers/
│   │   ├── Models/
│   │   ├── Validate/
│   │   ├── Views/
│   │   │   └── layouts/      # 布局母版（默认关闭，显式开启）
│   │   └── Common/Function.asp
│   ├── admin/                # 后台应用
│   └── api/                  # JSON 接口应用
└── public/
    ├── uploads/              # 上传目录
    ├── data/                 # 数据库文件
    ├── cache/                # 文件缓存
    └── logs/                 # 运行日志
```

## 快速开始

1. 将 `FastAsp` 目录置于 IIS 站点目录下，应用程序池启用经典 ASP。
2. 访问入口：
   - `index.asp` —— 前台
   - `admin.asp` —— 后台（演示账号 `admin / 123456`）
   - `api.asp` —— JSON 接口

### 路由示例（单入口）

| URL | 应用 | 控制器 | 动作 |
| --- | --- | --- | --- |
| `index.asp` | home | `IndexController` | `index` |
| `index.asp/home/Article/index` | home | `ArticleController` | `index` |
| `index.asp/home/Article/show/3` | home | `ArticleController` | `show(3)` |
| `index.asp/home/article/detail/4` | home（参数化映射） | `ArticleController` | `show(4)` |
| `index.asp?c=User&a=show&id=3` | 默认应用 | `UserController` | `show(3)` |

### 路由示例（多入口）

| 入口 URL | 应用 | 控制器 | 动作 |
| --- | --- | --- | --- |
| `admin.asp/Index/index.html` | admin | `IndexController` | `index` |
| `api.asp/Index/index.html` | api | `IndexController` | `index` |
| `api.asp/User/show/2.html` | api | `UserController` | `show(2)` |

路由规则按应用独立写在 `apps/<app>/route.asp`（精确映射、`:id` 参数化映射、URL 后缀）；也支持 IIS 重写（`HTTP_X_REWRITE_URL` / 404 转发）后的美化路径。入口脚本、参数化示例与 IIS / ASPPY 重写规则见文档 [路由](https://github.com/adiljant/FastAsp/tree/main/doc-FastAsp/docs/routing.md)。

## 编写一个控制器

```js
IndexController = FastController.extend({
    index: function () {
        this.assign("title", "你好 FastAsp");
        this.display("Index/index");
    },
    show: function (id) {
        var idSafe = Security.intSafe(id);
        this.json({ code: 1, id: idSafe });
    }
});
```

## 核心能力

- **Request**：`get / post / param / int / clean / only / except / cookie / session / server / header / isGet / isPost / isPut / isDelete / isAjax / isJson / ip / file`
- **Response**：`write / json / redirect / setHeader / status / cookie / download / end`；控制器 `success / error` 自动判断 Ajax / JSON
- **路由**：单入口多应用、PATH_INFO / 查询参数 / IIS 重写、URL 后缀剥离、静态映射 `routeMap`、动作参数、URL 生成
- **查询构造器**：`where / whereOr / field / order / group / having / join / limit / page / cache / column / count / sum / avg / max / min / insertGetId / save / destroy`
- **分页**：`FastPager` 页码窗口、上下页、分页 HTML
- **缓存**：文件缓存（TTL），模型查询缓存与控制器片段缓存
- **验证码**：纯 SVG，Session 存码、一次性校验，无第三方组件依赖
- **验证**：独立验证器目录 `Validate/`（规则 / 场景 / 类级消息），规则 `required / email / url / int / number / min / max / length / in / regex / same / mobile / alpha / between`，兼容控制器内联规则
- **上传**：扩展名校验、单文件/总大小限制、随机命名、重名避让、目录自动创建
- **安全**：`htmlEncode / xssClean / stripTags / sqlEscape / sqlSafe / intSafe / CSRF Token`
- **模型**：`find / select / column / count / 聚合 / insert / insertGetId / update / remove / destroy / save`，关联 `belongsTo / hasOne / hasMany / belongsToMany`；`FastCollection` 链式集合（map/filter/where/pluck/chunk/聚合）；ADO 连接 ACCESS / MSSQL / MYSQL / 自定义连接串
- **守卫与限流**：`requireLogin / isLogin / loginUser` 登录守卫；`FastThrottle` 文件缓存固定窗口限流
- **响应**：`success / error / jump` 自动识别 AJAX/JSON，普通请求渲染提示页（可选倒计时跳转）
- **视图**：`<% 逻辑 %>`、`<%= 变量 %>`、`<%= e(变量) %>` 转义输出；布局默认关闭，支持 `layouts/` 母版、区块 `start/stop/section`、片段 `part`、URL 助手 `U()`
- **配置**：ThinkPHP 风格分组（database / route / view / upload / cache / session / cookie / captcha / security），点号助手读写

## 文档

完整使用文档见 [`doc-FastAsp/`](./doc-FastAsp)（Docusaurus 站点）。

## 许可

MIT
