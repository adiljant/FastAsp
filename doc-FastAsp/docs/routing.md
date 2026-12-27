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
<% // index.asp %>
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
<% // admin.asp：后台入口，固定绑定 admin 应用 %>
<%@Language="JScript" CodePage="65001"%>
<!--#include file="core/Bootstrap.asp"-->
<script language="jscript" runat="server">
FastAsp.run({ app: "admin", entry: "admin" });
</script>
```

```asp
<% // api.asp：接口入口，固定绑定 api 应用 %>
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
3. 访问 `/member.asp/控制器/动作/参数`；视图内 `U("控制器/动作")` 自动带上 `member.asp` 入口脚本名，但**不再重复 `member` 应用段**（入口已固定该应用）。

### 入口与 URL 生成

`buildUrl` / `U()` 生成链接时，入口脚本取自当前请求的 `SCRIPT_NAME`（站点绝对路径）：

- 从 `index.asp` 进入的页面，生成 `/index.asp/...`；从 `admin.asp` 进入的页面，生成 `/admin.asp/...`；
- **入口固定绑定应用**（`run({ app: "admin" })`）时，URL 省略应用段，避免出现 `/admin.asp/admin/Index/index.html` 这种 `admin` 重复；
- **单入口不固定应用**（`run({ entry: "index" })`，由路径首段识别应用）时，URL 带上应用段，如 `/index.asp/home/Article/index.html`；
- 生成结果始终为站点绝对路径，不会产出相对路径，多级 PATH_INFO 下也不会把入口段、控制器段叠加重复。

> 固定绑定应用后，路由解析也不会再被路径首段切换到其它应用；需要一个入口同时跑多个应用时，不要传 `app`，由路径首段识别。

:::warning 入口注释必须用 JScript 语法
`<%-- --%>` 是 **VBScript** 的注释写法，JScript 入口不支持，会导致编译失败、全站 500。`<% %>` 块内注释一律用 `//` 或 `/* */`；入口文件顶部说明也可用 HTML 注释 `<!-- ... -->`。
:::

## 路由配置文件

为便于按应用维护路由，路由规则从应用配置 `Conf/Config.asp` 中独立出来，放在：

```
apps/<应用名>/route.asp
```

例如前台门户：`apps/home/route.asp`，后台：`apps/admin/route.asp`，接口：`apps/api/route.asp`。

### 写法一：扁平写法（推荐）

```js
/* apps/home/route.asp */
RouteConfig = {
    /* 查询参数键名（?c=控制器&a=动作&g=分组） */
    controllerKey: "c",
    actionKey: "a",
    groupKey: "g",

    /* 允许剥离的 URL 后缀；空为 html/htm/shtml/json/xml */
    urlSuffix: "html,htm,shtml",
    /* 生成 URL 时追加的后缀 */
    urlSuffixOut: ".html",

    /* 分页地址形态：query（默认，?page=2）/ path（/index/page/2.html）/ dash（/index-page-2.html） */
    pageMode: "path",
    pageKey: "page",

    /* 静态 / 参数化路由映射 */
    routeMap: {
        "about":              "Index/about",
        "article/detail/:id": "Article/show",
        "article/category/:name": "Article/index"
    }
};
```

### 写法二：包在 `route: {}` 内

为兼容 ThinkPHP 风格，也可以把规则包在 `route` 分组里，加载器会自动解包：

```js
RouteConfig = {
    route: {
        urlSuffix: "html,htm",
        urlSuffixOut: ".html",
        routeMap: {
            "about": "Index/about"
        }
    }
};
```

### 合并优先级与回落

配置按以下顺序深度覆盖（后者覆盖前者）：

1. 入口 `FastAsp.run({ ... })` 传入的选项；
2. `apps/<app>/Conf/Config.asp` 中的 `route` 段；
3. `apps/<app>/route.asp` 独立路由文件（**优先级最高**）。

`route.asp` 为**可选文件**：若未创建，框架自动回落读取 `Config.asp` 里的 `route` 段；再缺则使用 `core/Bootstrap.asp` 内的默认路由配置。

### 路由配置键

| 键 | 类型 | 说明 |
| --- | --- | --- |
| `routeMap` | 对象 | 路径映射表：键为路径段（应用内相对路径），值为 `控制器/动作`（可带应用段） |
| `controllerKey` | 字符串 | 查询参数中的控制器名，默认 `c` |
| `actionKey` | 字符串 | 查询参数中的动作名，默认 `a` |
| `groupKey` | 字符串 | 查询参数中的分组名，默认 `g` |
| `urlSuffix` | 字符串 | 允许剥离的 URL 后缀，逗号分隔，默认 `html,htm,shtml,json,xml` |
| `urlSuffixOut` | 字符串 | 生成 URL 时在最后一段追加的后缀，如 `.html`；留空不追加 |
| `hideEntry` | 布尔 | 是否隐藏入口脚本名：`false`（默认）生成 URL 带 `.asp` 入口；`true` 去掉入口脚本名，依赖服务器重写分发 |
| `pageMode` | 字符串 | 分页地址形态：`query`（默认，`?page=2`）/ `path`（`/控制器/动作/page/2.html`）/ `dash`（`/控制器/动作-page-2.html`）；详见 [分页路由](#分页路由) |
| `pageKey` | 字符串 | 路径分页段名，默认 `page`；`path` 模式作为独立段（`/page/2`），`dash` 模式作为连接符（`-page-2`），仅允许字母数字下划线 |
| `trustRewriteHeader` | 布尔 | 是否采信客户端 `X-Rewrite-URL` 请求头还原路径，默认 `false`。仅当明确有可信前置重写组件时才开启，否则客户端可伪造该头绕过入口脚本绑定 |

## 路由解析顺序

框架按以下顺序解析请求路径：

1. **PATH_INFO**：`Request.ServerVariables("PATH_INFO")`（等于入口脚本名、无附加路径时视为空）；
2. **服务端原始 URL**：`UNENCODED_URL`（IIS 服务端变量，客户端无法伪造）；
3. **REQUEST_URI**：内部重写后 `PATH_INFO` 为空时，回退读取原始请求 `REQUEST_URI`；
   > 安全加固：客户端请求头 `X-Rewrite-URL` 默认**不采信**（可被伪造用来切入其它应用），确需在可信反代后使用该头时设 `route: { trustRewriteHeader: true }`；
4. **IIS 404 转发**：查询串为 `404;http://host/path` 形式；
5. **查询参数**：`?c=控制器&a=动作&g=分组`。

路径先剥离末尾后缀，再按首段识别应用；随后先做 `routeMap` 映射，最后按「控制器 / 动作 / 参数」分发。剩余参数会做一次 `decodeURIComponent` 解码（UTF-8 中文参数可用：`/Probe/cat/%E6%96%B0%E9%97%BB.html` → `新闻`）；`%2F` 会被服务器按路径分隔符拆成多段，不支持作为参数内的斜杠。

## URL 后缀

路由解析前会自动剥离路径末尾的文件后缀，例如 `/Article/show/3.html` 仍按 `Article/show/3` 分发。

- `urlSuffix`：允许剥离的后缀，逗号分隔；留空默认 `html, htm, shtml, json, xml`；
- `urlSuffixOut`：生成 URL 时追加的后缀，如配置 `".html"`，`buildUrl` 会在最后一段补上。

```js
/* apps/home/route.asp */
RouteConfig = {
    urlSuffix: "html,htm",
    urlSuffixOut: ".html"
};
```

## 路由映射

### 精确映射

键与 URL 段完全一致（大小写不敏感）时，映射到指定控制器/动作：

```js
RouteConfig = {
    routeMap: {
        "about": "Index/about",
        "form":  "Index/form"
    }
};
```

| 访问 URL | 命中映射 | 实际分发 |
| --- | --- | --- |
| `/home/about.html` | `"about": "Index/about"` | `IndexController.about` |
| `/home/form.html` | `"form": "Index/form"` | `IndexController.form` |

### 参数化映射

模式段用 `:name` 表示任意单段占位，命中后按模式中占位的**顺序**把路径参数传入动作方法：

```js
RouteConfig = {
    routeMap: {
        "article/detail/:id":      "Article/show",
        "user/profile/:id":        "User/show",
        "article/category/:name":  "Article/index"
    }
};
```

| 访问 URL | 命中模式 | 实际分发 | 动作参数 |
| --- | --- | --- | --- |
| `/home/article/detail/4.html` | `article/detail/:id` | `ArticleController.show` | `id = 4` |
| `/home/user/profile/2.html` | `user/profile/:id` | `UserController.show` | `id = 2` |
| `/home/article/category/news.html` | `article/category/:name` | `ArticleController.index` | `name = news` |

动作方法按位置接收参数：

```js
ArticleController = FastController.extend({
    show: function (id) {
        var idSafe = Security.intSafe(id);
        // ...
    }
});
```

### 多段映射与带应用段的值

映射值可以带应用段，跨应用跳转时框架会自动识别并剥离应用前缀：

```js
RouteConfig = {
    routeMap: {
        /* 值首段为应用名，等价于跳转到 admin 应用 */
        "manage/overview": "admin/Index/index",
        /* 四段路径：控制器/动作/固定参数 + 路径参数 */
        "page/:slug": "Page/view"
    }
};
```

### 路由匹配规则

- **先精确，后参数化**：先按整段路径在 `routeMap` 中精确查找；未命中再逐条比对参数化模式；
- **段数必须一致**：模式段数与 URL 段数相同才会命中；
- **静态段大小写不敏感**：模式中的固定段与 URL 段忽略大小写比较；`:name` 占位段原样保留；
- **参数顺序**：占位参数按模式从左到右的顺序传给动作，与占位名无关。

### 避免两段式参数化歧义

参数化规则尽量使用 **3 段及以上**（如 `article/detail/:id`）。两段式规则（如 `article/:id`）会贪婪匹配，把直接的控制器/动作路径也抢走：

```js
/* 不推荐：/Article/index.html 会被当成 id=index 抢走 */
routeMap: { "article/:id": "Article/show" }

/* 推荐：三段式，与直接控制器/动作路径不冲突 */
routeMap: { "article/detail/:id": "Article/show" }
```

## 美化 URL 重写

未做重写时，URL 自带入口脚本名，如 `/index.asp/home/Article/show/4.html`。配置重写后可对外暴露 `/home/Article/show/4.html`，由 Web 服务器转发到前端控制器 `index.asp`。

### IIS：URL Rewrite 模块

安装 IIS **URL Rewrite** 模块后，在站点根目录 `web.config` 加入入站规则：把不存在的文件/目录请求内部转发到 `index.asp`，框架优先从 `PATH_INFO`、缺失时从原始 `REQUEST_URI` 还原段式路径。

```xml
<?xml version="1.0" encoding="UTF-8"?>
<configuration>
  <system.webServer>
    <rewrite>
      <rules>
        <rule name="FastAspFrontController" stopProcessing="true">
          <match url="^(.+)$" />
          <conditions>
            <!-- 已存在的静态文件（CSS/JS/图片/上传文件）不重写 -->
            <add input="{REQUEST_FILENAME}" matchType="IsFile" negate="true" />
            <!-- 已存在的目录不重写 -->
            <add input="{REQUEST_FILENAME}" matchType="IsDirectory" negate="true" />
          </conditions>
          <action type="Rewrite" url="index.asp" appendQueryString="true" />
        </rule>
      </rules>
    </rewrite>
  </system.webServer>
</configuration>
```

说明：

- 规则只把请求内部转发到入口脚本 `index.asp`（不带附加路径）；`appendQueryString="true"` 保留查询串；
- 内部重写后 `PATH_INFO` 往往只等于入口脚本名，框架会回退读取原始 `REQUEST_URI` 还原 `/home/Article/show/4.html`；若反向代理另行下发 `HTTP_X_REWRITE_URL` 请求头，框架优先读取该头；
- 静态资源（`public/uploads`、`public` 下的 CSS/JS/图片）由 `IsFile` / `IsDirectory` 条件排除，不进入框架；
- 站点根目录自带的 `web.config` 已含上述单入口与多入口前缀分发规则，可直接使用。

### 多入口隐藏：按前缀分发到不同入口

隐藏入口且后台 / 接口使用独立入口时，按路径前缀把请求分别转发到对应前端控制器（规则按从上到下顺序匹配，`stopProcessing="true"` 命中即停）：

```xml
<rules>
  <!-- /admin/*  -> admin.asp 入口 -->
  <rule name="FastAspAdmin" stopProcessing="true">
    <match url="^admin/(.+)$" />
    <conditions>
      <add input="{REQUEST_FILENAME}" matchType="IsFile" negate="true" />
    </conditions>
    <action type="Rewrite" url="admin.asp" appendQueryString="true" />
  </rule>

  <!-- /api/*  -> api.asp 入口 -->
  <rule name="FastAspApi" stopProcessing="true">
    <match url="^api/(.+)$" />
    <conditions>
      <add input="{REQUEST_FILENAME}" matchType="IsFile" negate="true" />
    </conditions>
    <action type="Rewrite" url="api.asp" appendQueryString="true" />
  </rule>

  <!-- 其余路径 -> index.asp 前台入口 -->
  <rule name="FastAspHome" stopProcessing="true">
    <match url="^(.+)$" />
    <conditions>
      <add input="{REQUEST_FILENAME}" matchType="IsFile" negate="true" />
      <add input="{REQUEST_FILENAME}" matchType="IsDirectory" negate="true" />
    </conditions>
    <action type="Rewrite" url="index.asp" appendQueryString="true" />
  </rule>
</rules>
```

- 先匹配 `admin` / `api` 前缀，其余回落前台入口；规则只转发到对应入口脚本，原始路径由框架从 `REQUEST_URI` 还原；
- 多入口隐藏时，`admin` / `api` 前缀与应用段保持一致；若关闭了 `appPrefix`，前缀规则需相应调整；
- 若所有端都走统一 `index.asp` 前端控制器（由路径首段识别应用），用上面单条 `FastAspFrontController` 规则即可，无需拆分入口。

### 仓库自带 web.config：安全拦截 + 前缀分发

仓库根目录的 `web.config` 已包含完整规则，按从上到下顺序：

| 规则 | 作用 |
| --- | --- |
| `BlockSource` | `^/(core\|apps\|extensions\|tests)` 源码目录请求 → 转发 `deny.asp` |
| `BlockRuntime` | `^/public/(data\|logs\|cache\|session)` 运行时数据目录 → 转发 `deny.asp` |
| `BlockSensitive` | `.mdb / .ldb / .db / .sqlite / .log / .ini / .ascx / .cs / .vb` 敏感扩展名 → 转发 `deny.asp` |
| `FastAspAdmin` / `FastAspApi` / `FastAspHome` | 按前缀分发到 `admin.asp` / `api.asp` / `index.asp` |

`deny.asp` 是独立落地页（不依赖框架），统一返回 **404**，不泄露资源是否存在。`web.config` 同时通过 `httpProtocol` 下发安全响应头：`X-Content-Type-Options: nosniff`、`X-Frame-Options: SAMEORIGIN`、`Referrer-Policy: strict-origin-when-cross-origin`、`X-XSS-Protection: 1; mode=block`。

:::note 为什么不用 Request Filtering
部分 IIS 环境未安装 Request Filtering 模块，`<requestFiltering>` / `<denyUrls>` 配置节会直接触发 **500.19**。仓库方案改用 URL Rewrite 拦截，兼容性更好；若你的 IIS 已装 Request Filtering，也可自行叠加 `requestFiltering` 规则做双保险。
:::

### IIS：404 转发（无 URL Rewrite 模块）

未安装 URL Rewrite 模块时，可利用 IIS 自定义 404 错误做前端控制器转发：

1. IIS 站点 → **错误页** → 编辑 **404** 行为，选择「执行 URL」；
2. 执行 URL 填写 `/index.asp`；
3. 原始缺失路径由 IIS 以 `404;http://host/原始路径?查询串` 形式放进查询串，框架按 `404;https?://` 前缀解析还原路径。

### ASPPY 参考引擎

在 ASPPY（Python 跨平台参考引擎）下开发时，**无需额外重写配置**：引擎对带后缀的美化路径（如 `/home/Article/index.html`）会自动回退到默认入口脚本，再交由框架路由解析。

- 若前置代理下发了 `X_REWRITE_URL` 请求头，框架优先读取 `HTTP_X_REWRITE_URL`；
- 裸入口模式 `/index.asp/home/Article/show/4.html`、`/api.asp/User/show/2.html` 同样直接可用。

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
```

视图模板使用 URL 助手 `U()`：

```asp
<a href="<%= U("Article/show", { id: a.id }) %>"><%= e(a.title) %></a>
<a href="<%= U("Index/form") %>">表单演示</a>
```

### 反向匹配路由（按别名生成美化链接）

`buildUrl` / `U()` 生成链接时，会先按传入的 **控制器/动作** 在 `routeMap` 中**反向查找**已定义的路由别名，命中则生成美化路径，而不是原始的控制器/动作路径：

1. **精确别名优先**：路径中无 `:占位符` 的映射先匹配；
2. **参数化模式**：`article/detail/:id` 这类模式，用 `params` 中同名参数替换占位段；
3. **未命中回落**：找不到对应映射时，才按 `控制器/动作` 拼原始路径。

示例（沿用上面的 `routeMap`）：

| 调用 | 命中映射 | 生成 URL |
| --- | --- | --- |
| `U("Index/about")` | `"about": "Index/about"` | `/index.asp/home/about.html` |
| `U("Index/form")` | `"form": "Index/form"` | `/index.asp/home/form.html` |
| `U("Article/show", { id: 4 })` | `"article/detail/:id": "Article/show"` | `/index.asp/home/article/detail/4.html` |
| `U("Article/index")` | 无映射（回落原始路径） | `/index.asp/home/Article/index.html` |

反向规则说明：

- 占位参数按**名字**匹配：模式 `:id` 取 `params.id`，模式 `:name` 取 `params.name`；
- 已被模式消费的参数不再进入查询串；未被消费的多余参数作为查询串追加；
- 参数化模式所需占位参数缺失（空值）时，该模式不可反向，自动回落原始控制器/动作路径；
- 映射值带应用段（如 `admin/Index/index`）在反向时会自动剥离应用前缀。

### 隐藏入口脚本名（`hideEntry`）

默认情况下生成的链接会带上入口脚本名（`index.asp` / `admin.asp` / `api.asp`）。在 `route.asp` 中开启 `hideEntry: true` 后，生成 URL 不再包含 `.asp` 入口，对外暴露纯美化路径：

```js
/* apps/home/route.asp */
RouteConfig = {
    hideEntry: true,
    urlSuffixOut: ".html",
    routeMap: { "about": "Index/about" }
};
```

| 调用 | `hideEntry: false`（默认） | `hideEntry: true`（隐藏入口） |
| --- | --- | --- |
| `U("Index/about")` | `/index.asp/home/about.html` | `/home/about.html` |
| `U("Article/show", { id: 4 })` | `/index.asp/home/article/detail/4.html` | `/home/article/detail/4.html` |
| 后台 `U("Index/index")` | `/admin.asp/admin/Index/index.html` | `/admin/Index/index.html` |

> **注意**：隐藏入口只是「生成链接时去掉脚本名」，浏览器访问该美化路径时，必须由 Web 服务器（URL Rewrite / 404 转发）把请求内部转发到对应前端控制器入口，框架本身无法在服务端去掉脚本名。重写规则见下文 [美化 URL 重写](#美化-url-重写)。

### `buildUrl(path, params)` 规则

- `path` 为 `控制器/动作`；
- 反向命中路由后，命名参数替换占位段；未命中时路径段未填满（少于 4 段），参数依次拼进路径段，超出部分作为查询串；
- **`page` / `p` 分页参数默认进查询串**（`pageMode: "query"`，保证 `?page=N` 链接稳定）；配置 `pageMode: "path"` / `"dash"` 后，`page` 参数改为并入路径（见 [分页路由](#分页路由)），第 1 页省略页码段；
- 自动带上当前应用段；入口固定绑定应用（`fixedApp`）时省略应用段；`hideEntry: false` 时附带入口脚本名，`true` 时省略；
- 生成结果为**站点绝对路径**（以 `/` 开头，如 `/index.asp/home/article/detail/4.html`），不会被浏览器按当前目录叠加；子目录部署时在配置 `baseUrl`（如 `/subdir`）即可；
- 配置 `appPrefix: false` 可关闭 URL 中的应用段。

## 分页路由

默认分页地址为查询串形态 `?page=2`。在 `route.asp` 中配置 `pageMode` 后，分页页码可并入路径，链接由 `buildUrl()` / `paginate()` 自动生成，无需改控制器代码：

```js
/* apps/home/route.asp */
RouteConfig = {
    urlSuffix: "html,htm,shtml",
    urlSuffixOut: ".html",
    pageMode: "path",   // query（默认）/ path / dash
    pageKey: "page"     // 路径分页段名，默认 page
};
```

| `pageMode` | 生成的分页链接 | 说明 |
| --- | --- | --- |
| `query`（默认） | `/home/User/index.html?page=2` | 兼容旧行为，页码走查询串 |
| `path` | `/home/User/index/page/2.html` | 页码作为独立路径段，`/page/N` |
| `dash` | `/home/User/index-page-2.html` | 页码与动作名用 `-page-N` 连接 |

行为约定：

- **第 1 页省略页码段**：`U("User/index", { page: 1 })` 生成 `/home/User/index.html`（规范首页 URL），`page > 1` 才附加页码；
- **解析顺序**：框架在 `routeMap` 映射之前剥离页码段，所以 `/index/page/2.html` 与 `/index.html` 命中同一控制器/动作；参数化路由同样适用（`/home/article/detail/5/page/2.html` → `Article/show`，`id=5`，`page=2`）；
- **查询串优先**：路径页码会作为 `page` 参数的默认值写入请求对象，`?page=N` 查询串仍可覆盖（`/index/page/2.html?page=1` 取第 1 页）；
- **非法页码降级**：`/index/page/abc.html`、`/index/page/0.html` 不剥离页码段，按原路径分发（通常为 404 或落到动作参数）；
- 控制器无需改动，仍用 `this.req.int("page", 1)` 与 `this.paginate(total, 10)`；`route.page` 记录当前路径页码，可通过 `routeInfo().page` 读取；
- `pageMode` 仅影响 `page` 参数；`p` 仍走查询串；`dash` 模式与 `urlSuffixOut` 叠加后为 `index-page-2.html`；
- **与别名冲突时改 `pageKey`**：`path` 模式下末尾 `/<pageKey>/<数字>` 会被优先识别为页码（先于 `routeMap` 匹配），若已有类似 `"page/:slug": "Page/view"` 且 slug 可能是纯数字的别名，请把 `pageKey` 改为 `p` 或其他不冲突的段名，或避免该别名接收纯数字。

## 查询参数键名

可在 `route.asp` 中修改：

```js
RouteConfig = {
    controllerKey: "c",   // 控制器参数名
    actionKey: "a",      // 动作参数名
    groupKey: "g"        // 分组参数名
};
```
