---
sidebar_position: 6
slug: /controller
---

# 控制器

## 定义控制器

控制器文件位于 `apps/<app>/Controllers/<Name>Controller.asp`，使用 `FastController.extend({...})` 定义动作方法：

```js
IndexController = FastController.extend({

    /* 动作前钩子，可做登录校验等 */
    beforeAction: function () {
        if (!FA_Session("AdminLogin")) {
            this.redirect(this.router.buildUrl("Index/login"));
        }
    },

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

### fetch(template)

仅渲染模板返回字符串，不直接输出：

```js
var html = this.fetch("Article/item");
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

### success(msg, url)

**自动判断请求类型**：Ajax / JSON 请求直接返回 JSON `{ code: 1, msg, url }`；普通请求把提示写入 Flash（Session）后跳转到 `url`：

```js
this.success("提交成功", this.router.buildUrl("Index/index"));
```

### error(msg, code)

**自动判断请求类型**：Ajax / JSON 请求返回 JSON `{ code: 0, msg, data: null }`；普通请求输出友好错误页并结束响应：

```js
this.error("用户名或密码错误");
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
