---
sidebar_position: 11
slug: /validation
---

# 表单验证

FastAsp 提供两种写法：**独立验证器**（推荐，ThinkPHP 风格，规则与控制器分离）和**内联规则**（简单表单直接写在控制器里）。

## 独立验证器（推荐）

验证器位于 `apps/<应用>/Validate/` 目录，框架自动加载并注册到 `FastAsp.validators`：

```
apps/home/
└── Validate/
    └── UserValidate.asp
```

### 验证器结构

`rule` 定义字段规则，`message` 定义类级自定义提示，`scene` 定义场景（同一验证器在不同提交场景下只校验指定字段）：

```js
UserValidate = {

    rule: {
        username:  { required: true, minlength: 3, maxlength: 20, label: "用户名" },
        email:     { required: true, email: true, label: "邮箱" },
        password:  { required: true, minlength: 6, label: "密码" },
        confirm:   { required: true, confirm: "password", label: "确认密码" },
        mobile:    { mobile: true, label: "手机号" }
    },

    /* 类级自定义消息：键为 "字段.规则名"，覆盖默认提示 */
    message: {
        "username.required": "请填写用户名",
        "email.required": "请填写邮箱"
    },

    /* 场景：register / login 各自只校验列出的字段 */
    scene: {
        register: ["username", "email", "password", "confirm", "mobile"],
        login:    ["username", "password"]
    }
};

FastAsp.validators.User = UserValidate;
```

### 控制器调用

`this.validate("注册名")` 按名称取验证器，返回已绑定请求数据的 `Validator`；`check(data?, 场景?)` 执行校验：

```js
IndexController = FastController.extend({

    register: function () {
        var v = this.validate("User");
        if (!v.check(this.req.all(), "register")) {
            this.error(v.firstError());   // 或 v.errorString()
            return;
        }
        // 校验通过，继续业务……
    },

    login: function () {
        var v = this.validate("User");
        if (!v.check(this.req.all(), "login")) {
            this.error(v.firstError());
            return;
        }
    }
});
```

> 注册名对应 `FastAsp.validators` 的键，如 `User`；控制器内 `this.validate("User")`。

### 场景说明

- 不传场景：校验 `rule` 中的全部字段；
- 传场景：只校验 `scene[场景名]` 列出的字段；
- 场景中未列出的字段，即使为空也不参与校验。

## 内联规则（简单场景）

表单很简单时，也可直接把规则对象传给 `this.validate`（兼容旧写法）：

```js
submit: function () {
    var v = this.validate({
        username: { required: true, minlength: 3, label: "用户名" },
        email:    { required: true, email: true, label: "邮箱" }
    });
    if (!v.check(this.req.all())) {
        this.error(v.firstError());
        return;
    }
}
```

## 规则一览

| 规则 | 类型 | 说明 |
| --- | --- | --- |
| `required` | `true/false` | 必填 |
| `email` | `true/false` | 邮箱格式 |
| `url` | `true/false` | URL 格式（http/https） |
| `int` | `true/false` | 整数 |
| `number` | `true/false` | 数字 |
| `min` | 数值 | 数值最小值 |
| `max` | 数值 | 数值最大值 |
| `length` | 数值 | 固定长度 |
| `minlength` | 数值 | 最小字符长度 |
| `maxlength` | 数值 | 最大字符长度 |
| `in` | 数组 | 取值范围 |
| `regex` | 正则 / 字符串 | 自定义正则 |
| `same` / `confirm` | 字段名 | 与另一字段一致（如确认密码） |
| `mobile` | `true/false` | 中国大陆手机号 |
| `alpha` | `true/false` | 只能含字母、数字、下划线 |
| `between` | 数组 `[min, max]` | 数值区间 |
| `csrf` | `true/false` | CSRF 令牌校验；优先取数据中的 `_csrf` 字段，否则取当前字段值 |
| `captcha` | `true/false` | 图形验证码校验（不区分大小写，通过后立即销毁） |
| `label` | 字符串 | 字段中文名，用于错误提示 |
| `message` | 字符串 | 单条自定义错误消息（覆盖默认） |

### 规则示例

```js
{
    password:  { required: true, minlength: 6, label: "密码" },
    confirm:   { required: true, confirm: "password", label: "确认密码" },
    mobile:    { mobile: true, label: "手机号" },
    role:      { in: ["admin", "editor", "guest"], label: "角色" },
    nickname:  { alpha: true, label: "昵称" },
    age:       { int: true, between: [18, 60], label: "年龄" },
    _csrf:     { csrf: true, label: "表单令牌" },
    captcha:   { captcha: true, label: "验证码" }
}
```

## 验证器 API

| 成员 | 说明 |
| --- | --- |
| `check(data?, scene?)` | 执行校验；可传数据与场景名，返回 `true` 通过，`false` 有错误 |
| `passes()` | 是否通过 |
| `firstError()` | 第一条错误消息 |
| `errorString(sep)` | 全部错误拼接，默认分隔 `；` |
| `errors` | 错误消息数组 |

## 提示文案

默认中文提示，可用 `label` 替换字段名：

```
用户名 不能为空
邮箱 邮箱格式不正确
年龄 必须为整数
年龄 不能大于 120
```

单条规则自定义消息：

```js
username: { required: true, message: "请填写用户名" }
```

验证器文件内用 `message` 映射做统一覆盖：

```js
message: { "username.required": "请填写用户名" }
```

## CSRF 与验证码规则

`csrf` 与 `captcha` 属于安全类校验，**不受"非必填为空跳过"影响**，配置即校验：

```js
rule: {
    _csrf:   { csrf: true, label: "表单令牌" },
    captcha: { captcha: true, label: "验证码" }
}
```

- `csrf`：令牌优先读提交数据里的 `_csrf` 字段（对应 `Security.field()` 输出的隐藏域）；取不到再用当前字段值比对 Session 中的令牌。
- `captcha`：当前字段值与 Session 中验证码比对，通过后立即销毁，防止重放。

自定义提示：

```js
message: {
    "_csrf.csrf": "表单令牌无效，请刷新页面重试",
    "captcha.captcha": "验证码错误"
}
```

> Access 启用后，也可在控制器里用 `this.access().checkToken(action)` 做按动作隔离的令牌校验，见 [权限控制 Access](./access)。

## 非必填字段

非必填且为空时，除 `required`、`csrf`、`captcha` 外的规则会自动跳过；如需"可选但填了就校验格式"，不要加 `required`。
