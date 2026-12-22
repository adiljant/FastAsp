---
sidebar_position: 9
slug: /view
---

# 视图模板

## 模板查找规则

模板标识为 `控制器/动作`，相对于 `apps/<app>/Views/`：

| 模板标识 | 文件 |
| --- | --- |
| `Index/index` | `apps/home/Views/Index/index.asp` |
| `Article/show` | `apps/home/Views/Article/show.asp` |
| `show` | `apps/home/Views/<当前控制器>/show.asp` |

母版文件位于 `apps/<app>/Views/<layout>.asp`。

## 模板语法

### 输出变量

```asp
<%= title %>            <!-- 原样输出 -->
<%= e(title) %>         <!-- HTML 转义输出（推荐，防 XSS） -->
```

### 逻辑代码

```asp
<% for (var i = 0; i < list.length; i++) { var a = list[i]; %>
    <li><%= e(a.title) %></li>
<% } %>

<% if (flash) { %>
    <div class="flash"><%= e(flash.msg) %></div>
<% } %>
```

## 模板作用域

模板函数可用的变量与助手：

| 名称 | 说明 |
| --- | --- |
| `$` / `viewData` | 控制器 `assign` 注入的数据对象 |
| `e(str)` | HTML 转义（`Security.htmlEncode`） |
| `U(path, params)` | URL 生成助手 |
| `req` | Request 实例 |
| `res` | Response 实例 |
| `__content` | 母版中引用子模板内容 |
| `Sec` | Security 安全组件 |
| `config(k, v?)` | 配置读写（点号分组） |
| `session(k, v?)` | Session 读写 |
| `cookie(n, v?, opts?)` | Cookie 读写 |
| `input(name, def)` | 混合读取参数 |

> 视图默认**不注入** `F` 工具集、`Log`、`Captcha`；需要时在控制器 `assign` 后再使用。

读取数据（模板内 `with($)` 包裹，裸变量可直接解析）：

```asp
<%= title %>              <!-- 裸变量，经 with($) 解析 -->
<%= viewData.title %>     <!-- 经数据对象读取 -->
<%= $.title %>
```

## 布局（母版）

布局文件位于 `Views/<布局名>.asp`，母版中用 `<%= __content %>` 输出子模板内容：

```asp
<!DOCTYPE html>
<html>
<head><title><%= e(title || "FastAsp") %></title></head>
<body>
<header>...</header>
<main><%= __content %></main>
<footer>...</footer>
</body>
</html>
```

布局与子模板共享同一份 `assign` 数据，母版可直接使用 `title`、`flash` 等变量。

### 布局优先级

1. `display(template, layout)` 传入的布局参数（最高）；
2. 控制器属性 `this.layout`；
3. 配置 `view.layout`；
4. 传 `null` 或配置 `layout: ""` 关闭母版。

```js
// 控制器级统一布局
this.layout = "admin";
// 动作级关闭布局
this.display("Index/other", null);
```

API 应用可在配置中 `view: { layout: "" }` 全局关闭母版。

## URL 助手

```asp
<a href="<%= U("Article/index") %>">文章列表</a>
<a href="<%= U("Article/show", { id: a.id }) %>"><%= e(a.title) %></a>
```

## 表单与 CSRF

视图中输出 CSRF 隐藏域：

```asp
<form method="post" enctype="multipart/form-data" action="<%= U("Index/submit") %>">
    <%= Sec.field() %>
    ...
</form>
```

## 模板编译说明

视图引擎读取 `.asp` 模板文本，将 `<% ... %>` 编译为 JScript 函数后注入数据执行；模板内语法受 ECMAScript 3 约束，不要使用现代 JS 语法。
