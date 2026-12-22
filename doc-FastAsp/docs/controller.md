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

## 控制器示例：完整的增删改查入口

```js
UserController = FastController.extend({

    index: function () {
        var model = FastAsp.models.User;
        var list = model ? model.select("", "id DESC", 20) : [];
        this.assign("list", list);
        this.display("User/index");
    },

    show: function (id) {
        var model = FastAsp.models.User;
        var item = model ? model.find(id) : null;
        if (!item) { FastError.notFound(); return; }
        this.assign("item", item);
        this.display("User/show");
    }
});
```
