---
sidebar_position: 9
slug: /view
---

# 视图模板

## 模板查找规则

模板标识为 `控制器/动作`，相对于 `apps/<app>/Views/`；找不到时再回退 `partials/` 目录：

| 模板标识 | 文件（优先） | 回退 |
| --- | --- | --- |
| `Index/index` | `apps/home/Views/Index/index.asp` | `Views/partials/Index/index.asp` |
| `Article/show` | `apps/home/Views/Article/show.asp` | `Views/partials/Article/show.asp` |
| `show` | `Views/<当前控制器>/show.asp` | `Views/partials/show.asp` |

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
| `__content` | 布局中引用子模板整页内容 |
| `Sec` | Security 安全组件 |
| `config(k, v?)` | 配置读写（点号分组） |
| `session(k, v?)` | Session 读写 |
| `cookie(n, v?, opts?)` | Cookie 读写 |
| `input(name, def)` | 混合读取参数 |
| `view` | 视图助手对象（布局 / 区块 / 片段 API，见下） |

> 视图默认**不注入** `F` 工具集、`Log`、`Captcha`；需要时在控制器 `assign` 后再使用。

读取数据（模板内 `with($)` 包裹，裸变量可直接解析）：

```asp
<%= title %>              <!-- 裸变量，经 with($) 解析 -->
<%= viewData.title %>     <!-- 经数据对象读取 -->
<%= $.title %>
```

## 布局（母版）

> **默认关闭**：与 FastPHP 一致，`view.layout` 默认为 `null`，不套布局；需要时显式开启。

布局文件位于 `apps/<app>/Views/layouts/<布局名>.asp`，母版中用 `<%= __content %>` 输出子模板整页内容；找不到布局文件时再按普通视图（含 `partials/`）定位。

```asp
<!-- Views/layouts/main.asp -->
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

### 开启布局的三种方式

1. **模板内声明**（优先级最高）：`<% view.layout("main") %>`
2. **控制器属性**：`this.layout = "main"`
3. **配置分组**：`view: { layout: "main" }`

控制器动作显式传参同样可覆盖：

```js
// 控制器级统一布局
this.layout = "admin";

// 动作级显式指定 / 关闭（null / "" / false 均关闭）
this.display("Index/other", null);
this.display("Index/page", "main");
```

### 布局解析优先级

模板内 `view.layout(...)` > 控制器 `this.layout` > 配置 `view.layout`；`null / "" / false / undefined` 都表示不套布局。

### 仅渲染不套布局

`fetch` 可把第二个参数传 `false`，跳过布局直接返回模板 HTML：

```js
var html = this.fetch("Index/part", false);
```

## 区块（模板继承）

子模板用 `view.start(name)` … `view.stop()` 捕获区块，布局用 `view.section(name)` 输出；同名区块追加，`content` 区块未显式定义时回退到子模板整页 `__content`。

```asp
<!-- 子模板 Index/index.asp -->
<% view.start("title"); %>首页<% view.stop(); %>
<% view.start("content"); %>
    <p>页面主体内容</p>
<% view.stop(); %>

<!-- 布局 layouts/main.asp -->
<title><%= view.section("title", "默认标题") %></title>
<main><%= view.section("content") %></main>
```

| API | 说明 |
| --- | --- |
| `view.start(name)` | 开始捕获区块 |
| `view.stop()` | 结束捕获；同名区块追加 |
| `view.section(name, def?)` | 输出区块；缺省时输出默认值 `def` |
| `view.hasSection(name)` | 区块是否已定义 |

## 片段（partial）

`view.part` 引入片段并可传局部数据；片段同样访问控制器数据与区块 API：

```asp
<!-- Views/partials/nav.asp，或 Views/Nav/menu.asp -->
<nav><%= e(title) %></nav>

<!-- 引入 -->
<% view.part("partials/nav", { title: "菜单" }); %>
```

## 多层布局

布局内可再声明自己的布局，框架按 while 循环逐层套壳，最多 10 层，防止循环引用。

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

视图引擎读取 `.asp` 模板文本，将 `<% ... %>` 编译为 JScript 函数后注入数据执行；模板内语法受 ECMAScript 3 约束，不要使用 `let / const / 箭头函数 / 模板串` 等现代语法。
