---
sidebar_position: 13
slug: /security
---

# 安全组件

`Security` 全局对象提供基础安全能力。

## HTML 输出编码

### htmlEncode(str)

转义 `& < > " '`，视图输出用户内容时优先使用：

```js
Security.htmlEncode("<script>");
// &lt;script&gt;
```

视图中直接用助手 `e()`：

```asp
<%= e(user.name) %>
```

### htmlDecode(str) / stripTags(str)

- `htmlDecode`：还原实体编码；
- `stripTags`：去除全部 HTML 标签。

## XSS 清洗

### xssClean(str)

删除脚本块、事件属性（`onclick` 等）、`javascript:` / `vbscript:` 伪协议、`iframe/object/embed` 与注释：

```js
var safe = Security.xssClean(userBio);
```

Request 的 `clean(name)` 方法内部即调用该方法；`security.xss: false` 时 `clean()` 不做清洗原样返回。注意框架**不会**自动清洗全部入参，输出到页面的内容一律用 `e()` 转义。

## SQL 安全

### sqlEscape(v, driver)

单引号双写；当 `driver` 为 `"MYSQL"` 时额外转义反斜杠与控制字符（`\`、`\0`、`\n`、`\r`、`\x1a`）。`FastDb.escape()` 与 `FastAccess.rights()` 均已自动透传当前驱动类型：

```js
"'" + Security.sqlEscape(name, "MYSQL") + "'"
```

### sqlSafe(v, driver)

在 `sqlEscape(v, driver)` 基础上剥离 NUL 字节，用于参数值场景。

### intSafe(v)

强制整型转换，用于 id 等数值参数，从根源杜绝注入：

```js
var id = Security.intSafe(this.req.param("id"));
```

## CSRF Token

| 方法 | 说明 |
| --- | --- |
| `token()` | 取 / 生成 CSRF Token（存 Session） |
| `field()` | 输出隐藏域 HTML（字段名 `_csrf`） |
| `checkCsrf(tokenValue)` | 校验提交的 Token 是否一致 |
| `resetToken()` | 销毁旧令牌并生成新令牌；**登录成功后调用，防会话固定** |

### 写操作自动校验（中间件）

`security.csrf` 开启（默认）时，框架对 **POST / PUT / PATCH / DELETE** 请求在动作执行前自动校验：

1. Access 启用且 `access.token: true`：**严格**按当前 `控制器/动作` 校验隔离令牌（`_token`），不再静默回退到全局 `_csrf`；
2. 未开启 `access.token` 时校验全局令牌：`req.param("_csrf")` 或请求头 `X-CSRF-Token` / `X-Token`（**JSON 写请求**用请求头携带）；
3. 失败直接返回 **403 JSON** `{ code: 403, msg: "CSRF 校验失败，请刷新页面重试" }`，动作不执行。

因此所有写表单必须输出隐藏域，AJAX 写请求必须携带令牌：

```asp
<form method="post" action="<%= U("Index/submit") %>">
    <%= Sec.field() %>
</form>
```

```js
/* AJAX：请求头或表单字段携带令牌（X-CSRF-Token / X-Token 头与 _csrf 字段等价） */
var token = Security.token();

// fetch / XHR 示例
// headers: { "X-CSRF-Token": token, "Content-Type": "application/json" }
```

关闭自动校验（如纯 Token 鉴权的 API 应用）：`security: { csrf: false }`。

### 控制器内手动校验（补充场景）

```js
if (!Security.checkCsrf(this.req.post("_csrf"))) {
    this.error("表单已过期，请刷新重试");
    return;
}
```

> 需要按动作隔离、带有效期、一次性消费的令牌，使用 [权限控制 Access](./access) 的 `token() / checkToken()`；表单也可直接在验证器里配 `csrf` 规则自动校验（见 [表单验证](./validation)）。

### 登录与会话固定

登录成功后重置令牌，避免攻击者预先种入的会话 / 令牌被复用：

```js
if (Hash.password_verify(pwd, stored)) {
    FA_Session("AdminLogin", "1");
    Security.resetToken();   // 重置 CSRF 令牌
    this.redirect(this.router.buildUrl("Index/index"));
}
```

## 密码哈希（Hash）

`Hash` 全局对象提供摘要与口令哈希；控制器 / 模型 / 公共函数可直接使用，全局助手 `md5()` / `password_hash()` / `password_verify()` 等价代理。

### API 一览

| 方法 | 说明 |
| --- | --- |
| `Hash.md5(str)` | RFC 1321 MD5，输出 32 位小写十六进制（UTF-8 编码） |
| `Hash.password_hash(plain)` | 随机加盐哈希，产出自描述存储串 `$fa$<salt>$<digest>`，可直接入库 |
| `Hash.password_verify(plain, stored)` | 恒定时间比对，校验明文是否匹配；兼容历史纯 MD5 存储 |
| `Hash.randomSalt(len)` | 生成随机盐（默认 16 位字母数字） |
| `Hash.hashEqual(a, b)` | 恒定时间字符串比对，降低时序侧信道风险 |

### 注册 / 登录示例

```js
/* 注册：入库的是哈希串，不存明文 */
var stored = Hash.password_hash(this.req.post("password"));
this.model("User").insert({ username: name, password: stored });

/* 登录：取库中哈希串校验，不做明文比对 */
var row = this.model("User").where("username", name).find();
if (!row || !Hash.password_verify(this.req.post("password"), row.password)) {
    this.error("账号或密码错误");
    return;
}
```

全局助手等价写法：

```js
var stored = password_hash(plain);
var ok = password_verify(plain, stored);
var sign = md5(salt + plain);
```

### 存储格式说明

`password_hash` 产出形如 `$fa$eRVXFldbBCHg0j0e$7c7cff7b…`：

- `$fa$`：算法标识前缀；
- 第二段：本次随机生成的盐；
- 第三段：两轮 MD5 派生摘要（盐 + 明文混合）。

`password_verify` 识别 `$fa$` 前缀后按盐重新派生比对；若库里是历史纯 MD5（无前缀），会回退到直接比对 MD5，方便旧数据平滑迁移。

> 经典 ASP 环境无法使用 PHP 的 bcrypt / argon2，本模块以 MD5 加盐多轮派生作为可落地替代；安全要求极高的站点，建议在可扩展层接入更强的系统 / COM 加密组件。MD5 本身仅用于摘要、缓存键、签名等场景，**口令不要直接存裸 MD5**。

## 动作黑名单与 URL 拦截

- **动作黑名单**：基类方法（`session / cookie / cache / redirect / display / json / success / error / assign / model / config / beforeAction` 等）、`_` 前缀名、`constructor / prototype / toString` 等原型成员一律不能作为路由动作调用，命中返回 **404**。这杜绝了 `?a=redirect&id=http://evil.com` 这类借基类方法做开放重定向、`?a=session` 探测会话的攻击面；
- **URL 拦截**：仓库 `web.config` 用 URL Rewrite 把 `core / apps / extensions / tests` 源码目录、`public/data|logs|cache|session` 运行时数据、`.mdb / .log / .ini` 等敏感扩展名，以及根下 / 站点内的 `.md / .txt / .zip / .py / .json / .bak` 等非发布文件统一转发到 `deny.asp` 返回 404，并下发安全响应头（nosniff / SAMEORIGIN / Referrer-Policy 等），详见 [路由](./routing#仓库自带-webconfig安全拦截--前缀分发)；部署清单应排除 `FRAMEWORK-*.md`、`tests/`、`*.py`；
- **伪造路由头**：`X-Rewrite-URL` 请求头默认不采信（`route.trustRewriteHeader: false`），仅信任服务端 `UNENCODED_URL` / `REQUEST_URI`；
- **路径越界**：`F.mapPath` 拒绝 `..` 段，`res.download` 规范化物理路径后做根目录边界比对，越界返回 403；
- **随机源**：`F.randomToken / randomStr / randomNum / randomFromCharset`、`Hash.randomSalt`、`Captcha` 码值统一走 `Scriptlet.TypeLib` GUID 熵池 + 拒绝采样，不使用 `Math.random`；
- **可信代理**：`req.ip()` 仅在 `security.trustedProxies` 命中时信任转发头，防伪造 IP 绕过限流与 IP 白名单，见 [Request](./request#ip-与可信代理)。

## 安全清单

FastAsp 提供的是**基础防护**，上线前仍需自查：

- [ ] 所有输出到页面的内容经过 `e()` 转义；
- [ ] 数值参数使用 `intSafe` / `req.int()`；
- [ ] SQL 字符串值经过 `escape`，不拼接未过滤输入；
- [ ] 上传限制扩展名、大小，目录不可执行脚本；
- [ ] 所有写表单带 `Sec.field()` / `tokenField()` 隐藏域，AJAX 携带令牌；
- [ ] 密码使用哈希存储（`password_hash`），不明文比较；登录后 `resetToken()`；
- [ ] 关闭调试模式（`debug: false`），避免错误信息泄露；
- [ ] 部署仓库 `web.config`（URL Rewrite 拦截 + 安全响应头），确认源码 / 数据目录外部访问为 404；
- [ ] 公网部署开启 `throttle`，登录等敏感接口另加 `FastThrottle.check`；
- [ ] 有反向代理时正确配置 `security.trustedProxies`；
- [ ] 对 Cookie 安全属性有要求或多机部署时，会话切换 `session.driver: "file"`；
- [ ] 更换后台演示账号口令（`adminAuth`），生产改为用户模型校验。
