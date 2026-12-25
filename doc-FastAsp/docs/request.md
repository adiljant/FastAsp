---
sidebar_position: 7
slug: /request
---

# Request 请求对象

控制器中通过 `this.req` 访问。

## 参数读取

| 方法 | 说明 |
| --- | --- |
| `get(name, def)` | 读取查询参数 `QueryString`，空值返回 `def` |
| `post(name, def)` | 读取表单参数 `Form` |
| `param(name, def)` | 混合取值：优先 POST 表单，其次 JSON 请求体，最后 GET |
| `input(name, def)` | `param` 别名 |
| `int(name, def)` | 读取并转为整型（安全转换） |
| `clean(name, def)` | 读取并做 XSS 清洗 |
| `query()` | 全部 GET 参数对象 |
| `form()` | 全部 POST 参数对象 |
| `all()` | 全部参数对象（GET 合并 POST） |
| `only(keys)` | 只取指定键的参数对象 |
| `except(keys)` | 排除指定键后的参数对象 |
| `session(key, value?)` | Session 读写；`session({k:v})` 批量写，`null` 删除 |

```js
var name = this.req.param("username");
var age  = this.req.int("age");
var page = this.req.get("page", 1);

var data   = this.req.all();
var safe  = this.req.only(["username", "email"]);
var filter = this.req.except(["password"]);
var login = this.req.session("AdminLogin");
```

## Cookie / Server / Header

| 方法 | 说明 |
| --- | --- |
| `cookie(name)` | 读取 Cookie |
| `server(name)` | 读取 Server 变量，如 `REMOTE_ADDR`、`HTTP_REFERER` |
| `header(name)` | 读取请求头（自动补 `HTTP_` 前缀，忽略大小写与连字符） |

```js
var ua = this.req.header("User-Agent");
var referer = this.req.server("HTTP_REFERER");
```

## 请求方法与类型判断

| 方法 | 说明 |
| --- | --- |
| `method()` | 请求方法（大写：GET / POST / PUT / DELETE…），支持 `_method` 隐藏域与 `X-HTTP-Method-Override` 覆盖 |
| `isGet()` | 是否 GET |
| `isPost()` | 是否 POST |
| `isPut()` | 是否 PUT |
| `isDelete()` | 是否 DELETE |
| `isOptions()` | 是否 OPTIONS |
| `isHead()` | 是否 HEAD |
| `isAjax()` | 是否 Ajax（`X-Requested-With: XMLHttpRequest`） |
| `isJson()` | 是否 JSON 请求（`Content-Type: application/json`） |
| `isHttps()` | 是否 HTTPS |

## URL 与客户端信息

| 方法 | 说明 |
| --- | --- |
| `uri()` | 完整请求 URI |
| `pathInfo()` | PATH_INFO |
| `referer()` | 来源页 |
| `userAgent()` | 浏览器标识 |
| `ip()` | 客户端 IP；仅当 `REMOTE_ADDR` 命中 `security.trustedProxies` 时才信任转发头 |

### ip() 与可信代理

`ip()` 默认返回 `REMOTE_ADDR`。只有直连来源在 `security.trustedProxies` 名单内时，才依次读取 `X-Forwarded-For`（取第一段）、`X-Real-IP`、`Client-IP`，并做格式校验：

```js
/* apps/<app>/Conf/Config.asp：前置 Nginx / 负载均衡在 127.0.0.1 与 10.0.0.0/8 */
security: { xss: true, csrf: true, trustedProxies: ["127.0.0.1", "10.0.0.0/8"] }
```

> 不配置 `trustedProxies` 时转发头一律忽略，客户端无法通过伪造 `X-Forwarded-For` 冒充 IP 绕过限流 / IP 白名单。名单支持精确 IP、通配（`192.168.*`）与 CIDR。

## JSON 请求体

`Content-Type: application/json`（或 `text/json`）的 POST / PUT / PATCH 请求，框架经 `Request.BinaryRead` 读取原始体并用内置 `Json` 解析（递归下降解析器，不使用 `eval`），结果缓存、只读一次：

| 方法 | 说明 |
| --- | --- |
| `jsonBody()` | 取解析后的 JSON 对象；非 JSON 请求或解析失败返回 `null` |

`param(name)` 按 **POST 表单 → JSON 体 → GET** 的顺序取值；`all()` 合并 GET + POST 后，用 JSON 体补齐缺失键（`only / except` 基于 `all()`）。`post()` 只读表单 / multipart 字段，不读 JSON 体。因此 API 客户端直接提交 JSON 即可：

```js
/* POST /api/User/save  Content-Type: application/json  {"name":"tom","age":20} */
var name = this.req.param("name");   // "tom"
var body = this.req.jsonBody();      // { name: "tom", age: 20 }
```

> Classic ASP 的 `Request.Form` 本身不解析 JSON 体；框架在访问 Form 集合之前先完成 BinaryRead，避免 ASP 0206 错误。multipart 上传同理自动解析，见 [上传类](./upload)。

## 上传文件

| 方法 | 说明 |
| --- | --- |
| `file(name)` | 按表单名取文件项；多文件返回数组，未找到返回 `null` |
| `files()` | 全部文件项数组 |

```js
var up = this.req.uploader;
if (up.files.length > 0) {
    var f = up.file("avatar");
}
```

详细用法见 [上传类](./upload)。

## 安全建议

- 数值参数优先用 `req.int()` 或 `Security.intSafe()`；
- 输出到页面时用视图 `e()` 转义，不要直接拼接用户输入；
- 写库前通过模型基类的 `db.escape()` 转义。
