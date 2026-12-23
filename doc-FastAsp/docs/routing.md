---
sidebar_position: 5
slug: /routing
---

# 路由

## 单入口多应用

FastAsp 采用 ThinkPHP 风格的**单入口**设计：所有请求统一进入 `index.asp`，路径首段识别应用：

```
index.asp/[应用]/控制器/动作/参数1/参数2 ...
```

- 首段命中 `apps/` 下已有目录 → 识别为该应用；
- 未带应用段 → 使用默认应用（配置 `app`，默认 `home`）；
- 也保留 `admin.asp`、`api.asp` 等多入口文件，各自绑定固定应用。

## 路由示例

| URL | 应用 | 控制器 | 动作 | 参数 |
| --- | --- | --- | --- | --- |
| `index.asp` | home | `IndexController` | `index` | — |
| `index.asp/home/Article/index` | home | `ArticleController` | `index` | — |
| `index.asp/home/Article/show/3` | home | `ArticleController` | `show` | `3` |
| `index.asp/admin/Index/index` | admin | `IndexController` | `index` | — |
| `index.asp/api/User/index` | api | `UserController` | `index` | — |
| `index.asp?c=User&a=show&id=3` | 默认应用 | `UserController` | `show` | 查询参数 `id=3` |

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
