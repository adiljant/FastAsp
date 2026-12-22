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

Request 的 `clean(name)` 方法内部即调用该方法。

## SQL 安全

### sqlEscape(v)

单引号双写（ACCESS / MSSQL / MySQL 通用）：

```js
"'" + Security.sqlEscape(name) + "'"
```

### sqlSafe(v)

在转义基础上剥离注释片段（`--`、`/* */`），用于参数值场景。

### intSafe(v)

强制整型转换，用于 id 等数值参数，从根源杜绝注入：

```js
var id = Security.intSafe(this.req.param("id"));
```

## CSRF Token

| 方法 | 说明 |
| --- | --- |
| `token()` | 取 / 生成 CSRF Token（存 Session） |
| `field()` | 输出隐藏域 HTML |
| `checkCsrf(tokenValue)` | 校验提交的 Token 是否一致 |

表单中输出：

```asp
<form method="post" action="<%= U("Index/submit") %>">
    <%= Sec.field() %>
</form>
```

控制器校验（关键写操作建议）：

```js
if (!Security.checkCsrf(this.req.post("_csrf"))) {
    this.error("表单已过期，请刷新重试");
    return;
}
```

> 需要按动作隔离、带有效期、一次性消费的令牌，使用 [权限控制 Access](./access) 的 `token() / checkToken()`；表单也可直接在验证器里配 `csrf` 规则自动校验（见 [表单验证](./validation)）。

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

## 安全清单

FastAsp 提供的是**基础防护**，上线前仍需自查：

- [ ] 所有输出到页面的内容经过 `e()` 转义；
- [ ] 数值参数使用 `intSafe` / `req.int()`；
- [ ] SQL 字符串值经过 `escape`，不拼接未过滤输入；
- [ ] 上传限制扩展名、大小，目录不可执行脚本；
- [ ] 关键写操作校验 CSRF Token；
- [ ] 密码使用哈希存储，不明文比较；
- [ ] 关闭调试模式（`debug: false`），避免错误信息泄露。
