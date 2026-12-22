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
| `this.req` | Request 实例（见 [Request](./request)） |
| `this.res` | Response 实例（见 [Response](./response)） |
| `this.view` | View 实例 |
| `this.router` | 路由器，用于 `buildUrl` |
| `this.route` | 当前路由信息：`app / controller / action / group / args` |
| `this.app` | 当前应用名 |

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

### validate(rules)

返回已绑定当前请求数据的 `Validator` 实例，见 [表单验证](./validation)：

```js
var v = this.validate({
    username: { required: true, minlength: 3, label: "用户名" }
});
if (!v.check(this.req.all())) {
    this.error(v.firstError());
    return;
}
```

### model(name)

模型工厂，返回注册模型的实例：

```js
var user = this.model("User");
var list = user.where("status", 1).order("id DESC").page(1, 10).select();
```

详见 [数据库与模型](./model)。

### config(key, value)

配置读写助手：

```js
var debug = this.config("debug");
this.config("defaultAction", "index");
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

### success(msg, url)

写入 Flash 提示（Session）后跳转：

```js
this.success("提交成功", this.router.buildUrl("Index/index"));
```

### error(msg, code)

Ajax 请求返回 JSON，否则输出友好错误页并结束响应：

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
        var total = model ? model.count() : 0;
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
