---
sidebar_position: 8
slug: /response
---

# Response 响应对象

控制器中通过 `this.res` 访问。

## 输出与结束

| 方法 | 说明 |
| --- | --- |
| `write(str)` | 输出文本 |
| `end()` | 结束响应 |
| `setHeader(name, value)` | 添加响应头 |
| `contentType(ct, charset)` | 设置 Content-Type 与编码 |
| `status(code)` | 设置状态码，如 `"404 Not Found"` |

## JSON 响应

### json(data, code)

`data` 为对象时自动序列化；也可直接传字符串。

```js
this.res.json({ code: 1, msg: "ok", data: list });
this.res.json({ code: 404, msg: "不存在" }, "404 Not Found");
```

控制器内可直接用快捷方法 `this.json(data, code)`。

## 跳转

### redirect(url)

```js
this.res.redirect("/index.asp/Index/index");
```

自动过滤 URL 中的 CR / LF 字符，防止响应头注入。注意：基类方法 `redirect` 在动作黑名单内，不能通过 `?a=redirect` 从外部直接调用（返回 404），跳转目标应由服务端代码控制，不要直接透传用户输入。

## Cookie

### cookie(name, value, opts)

写入 Cookie；`cookie(name, null)` 删除；`cookie({ n: v, ... }, opts)` 批量写入。`opts` 见 [Cookie 选项](#cookie-选项)。

```js
this.res.cookie("visit", "1", { expires: 60, path: "/" });
this.res.cookie({ n1: "v1", n2: "v2" }, { expires: 120 });
```

### Cookie 选项

| 选项 | 说明 |
| --- | --- |
| `expires` / `expire` | 有效期（分钟）；`-1` 表示立即过期删除（两者等价，`expire` 为别名） |
| `path` | 路径，默认 `/` |
| `domain` | 域名 |
| `secure` | 是否仅 HTTPS 传输；**HTTPS 请求自动置 true** |
| `httponly` | 是否 HttpOnly，默认 `true` |
| `samesite` | `Lax`（默认）/ `Strict` / `None`；`None` 会强制 `Secure` |

Cookie 统一经 `F.writeCookie` 以 `Set-Cookie` 响应头写入（`Response.Cookies` 对象模型不支持 SameSite），默认输出形如：

```
Set-Cookie: visit=1; Path=/; Expires=...; HttpOnly; SameSite=Lax
```

> 若响应头已发送（先写了内容），自动回退 `Response.Cookies` 对象模型保证 Cookie 可用，但会丢失 SameSite 属性——写 Cookie 请尽量在任何输出之前。

## 文件下载

### download(filePath, suggestName)

```js
this.res.download("public/uploads/report.pdf", "报告.pdf");
```

自动设置 `Content-Disposition` 与文件大小；文件不存在返回 404。

下载路径限制在**站点根目录之内**：`F.mapPath` 拒绝含 `..` 段的相对路径，`download` 还会把物理路径规范化（折叠 `..`/`.`、统一斜杠）后与站点根比对，越界统一返回 **403** 且不输出文件（纯路径前缀比对可被 `..\` 绕过，已弃用）。

## 与控制器快捷方法的对应

| 控制器方法 | 等价 Response 调用 |
| --- | --- |
| `this.json(data, code)` | `res.json(data, code)` |
| `this.redirect(url)` | `res.redirect(url)` |
| `this.success / this.error / this.jump` | Ajax / JSON 走 `res.json`，否则渲染提示页（可选 URL 倒计时跳转）+ `res.end()` |
