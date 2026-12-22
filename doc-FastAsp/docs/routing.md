---
sidebar_position: 5
slug: /routing
---

# 路由

## 路由来源

框架按以下顺序解析请求路径：

1. **PATH_INFO**：`Request.ServerVariables("PATH_INFO")`，如 `/index.asp/Article/show/3`；
2. **IIS 重写头**：`HTTP_X_REWRITE_URL`；
3. **404 转发**：查询串为 `404;http://host/path` 形式；
4. **查询参数**：`?c=控制器&a=动作&g=分组`。

## 路径规则

```
入口脚本 / [应用 /] 控制器 / 动作 / 参数1 / 参数2 ...
```

- 控制器、动作名仅允许字母、数字、下划线（白名单，防路径穿越）；
- 未指定时回落到默认控制器 `Index`、默认动作 `index`；
- 多余的路径段作为**动作参数**传入。

## 路由示例

| URL | 控制器 | 动作 | 参数 |
| --- | --- | --- | --- |
| `index.asp` | `IndexController` | `index` | — |
| `index.asp/Article/index` | `ArticleController` | `index` | — |
| `index.asp/Article/show/3` | `ArticleController` | `show` | `3` |
| `index.asp?c=User&a=show&id=3` | `UserController` | `show` | 查询参数 `id=3` |
| `admin.asp/Index/login` | admin 应用 `IndexController` | `login` | — |

## 动作参数

动作方法按位置接收路径参数：

```js
ArticleController = FastController.extend({
    show: function (id) {
        var idSafe = Security.intSafe(id);   // 整型安全转换
        // ...
    }
});
```

## 多应用首段识别

当 `multiApp: true` 时，路径第一段若命中 `apps/` 下的已有目录，则识别为应用：

```
index.asp/home/Article/show/3     → 应用 home，ArticleController.show(3)
index.asp/admin/Index/index       → 应用 admin，IndexController.index()
```

入口本身也会绑定默认应用，两种方式可混用。

## 生成 URL

控制器 / 视图中通过路由器生成 URL：

```js
// 控制器内
this.router.buildUrl("Article/show", { id: 3 });
// → /index.asp/Article/show/3
```

视图模板中使用 URL 助手 `U()`：

```asp
<a href="<%= U("Article/show", { id: a.id }) %>"><%= e(a.title) %></a>
<a href="<%= U("Index/form") %>">表单演示</a>
```

`buildUrl(path, params)` 规则：

- `path` 为 `控制器/动作`；
- `params` 中前两个参数会拼进路径段，其余作为查询串；
- 自动带上当前入口脚本名。

## 查询参数键名

可在配置中修改：

```js
controllerKey: "c",   // 控制器参数名
actionKey: "a",      // 动作参数名
groupKey: "g"        // 分组参数名
```
