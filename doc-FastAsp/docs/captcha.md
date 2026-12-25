---
sidebar_position: 14
slug: /captcha
---

# 验证码

`Captcha` 模块输出纯 SVG 验证码（不依赖 AspJpeg / GDI 等第三方组件），码值存入 Session，校验通过后一次性销毁，防止重放。

字符以**笔划骨架线段**渲染（10×14 归一化网格字模，`<line>` / `<path>` 绘制），SVG 源码中**不出现明文字符**（无 `<text>` 节点），直接查看页面源码读不到验证码，也提高机器识别成本。

## 接入页面

表单中放入验证码输入框与图片，图片地址为站点根目录的 `captcha.asp`：

```asp
<p>
    验证码：<input type="text" name="captcha" style="width:90px" />
    <img src="/captcha.asp"
         onclick="this.src='/captcha.asp?_='+Math.random()"
         alt="点击刷新验证码" />
</p>
```

点击图片通过追加随机参数刷新，避免浏览器缓存旧图。

## 控制器校验

```js
submit: function () {
    if (!this.checkCaptcha(this.req.post("captcha"))) {
        this.error("验证码错误，请刷新后重试");
        return;
    }
    // 后续业务……
}
```

也可直接调用全局对象：

```js
if (!Captcha.check(this.req.post("captcha"))) { /* 失败 */ }
```

校验不区分大小写；每次 `check` 无论成败都会清除 Session 中的码值，需重新刷新图片。

## 验证码配置

`captcha` 分组：

```js
AppConfig = {
    captcha: {
        length: 4,                                  // 字符位数
        width: 120,                                 // 图片宽度
        height: 40,                                 // 图片高度
        charset: "ABCDEFGHJKLMNPQRSTUVWXYZ23456789",
        sessionKey: "FastAspCaptcha",               // Session 键名
        expire: 600                                 // 预留（秒）
    }
};
```

## 模块方法

| 方法 | 说明 |
| --- | --- |
| `Captcha.generate()` | 取当前码；不存在则生成并写入 Session |
| `Captcha.check(input)` | 校验输入（不区分大小写），通过后销毁码值 |
| `Captcha.image()` | 输出 SVG 图片并结束响应（`captcha.asp` 入口调用） |

## 说明

- SVG 验证码为现代浏览器原生支持；老旧 IE8 以下需另行评估；
- 验证码仅防机器批量提交，不能替代权限控制与限流；
- 生产环境建议配合 CSRF Token 一并校验。
