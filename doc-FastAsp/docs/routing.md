---
sidebar_position: 5
slug: /routing
---

# 路由

## 入口模式

FastAsp 支持两种入口组织方式：**单入口多应用**（一个入口脚本按路径首段识别应用）与**多入口**（每个端一个入口脚本，固定绑定应用）。

### 单入口（`index.asp` / `default.asp`）

站点根目录的统一入口，Web 页面请求都进入同一个脚本：

```asp
<%-- index.asp --%>
<%@Language="JScript" CodePage="65001"%>
<!--#include file="core/Bootstrap.asp"-->
<script language="jscript" runat="server">
FastAsp.run({ entry: "index" });
</script>
```

- 不带 `app` 选项：路径首段命中 `apps/` 下已有目录即识别为对应应用；未命中则使用默认应用（配置 `app`，默认 `home`）；
- URL 形式：`/index.asp/[应用]/控制器/动作/参数1/参数2 ...`；
- `default.asp` 与 `index.asp` 内容一致，供 IIS 默认文档回退使用。

单入口示例：

| URL | 应用 | 控制器 | 动作 | 参数 |
| --- | --- | --- | --- | --- |
| `/index.asp` | home | `IndexController` | `index` | — |
| `/index.asp/home/Article/index` | home | `ArticleController` | `index` | — |
| `/index.asp/home/Article/show/3` | home | `ArticleController` | `show` | `3` |
| `/index.asp/admin/Index/index` | admin | `IndexController` | `index` | — |
| `/index.asp/api/User/index` | api | `UserController` | `index` | — |
| `/index.asp?c=User&a=show&id=3` | 默认应用 | `UserController` | `show` | 查询参数 `id=3` |

### 多入口（`admin.asp` / `api.asp`）

面向后台、接口等不同端单独建入口脚本，通过 `run({ app, entry })` 固定绑定应用：

```asp
<%-- admin.asp：后台入口，固定绑定 admin 应用 --%>
<%@Language="JScript" CodePage="65001"%>
<!--#include file="core/Bootstrap.asp"-->
<script language="jscript" runat="server">
FastAsp.run({ app: "admin", entry: "admin" });
</script>
```

```asp
<%-- api.asp：接口入口，固定绑定 api 应用 --%>
<%@Language="JScript" CodePage="65001"%>
<!--#include file="core/Bootstrap.asp"-->
<script language="jscript" runat="server">
FastAsp.run({ app: "api", entry: "api" });
</script>
```

- `app` 选项固定该入口归属的应用；路径里不再（也不必）带应用段；
- URL 形式：`/admin.asp/控制器/动作/参数...`、`/api.asp/控制器/动作/参数...`；
- 入口脚本名由引擎按 `SCRIPT_NAME` 自动识别；`entry` 选项仅作标识，不参与路由计算。

多入口示例：

| URL | 应用 | 控制器 | 动作 | 参数 |
| --- | --- | --- | --- | --- |
| `/admin.asp/Index/index.html` | admin | `IndexController` | `index` | — |
| `/api.asp/Index/index.html` | api | `IndexController` | `index` | — |
| `/api.asp/User/index.html` | api | `UserController` | `index` | — |
| `/api.asp/User/show/2.html` | api | `UserController` | `show` | `2` |

### 新增自定义入口

例如为会员中心新建 `member.asp`：

1. 站点根目录新建 `member.asp`，引入 `core/Bootstrap.asp`，并固定应用：

```asp
<%@Language="JScript" CodePage="65001"%>
<!--#include file="core/Bootstrap.asp"-->
<script language="jscript" runat="server">
FastAsp.run({ app: "member", entry: "member" });
</script>
```

2. 在 `apps/member/` 下按规范建立 `Controllers/`、`Models/`、`Views/`、`Conf/` 目录；
3. 访问 `/member.asp/控制器/动作/参数`；视图内 `U("控制器/动作")` 会自动带上 `member.asp` 入口与 `member` 应用段。

### 入口与 URL 生成

`buildUrl` / `U()` 生成链接时，入口脚本取自当前请求的 `SCRIPT_NAME`（站点绝对路径）：

- 从 `index.asp` 进入的页面，生成 `/index.asp/...`；从 `admin.asp` 进入的页面，生成 `/admin.asp/...`；
- 生成结果始终为站点绝对路径，不会产出相对路径，多级 PATH_INFO 下也不会把入口段、控制器段叠加重复。

## 路由来源

框架按以下顺序解析请求路径：

1. **PATH_INFO**：`Request.ServerVariables("PATH_INFO")`；
2. **IIS 重写头**：`HTTP_X_REWRITE_URL`；
3. **404 转发**：查询串为 `404;http://host/path` 形式；
4. **查询参数**：`?c=控制器&a=动作&g=分组`。

## URL 后缀

路由解析前会自动剥离路径末尾的文件后缀，例如 `/Article/show/3.html` 仍按 `Article/show/3` 分发。

- `urlSuffix`：允许剥离的后缀，逗号分隔；留空默认 `html, htm, shtml, json, xml`；
- `urlSuffixOut`：生成 URL 时追加的后缀，如配置 `".html"`，`buildUrl` 会在最后一段补上。

```js
AppConfig = {
    route: {
        urlSuffix: "html,htm",
        urlSuffixOut: ".html"
    }
};
```

## 静态路由映射

配置 `route.routeMap` 可把固定路径映射到控制器/动作：

```js
// apps/home/Conf/Config.asp
AppConfig = {
    route: {
        routeMap: {
            "about": "Index/about",
            "article/detail/1": "Article/show"
        }
    }
};
```

键为路径段，值为 `控制器/动作`（可带应用段）。

## 动作参数

动作方法按位置接收路径参数：

```js
ArticleController = FastController.extend({
    show: function (id) {
        var idSafe = Security.intSafe(id);
        // ...
    }
});
```

动作名查找忽略大小写：路由 `show`、`Show`、`SHOW` 均可匹配到方法 `show`。

## 生成 URL

控制器 / 视图中通过路由器生成 URL，自动带上当前应用段：

```js
// 控制器内
this.router.buildUrl("Article/show", { id: 3 });
// → /index.asp/home/Article/show/3
```

视图模板使用 URL 助手 `U()`：

```asp
<a href="<%= U("Article/show", { id: a.id }) %>"><%= e(a.title) %></a>
<a href="<%= U("Index/form") %>">表单演示</a>
```

`buildUrl(path, params)` 规则：

- `path` 为 `控制器/动作`；
- 路径段未填满时，参数依次拼进路径段；超出部分作为查询串；
- 自动带上当前应用段与入口脚本名；
- 生成结果为**站点绝对路径**（以 `/` 开头，如 `/index.asp/home/Article/show/3.html`），不会被浏览器按当前目录叠加；子目录部署时在配置 `baseUrl`（如 `/subdir`）即可；
- 配置 `appPrefix: false` 可关闭 URL 中的应用段。

## 查询参数键名

可在 `route` 分组中修改：

```js
AppConfig = {
    route: {
        controllerKey: "c",   // 控制器参数名
        actionKey: "a",      // 动作参数名
        groupKey: "g"        // 分组参数名
    }
};
```
