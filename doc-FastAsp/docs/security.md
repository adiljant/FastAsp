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

## 安全清单

FastAsp 提供的是**基础防护**，上线前仍需自查：

- [ ] 所有输出到页面的内容经过 `e()` 转义；
- [ ] 数值参数使用 `intSafe` / `req.int()`；
- [ ] SQL 字符串值经过 `escape`，不拼接未过滤输入；
- [ ] 上传限制扩展名、大小，目录不可执行脚本；
- [ ] 关键写操作校验 CSRF Token；
- [ ] 密码使用哈希存储，不明文比较；
- [ ] 关闭调试模式（`debug: false`），避免错误信息泄露。
