---
sidebar_position: 12
slug: /extend
---

# 自定义函数与扩展模块

FastAsp 的业务代码可放在三处：**应用公共函数 `Common/`**、**框架扩展 `extensions/`**、**控制器 / 模型 / 验证器**。框架提供统一的模块加载器（`require`），自定义函数与服务都按模块组织，依赖由框架自动注入。

## 目录约定

```
FastAsp/
├── extensions/                 # 框架级扩展模块，启动时自动加载
│   └── demo.asp
└── apps/<app>/
    └── Common/                 # 应用级公共模块，启动时自动加载
        └── Function.asp
```

- `extensions/`：跨应用复用的服务、工具函数；
- `apps/<app>/Common/`：当前应用专用的公共函数与小服务；
- 两个目录下的**所有 `.asp` 文件都会被自动加载**，无需手工注册。

## 模块导出约定

每个模块文件通过 `exports` 对象暴露函数或服务；模块内可直接使用框架注入的核心对象，无需自行声明。

```js
/* apps/home/Common/Function.asp */

exports.greet = function (name) {
    return "你好，" + Security.htmlEncode(name);
};

exports.demoTitle = function () {
    return "FastAsp · " + F.now();
};
```

## 在控制器中使用模块

### 方式一：`require("模块名")` 按需取用

模块名即文件名（不含 `.asp`）。先查 `extensions/`，再查当前应用 `Common/`，结果会缓存到 `FastAsp.modules`：

```js
IndexController = FastController.extend({
    index: function () {
        var fn = require("Function");
        this.assign("hello", fn.greet("阿地江"));
        this.assign("title", fn.demoTitle());
        this.display("Index/index");
    }
});
```

### 方式二：直接读 `FastAsp.modules`

自动加载后，模块已挂在 `FastAsp.modules` 上，等价于 `require`：

```js
var greet = FastAsp.modules.Function.greet;
```

### 在模型 / 验证器中使用

模型、验证器同样可通过 `require` 取模块：

```js
/* Models/UserModel.asp */
function UserModel() {
    FastModel.call(this);
    this.db = FastAsp.db;
    this.table = "users";
}
UserModel.prototype = new FastModel();

UserModel.prototype.welcome = function (name) {
    return require("Function").greet(name);
};

FastAsp.models.User = UserModel;
```

## 框架级扩展模块

`extensions/` 下的模块在所有应用中可用，适合放通用服务。示例 `extensions/demo.asp`：

```js
exports.greet = function (name) {
    return "你好，" + Security.htmlEncode(name) + "（来自扩展模块）";
};

exports.currentApp = function () {
    return FastAsp.config.app;
};
```

控制器调用：

```js
var demo = require("demo");
demo.greet("阿地江");      // 你好，阿地江（来自扩展模块）
demo.currentApp();        // "home"
```

## 模块可用依赖（框架注入）

模块函数运行时，下列对象按名注入，可直接引用：

| 依赖 | 说明 |
| --- | --- |
| `FastAsp` | 框架容器：`config / request / response / router / view / db / model() / modules` |
| `F` | 工具函数集（字符串、类型、路径、FSO、日期、随机数等） |
| `Security` | HTML 转义、XSS 清洗、SQL 转义、CSRF |
| `Hash` | MD5 摘要与加盐口令哈希 |
| `Json` | JSON 编解码 |
| `Cache` | 文件 / 内存缓存读写 |
| `Log` | 文件日志 |
| `FA_Session` / `FA_Cookie` | Session / Cookie 读写 |
| `Captcha` | 验证码校验 |
| `FastModel / FastDb / FastQuery / FastCollection` | 模型与查询构造器、数据集 |
| `FastAccess` | 权限组件 |
| `FastThrottle` | 限流器 |
| `FastDate / FastFile / FastStr / FastArr` | 日期 / 文件 / 字符串 / 数组扩展类 |
| `Config` | 配置读写助手 |

## 自定义控制器基类

除了内置的 `FastController` 与 `FastAuthController`，项目可再封装自己的基类，统一公共行为（布局、面包屑、公共赋值、权限等）：

```js
/* apps/admin/Controllers/AdminBaseController.asp（示例约定，可按需放置） */
function AdminBaseController() {
    FastAuthController.call(this);
    this.sessionKey = "AdminLogin";
    this.guestActions = ["login"];
}
AdminBaseController.prototype = new FastAuthController();
AdminBaseController.prototype.constructor = AdminBaseController;

AdminBaseController.prototype.initLayout = function () {
    this.layout = "admin";
    this.assign("systemName", "后台管理");
};

AdminBaseController.extend = function (methods) {
    function Child() { AdminBaseController.call(this); }
    Child.prototype = new AdminBaseController();
    Child.prototype.constructor = Child;
    for (var k in methods) { if (methods.hasOwnProperty(k)) Child.prototype[k] = methods[k]; }
    return Child;
};
```

业务控制器继承项目基类：

```js
IndexController = AdminBaseController.extend({
    index: function () {
        this.initLayout();
        this.display("Index/index");
    }
});
```

## 助手函数速查（全局）

控制器、视图、公共模块中可直接调用，无需 `require`：

| 助手 | 说明 |
| --- | --- |
| `e(str)` | HTML 转义 |
| `url(path, params)` | 生成 URL |
| `input(name, def)` | 混合读取参数（POST 优先） |
| `session(k, v?)` / `cookie(n, v?, opts?)` | Session / Cookie 读写 |
| `config(k, v?)` | 配置读写（点号分组） |
| `appName()` / `controllerName()` / `actionName()` | 路由内省 |
| `isPost()` / `isGet()` / `isAjax()` / `isJson()` | 请求类型判断 |
| `now()` | 当前时间字符串 |
| `dump(obj)` | 对象转字符串，便于调试 |

更多工具方法见 [助手函数](./helpers)。
