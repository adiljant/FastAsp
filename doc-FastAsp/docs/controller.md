---
sidebar_position: 6
slug: /controller
---

# 控制器

## 定义控制器

控制器文件位于 `apps/<app>/Controllers/<Name>Controller.asp`，使用 `FastController.extend({...})` 定义动作方法；需要登录守卫的后台控制器直接继承 `FastAuthController.extend({...})`，无需在每个控制器重复写登录判断：

```js
IndexController = FastAuthController.extend({

    sessionKey: "AdminLogin",          /* 后台会话键 */
    guestActions: ["login", "logout"],  /* 免登录动作白名单 */

    index: function () {
        this.assign("title", "首页");
        this.display("Index/index");
    },

    show: function (id) {
        this.json({ code: 1, id: Security.intSafe(id) });
    }
});
```

## 命名规则

- 文件名：`IndexController.asp`；
- 构造变量名：`IndexController`；
- 路由 `Index` → 该文件；动作 `index` → 同名方法（不区分大小写回落）。

## 基类属性

| 属性 | 说明 |
| --- | --- |
| `this.req` | Request 实例（见 [请求](./request)） |
| `this.res` | Response 实例（见 [响应](./response)） |
| `this.view` | View 实例 |
| `this.router` | 路由器，用于 `buildUrl` |
| `this.route` | 当前路由信息：`app / controller / action / group / args` |
| `this.app` | 当前应用名 |
| `this.layout` | 控制器级布局覆盖，`null` 走配置默认布局 |

## 基类方法

### assign(name, value)

赋值到视图：

```js
this.assign("title", "文章详情");
this.assign("article", item);
```

### display(template, layout)

渲染模板并输出；`layout` 省略时用配置中的默认母版，传 `null` 关闭母版：

```js
this.display("Article/show");        // 默认母版
this.display("Article/show", null);   // 不套母版
```

### fetch(template, withLayout)

仅渲染模板返回字符串，不直接输出；`withLayout=false` 时跳过布局：

```js
var html = this.fetch("Article/item");
var bare = this.fetch("Article/item", false);
```

### redirect(url)

跳转：

```js
this.redirect(this.router.buildUrl("Index/index"));
```

### json(data, code)

输出 JSON 并结束响应：

```js
this.json({ code: 1, data: list });
this.json({ code: 404, msg: "不存在" }, "404 Not Found");
```

### validate(nameOrRules, data?)

返回已绑定请求数据的 `Validator` 实例，见 [表单验证](./validation)：

```js
// 推荐：按独立验证器名称（apps/<app>/Validate/）
var v = this.validate("User");
if (!v.check(this.req.all(), "register")) {
    this.error(v.firstError());
    return;
}

// 兼容：内联规则对象
var v2 = this.validate({
    username: { required: true, minlength: 3, label: "用户名" }
});
if (!v2.check(this.req.all())) {
    this.error(v2.firstError());
    return;
}
```

### model(name)

模型工厂，返回注册模型的实例：

```js
var user = this.model("User");
var list = user.where("status", 1).order("id DESC").page(1, 10).select();
```

详见 [模型](./model) 与 [数据库](./database)。

### config(key, value)

配置读写助手，支持点号分组：

```js
var debug = this.config("debug");
var dbType = this.config("database.type");
this.config("defaultAction", "index");
```

### session(key, value?)

Session 读写代理：`session(key)` 读取、`session(key, value)` 写入、`session(key, null)` 删除：

```js
this.session("AdminLogin", "1");
var login = this.session("AdminLogin");
this.session("AdminLogin", null);
```

### cookie(name, value?, opts?)

Cookie 读写代理：`cookie(name)` 读取、`cookie(name, value, opts)` 写入、`cookie(name, null)` 删除。选项见 [响应](./response) 的 Cookie 说明。

```js
this.cookie("visit", "1", { expires: 60, path: "/" });
var visit = this.cookie("visit");
```

### cache(key, value?, ttl?)

文件缓存读写助手，详见 [缓存](./cache)：

```js
var summary = this.cache("panel:summary");
if (summary === null) {
    summary = this.model("Stat").summary();
    this.cache("panel:summary", summary, 1800);
}
```

### checkCaptcha(input)

验证码校验，详见 [验证码](./captcha)：

```js
if (!this.checkCaptcha(this.req.post("captcha"))) {
    this.error("验证码错误");
    return;
}
```

## 控制器继承与登录守卫基类

### 为什么用基类

后台控制器几乎都要判断登录，若每个控制器都在 `beforeAction` 里写一遍 Session 判断，重复且易漏。FastAsp 提供受保护基类 `FastAuthController`：登录校验统一在基类的 `beforeAction` 完成，子类只需声明会话键与免登录动作。

### FastAuthController 配置属性

| 属性 | 默认值 | 说明 |
| --- | --- | --- |
| `sessionKey` | `"FastAspUid"` | 判定登录所用的 Session 键（如后台用 `AdminLogin`） |
| `guestActions` | `[]` | 免登录动作白名单，如 `["login", "logout"]` |
| `loginUrl` | `""` | 未登录跳转地址；留空默认跳当前应用 `Index/login` |

### 示例：后台控制器

```js
IndexController = FastAuthController.extend({
    sessionKey: "AdminLogin",
    guestActions: ["login", "logout"],

    index: function () {
        this.assign("adminUser", FA_Session("AdminUser"));
        this.display("Index/index");
    },

    login: function () {
        if (this.req.isPost()) {
            // 校验账号密码（项目中走模型 + 密码哈希）
            FA_Session("AdminLogin", "1");
            FA_Session("AdminUser", this.req.post("username"));
            this.redirect(this.router.buildUrl("Index/index"));
            return;
        }
        this.display("Index/login");
    },

    logout: function () {
        FA_Session("AdminLogin", null);
        FA_Session("AdminUser", null);
        this.redirect(this.router.buildUrl("Index/login"));
    }
});
```

### 手动守卫方法（基类内部使用，也可在普通控制器调用）

| 方法 | 说明 |
| --- | --- |
| `isLogin(sessionKey?)` | 是否已登录，默认会话键 `FastAspUid`，可传 `AdminLogin` 等自定义键 |
| `loginUser(sessionKey?)` | 读取当前登录标识（会话值） |
| `requireLogin(loginUrl?, sessionKey?)` | 未登录跳转到 `loginUrl` 并结束响应；返回是否通过 |

普通控制器（不继承 `FastAuthController`）也可在自己的 `beforeAction` 里手动调用：

```js
beforeAction: function () {
    if (!this.requireLogin("/admin.asp/Index/login", "AdminLogin")) return;
}
```

### 路由内省方法

控制器内可取当前请求的应用 / 控制器 / 动作名：

| 方法 | 说明 |
| --- | --- |
| `this.appName()` | 当前应用名 |
| `this.controllerName()` | 当前控制器名 |
| `this.actionName()` | 当前动作名 |
| `this.routeInfo()` | 完整路由对象 `{ app, controller, action, group, args, segments }` |

```js
index: function () {
    Log.info("访问 " + this.appName() + "/" + this.controllerName() + "/" + this.actionName());
}
```

### 限流（Throttle）

全局 `FastThrottle` 为文件缓存固定窗口限流器，常用于登录、提交等接口防爆破：

```js
// 同一 key 60 秒内最多 5 次
if (!FastThrottle.check("login:" + this.req.ip(), 5, 60)) {
    this.error("操作过于频繁，请稍后再试");
    return;
}
```

| 方法 | 说明 |
| --- | --- |
| `FastThrottle.check(key, max, windowSec)` | 当前窗口是否允许通过 |
| `FastThrottle.remaining(key, max, windowSec)` | 窗口内剩余可用次数 |
| `FastThrottle.reset(key)` | 清空计数 |

### 布局 layout

在控制器中设置 `this.layout` 可覆盖默认布局；`display(template, layout)` 的参数优先级最高：

```js
IndexController = FastController.extend({
    layout: "admin",          // 本控制器统一使用 admin 布局
    index: function () {
        this.display("Index/index");
    },
    other: function () {
        this.display("Index/other", null);   // 动作级关闭布局
    }
});
```

### 分页助手 paginate(total, listRows)

返回 `FastPager` 实例，自动读取当前 `page` 参数并生成 URL：

```js
var total = this.model("User").count();
var pager = this.paginate(total, 10);
this.assign("pager", pager.render());   // 分页 HTML
```

Pager 成员：`page / totalPages / total / listRows / prev / next / offset / range(window) / render()`。

### 日志助手 Log

全局 `Log` 按天写入 `public/logs/yyyyMMdd.log`，写日志失败不会中断业务：

```js
Log.info("用户登录：" + name);
Log.warn("参数缺失");
Log.error("DB 连接失败: " + ex.description);
Log.debug("调试信息");
```

## 全局助手函数

控制器、视图与公共函数中可直接使用：

| 助手 | 说明 |
| --- | --- |
| `e(str)` | HTML 转义（等价 `Security.htmlEncode`），视图输出用户内容时用 |
| `url(path, params)` | 生成 URL（等价 `this.router.buildUrl`） |
| `input(name, def)` | 混合读取参数（优先 POST 其次 GET） |
| `session(k, v?)` | Session 读写 |
| `cookie(n, v?, opts?)` | Cookie 读写 |
| `config(k, v?)` | 配置读写（点号分组） |
| `dump(obj)` | 对象转字符串，便于调试 |
| `now()` | 当前时间 `yyyy-MM-dd HH:mm:ss` |
| `captcha_check(code)` | 验证码校验 |

```js
var name = input("username");
this.assign("home", url("Index/index"));
Log.debug(dump(this.req.all()));
```

### jump(status, msg, url?, code?)

统一提示页（对齐 FastPHP `renderResult`）：页面模式展示 `msg`，传了 `url` 则 3 秒后自动跳转并给出链接；`status` 为 `0` 表示成功。

### success(msg, url?)

**自动判断请求类型**：Ajax / JSON 请求返回 JSON `{ code: 1, msg, url, data }`；普通请求渲染提示页，`url` 存在时倒计时跳转：

```js
this.success("提交成功", this.router.buildUrl("Index/index"));
```

### error(msg, url?, code?)

**自动判断请求类型**：Ajax / JSON 请求返回 JSON `{ code: 0, msg, data: null }`；普通请求渲染错误提示页，`url` 存在时倒计时跳转，`code` 为业务状态码（默认 200）：

```js
this.error("用户名或密码错误");
this.error("登录已过期", this.router.buildUrl("Index/login"));
```

### beforeAction()

动作执行前钩子，子类覆写即可，常用于登录守卫、权限检查：

```js
beforeAction: function () {
    if (!FA_Session("Login")) { this.redirect("/admin.asp/Index/login"); }
}
```

## 控制器示例：模型 + 分页

```js
UserController = FastController.extend({

    index: function () {
        var model = this.model("User");
        var page = this.req.int("page", 1);
        var list = model ? model.getList(page, 10) : [];
        var total = model ? model.countActive() : 0;
        this.assign("list", list);
        this.assign("pager", this.paginate(total, 10).render());
        this.display("User/index");
    },

    show: function (id) {
        var model = this.model("User");
        var item = model ? model.find(id) : null;
        if (!item) { FastError.notFound(); return; }
        this.assign("item", item);
        this.display("User/show");
    }
});
```
