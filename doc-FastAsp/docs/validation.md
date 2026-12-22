---
sidebar_position: 11
slug: /validation
---

# 表单验证

## 快速使用

控制器中通过 `this.validate(rules)` 构建验证器，传入请求数据执行 `check()`：

```js
IndexController = FastController.extend({
    submit: function () {
        var v = this.validate({
            username: { required: true, minlength: 3, maxlength: 20, label: "用户名" },
            email:    { required: true, email: true, label: "邮箱" },
            age:      { int: true, min: 0, max: 120, label: "年龄" },
            homepage: { url: true, label: "个人主页" }
        });

        if (!v.check(this.req.all())) {
            this.error(v.firstError());   // 或 v.errorString()
            return;
        }
        // 校验通过，继续业务……
    }
});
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
| `label` | 字符串 | 字段中文名，用于错误提示 |
| `message` | 字符串 | 自定义错误消息（覆盖默认） |

## 规则示例

```js
{
    password:  { required: true, minlength: 6, label: "密码" },
    confirm:   { required: true, confirm: "password", label: "确认密码" },
    mobile:    { mobile: true, label: "手机号" },
    role:      { in: ["admin", "editor", "guest"], label: "角色" },
    nickname:  { alpha: true, label: "昵称" },
    age:       { int: true, between: [18, 60], label: "年龄" }
}
```

## 独立验证入口

除控制器 `this.validate(rules)` 外，也可直接实例化验证器：

```js
var v = new Validator(rules, this.req.all());
if (!v.check()) { this.error(v.firstError()); return; }
```

## 验证器 API

| 成员 | 说明 |
| --- | --- |
| `check(data)` | 执行校验；返回 `true` 通过，`false` 有错误 |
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

自定义单条消息：

```js
username: { required: true, message: "请填写用户名" }
```

## 非必填字段

非必填且为空时，除 `required` 外的规则会自动跳过；如需“可选但填了就校验格式”，不要加 `required`。
