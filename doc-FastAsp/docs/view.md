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

## 完整示例：列表页

控制器准备数据并赋值：

```js
index: function () {
    var list = this.model("Article").where("status", 1).order("id DESC").page(1, 10).select();
    this.assign("list", list);
    this.assign("title", "文章列表");
    this.display("Article/index");
}
```

模板 `Views/Article/index.asp`：

```asp
<% if (list && list.length) { %>
    <table>
        <thead><tr><th>标题</th><th>时间</th></tr></thead>
        <tbody>
        <% for (var i = 0; i < list.length; i++) { var a = list[i]; %>
            <tr>
                <td><a href="<%= U("Article/show", { id: a.id }) %>"><%= e(a.title) %></a></td>
                <td><%= e(a.created_at) %></td>
            </tr>
        <% } %>
        </tbody>
    </table>
<% } else { %>
    <p>暂无数据</p>
<% } %>
```

> 输出用户内容一律过 `e()` 转义；`U()` 生成带应用段与后缀的 URL。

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
| `isset / empty / is_null / is_array / is_object / is_string` | 类型与变量判断，见 [助手函数](./helpers#类型与变量判断) |
| `in_array / count / value` | 数组包含、计数、安全取值 |
| `trim / strlen / substr / explode / implode / str_replace / strpos` | 字符串处理，见 [助手函数](./helpers#字符串助手) |
| `array_keys / array_unique / is_email / is_url / is_mobile / is_alpha` | 数组键名、去重与格式校验 |
| `FastDate / FastStr / FastArr` | 日期、字符串、数组扩展类，见 [助手函数](./helpers) |
| `view` | 视图助手对象（布局 / 区块 / 片段 API，见下） |
| `view.auth(rule)` | 权限布尔判断（未启用 Access 时返回 `false`），见 [权限控制](./access) |
| `view.access()` | 取 Access 权限组件实例 |

> 视图默认**不注入** `F` 工具集、`Log`、`Captcha`；需要时在控制器 `assign` 后再使用。

读取数据（框架把 `assign` 的每个**合法标识符键名**编译为模板函数内的局部变量 `var 键 = __data["键"]`，裸变量直接可用；不使用 `with`，避免标识符遮蔽与原型链穿透）：

```asp
<%= title %>              <!-- 裸变量，编译期注入的局部变量 -->
<%= viewData.title %>     <!-- 经数据对象读取 -->
<%= $.title %>
```

> 键名不是合法 JS 标识符（如含 `-`、空格、中文）时不会生成裸变量，只能用 `$.键名` / `viewData["键名"]` 读取。

## 模板未找到

- `debug: true`：输出 HTML 注释 `<!-- FastAsp: 模板未找到 xxx -->`，便于定位；
- `debug: false`（生产默认）：设置 **404** 状态码并输出空内容，不泄露模板路径。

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

`view.part` 引入片段并可传局部数据；片段同样访问控制器数据与区块 API。局部数据在片段内以**裸变量**取用：

```asp
<!-- Views/partials/avatar.asp -->
<img class="avatar" src="<%= e(src) %>" alt="<%= e(name) %>">

<!-- 引入并传局部数据 -->
<% view.part("partials/avatar", { src: "/static/a.png", name: "阿地江" }); %>
```

片段定位：先按 `partials/` 外的路径找，找不到再回退 `Views/partials/`；文件找不到时 `part()` 返回 `false`，页面不报错（路径写错会静默少一块，优先排查这里）。

## 多层布局

布局内可再声明自己的布局，框架按循环逐层套壳，最多 10 层，防止循环引用。典型三层：`base` 管 `<html>`，`main` 管导航与容器，页面只管自身段落。

```asp
<!-- Views/layouts/base.asp -->
<!DOCTYPE html>
<html>
<head><title><%= view.section("title", "FastAsp") %></title></head>
<body>
    <%= __content %>
    <% view.section("scripts") %>
</body>
</html>
```

```asp
<!-- Views/layouts/main.asp：在 base 之上再套一层 -->
<% view.layout("base"); %>
<header><% view.part("nav") %></header>
<div class="wrap"><%= __content %></div>
```

```asp
<!-- 页面 Article/detail.asp -->
<% view.start("title"); %><%= e(article.title) %> - FastAsp<% view.stop(); %>
<h1><%= e(article.title) %></h1>
```

渲染顺序：页面先渲染 → 结果作为 `__content` 交给 `main` → `main` 的结果再交给 `base`。每层都能读控制器变量、使用区块与片段 API。

## 常用配方

- **整站一套骨架，个别页换骨架**：控制器给默认布局，动作里 `this.layout = "blank"` 临时切换。
- **只要一段 HTML（接口局部片段 / Ajax 刷新）**：`this.fetch("Article/item", false)` 不套布局返回字符串。
- **前台 / 后台不同骨架**：应用配置各自 `view.layout`，互不干扰。
- **区块按名字跨层共享**：页面定义的 `title`，任意上层布局都能 `view.section("title")` 输出，无需逐层传递。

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

:::warning 注释语法
`<%-- --%>` 是 VBScript 注释，JScript 模板引擎不支持。模板内注释用 `<% // 说明 %>` 或 `<% /* 说明 */ %>`，纯 HTML 注释用 `<!-- ... -->`。
:::
