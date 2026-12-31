---
sidebar_position: 8
slug: /access
---

# 权限控制 Access

`FastAccess` 是框架内置的权限组件，管四件事：**谁登录了**、**这个用户能不能做这件事**、**表单是不是本站发的（CSRF）**、**这个 IP 让不让进**。设计对齐 FastPHP `Access`，纯 JScript 5.8 实现，无第三方依赖。

## 打开方式

Access 默认不启用；在应用配置 `access` 分组里把 `enabled` 置为 `true`，框架即装配 `FastAsp.access`：

```js
/* apps/home/Conf/Config.asp */
AppConfig = {
    access: {
        enabled: true,                 /* 打开权限控制 */
        session: "FastAspUser",        /* 登录用户存放的会话键 */
        uid: "uid",                    /* 用户数组里的主键字段 */
        group: "group",                /* 用户数组里的用户组字段 */
        guest: "guest",                /* 未登录时算哪个组 */
        superAdmin: "admin",           /* 超级组，默认拥有全部权限 */

        groups: {
            guest:  [],
            user:   ["post.add", "comment.add"],
            editor: ["post.*", "comment.*"],
            admin:  ["*"]
        },

        loginUrl: "",                  /* 页面请求未登录跳这里 */
        denyUrl: "",                   /* 页面请求无权限跳这里 */

        token: false,                  /* 是否启用按动作隔离的 CSRF Token */
        tokenKey: "_token",            /* 表单 / 参数里的 token 字段名 */
        tokenTtl: 7200,                /* 令牌有效期（秒） */
        tokenOnce: true,               /* 令牌是否一次性消费 */

        ipAllow: [],                   /* IP 白名单，非空时只有名单内可进 */
        ipDeny: []                     /* IP 黑名单 */
    }
};
```

控制器内通过 `this.access()` 取到同一个单例；全局 `FastAsp.access` 等价。

## 登录与退出

```js
/* 登录：把用户对象写入 Session（uid / name / group 等） */
this.access().login({
    uid: 12,
    name: "阿地江",
    group: "editor"
});

/* 退出：清空用户信息与全部访问令牌 */
this.access().logout();
```

读取状态：

```js
this.access().isLogin();   // bool
this.access().uid();       // 未登录返回 0
this.access().group();     // 未登录返回 guest
this.access().user();      // 整个用户对象
this.access().rights();    // 当前组的权限数组
this.access().isSuper();   // 是否超级组
```

## 权限判断

### 规则语法

| 写法 | 含义 |
| --- | --- |
| `post.add` | 精确匹配 |
| `post.*` | 前缀通配，命中 `post.add`、`post.edit.own` |
| `*` | 只要登录就行 |
| `a\|b` | 任意一个满足 |
| `a&b` | 必须都满足 |
| `["a", "b"]` | 数组，等价于 `a\|b` |

```js
/* 不通过就终止请求（401/403，见下节拒绝行为） */
this.checkAuth("post.add");
this.access().check("post.add", "您没有发帖权限");

/* 只返回布尔，不终止（模板、菜单里控制显隐） */
if (this.auth("post.add")) { /* 显示发帖按钮 */ }
if (this.access().can("post.add")) { /* ... */ }
```

## 权限存数据库（用户组表）

除了在配置 `groups` 里写死权限，还可以把组权限落到数据库。配置 `access.db` 为**用户组表名**（自动拼接 `database.prefix` 表前缀）后，`rights()` 按当前组名查库，查不到再回落配置 `groups`。

### 配置

```js
access: {
    enabled: true,
    db: "usergroup",        /* 用户组表名；留空则只读配置 groups */
    groups: { guest: [], admin: ["*"] }   /* 数据库查不到时的回落 */
}
```

### 表结构示例

| 字段 | 说明 |
| --- | --- |
| `id` | 主键 |
| `name` | 组名，与登录用户对象里的 `group` 字段对应 |
| `rights` | 权限串，逗号或竖线分隔，支持 `post.*` 通配与 `*` |
| `allow_ip` | 可选，该组额外的 IP 白名单，逗号 / 竖线分隔，并入 `ipAllow` |

```sql
CREATE TABLE usergroup (
    id      INT IDENTITY(1,1) PRIMARY KEY,
    name    VARCHAR(32) NOT NULL,
    rights  VARCHAR(255) DEFAULT '',
    allow_ip VARCHAR(255) DEFAULT ''
);

INSERT INTO usergroup (name, rights, allow_ip) VALUES
('user',   'post.view, comment.add',                 ''),
('editor', 'post.add, post.edit|post.*',             '127.0.0.1, 192.168.*'),
('admin',  '*',                                       '');
```

### 读取规则

1. 取当前用户组 `group()`；
2. 配了 `db` 且数据库可用时，按 `name = 组名` 查组表，解析 `rights`（逗号 / 竖线分隔，去空白）；
3. 组表查不到、或 `rights` 为空，回落配置 `groups[组名]`；
4. 数据库行的 `allow_ip` 与配置 `ipAllow` 合并后参与 IP 白名单判断；
5. 同一请求内按组缓存权限，不重复查库。

> 组表的 `rights` 写法与配置 `groups` 完全一致：精确 `post.add`、前缀通配 `post.*`、`*` 全放行。

## 在视图模板中使用

模板里通过 `view.auth(rule)` 只做布尔判断，控制按钮、菜单、字段的显隐（不会终止请求）：

```asp
<% if (view.auth("post.add")) { %>
    <a href="<%= U("Article/add") %>">写文章</a>
<% } %>

<% if (view.auth("post.delete")) { %>
    <button data-id="<%= a.id %>">删除</button>
<% } %>
```

`view.access()` 返回 `FastAccess` 实例，可在模板里读登录态与用户信息：

```asp
<% if (view.access() && view.access().isLogin()) { %>
    欢迎，<%= e(view.access().user().name) %>
<% } %>
```

| 模板助手 | 说明 |
| --- | --- |
| `view.auth(rule)` | 权限布尔判断，等价 `access().can(rule)`；未启用 Access 时返回 `false` |
| `view.access()` | 取 `FastAccess` 实例 |

也可以在控制器先把判断结果赋值给模板，模板直接用裸变量：

```js
this.assign("canAdd", this.auth("post.add"));
```

```asp
<% if (canAdd) { %>
    <a href="<%= U("Article/add") %>">写文章</a>
<% } %>
```

### 拒绝行为

| 场景 | 结果 |
| --- | --- |
| Ajax / JSON 请求 | 返回 JSON `{ code: 401/403, msg, data: null }`，对应 HTTP 状态码 |
| 未登录、规则为 `*` | HTTP 401；页面请求跳 `loginUrl` |
| 已登录但无权限 | HTTP 403；页面请求跳 `denyUrl` |
| 未配跳转地址 | 直接输出状态码与提示文字并结束响应 |

## 控制器自动鉴权 authRules

不想在每个方法里写 `checkAuth`，可在控制器顶部声明 `authRules` 规则映射，框架在动作执行前自动校验：

```js
ArticleController = FastController.extend({

    /* action: 权限规则 / false(放行) / "*"(只要登录) */
    authRules: {
        "*":      "*",            // 默认：所有动作都要登录
        "index":  false,          // 列表页放行
        "add":    "post.add",     // 发帖要权限
        "edit":   "post.edit",
        "delete": "post.delete"
    },

    index: function () { /* ... */ },
    add: function () { /* ... */ }
});
```

匹配顺序：动作名（**大小写不敏感**，与路由分发保持一致）→ `"*"` → 都不匹配则放行。`false` 表示跳过鉴权；`authRules = "*"` 是简写，等价 `{ "*": "*" }`。

> 鉴权在 `beforeAction` 阶段执行。覆写 `beforeAction` 时，若仍需走 `authRules`，记得保留基类逻辑或手动调用 `this.access().guardRules(this.authRules, this.route.action)`。

### 与 FastAuthController 的关系

`FastAuthController` 解决的是「只判断登不登录」的简单守卫（会话键 + 大小写不敏感白名单动作）；如果同时声明了 `authRules` 且启用了 Access，登录通过后也会继续执行 `guardRules` 细粒度权限校验。

## 资源归属 checkOwner

改别人的文章、删别人的评论这类判断：

```js
var row = this.model("Article").find(id);
/* 超级组放行；本人放行；拥有 post.edit.all 权限者也放行 */
this.access().checkOwner(row.user_id, "不能编辑他人的文章", "post.edit.all");
```

## CSRF 令牌（按动作隔离）

开启 `token: true` 后，令牌存在 Session 里，**按动作名隔离**，不同表单互不干扰；默认一次性消费，有效期 `tokenTtl`。

> **写操作自动校验**：`security.csrf` 开启（默认）时，框架中间件对所有 POST / PUT / PATCH / DELETE 请求自动校验令牌——Access 启用且 `token: true` 时**严格**按当前 `控制器/动作` 校验隔离令牌（`_token`），失败直接返回 **403 JSON**，不再回落到全局 `_csrf`；未开启 `token: true` 时校验全局 `_csrf`（`Security.checkCsrf`）。因此表单必须带 `tokenField()`（开启隔离令牌时）或 `Sec.field()` 隐藏域，AJAX 需携带令牌。

### 表单

```asp
<form method="post" action="<%= U("Article/save") %>">
    <%= view.access().tokenField("article_save") %>
    ...
</form>
```

> 视图模板内没有 `this`，取权限组件用 `view.access()`；控制器内才用 `this.access()`。

### AJAX 取令牌

```js
var token = this.access().token("article_save");
// 请求头携带：X-CSRF-Token: <token>
```

### 服务端校验

```js
this.access().checkToken("article_save");   // 不通过直接拒绝
```

也可在验证器里用 `csrf` 规则自动校验（见 [表单验证](./validation#规则一览)）。

## IP 限制

```js
access: {
    ipDeny:  ["1.2.3.4", "9.9.*"],
    ipAllow: []                 // 非空即只允许名单内网段
}
```

支持三种写法：精确 IP `1.2.3.4`、通配 `192.168.*`、CIDR `10.0.0.0/8`。

```js
this.access().checkIp();   // 不通过直接 403
```

`ipAllow` 非空就等于「只允许这些网段」，适合后台、内网接口；先查黑名单，再查白名单。

## 完整登录控制器示例

```js
LoginController = FastController.extend({

    authRules: { "*": false },    /* 登录相关整体放行 */

    index: function () {
        this.display("Login/index");
    },

    submit: function () {
        var v = this.validate("User");
        if (!v.check(this.req.all(), "login")) {
            this.error(v.firstError());
            return;
        }

        var user = this.model("User").where("username", this.req.post("username")).find();
        if (!user || !password_verify(this.req.post("password"), user.password)) {
            this.error("账号或密码错误");
            return;
        }

        this.access().login({ uid: user.id, name: user.nickname, group: user.group });
        this.success("登录成功", this.router.buildUrl("Index/index"));
    },

    logout: function () {
        this.access().logout();
        this.redirect(this.router.buildUrl("Index/login"));
    }
});
```

## 方法速查

| 方法 | 说明 |
| --- | --- |
| `login(user)` | 登录，写入用户对象到 Session |
| `logout()` | 退出，清空用户与令牌 |
| `isLogin()` / `uid()` / `group()` / `user()` / `rights()` / `isSuper()` | 登录态与身份读取 |
| `can(rule)` / `auth(rule)` | 只判断布尔，不终止请求 |
| `check(rule, msg?)` | 校验权限，不通过终止请求 |
| `checkOwner(ownerId, msg?, allPerm?)` | 资源归属判断 |
| `guardRules(rules, action)` | 按 `authRules` 映射守卫当前动作 |
| `token(action)` / `tokenField(action)` / `checkToken(action)` | 按动作隔离的 CSRF 令牌 |
| `checkIp()` | IP 黑白名单校验 |
