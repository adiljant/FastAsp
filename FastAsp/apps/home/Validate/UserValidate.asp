/* ==========================================================================
 * home / User 验证器（独立验证器，ThinkPHP 风格）
 * 目录：apps/<应用>/Validate/，框架自动加载并注册到 FastAsp.validators
 * 结构：rule 规则 / message 类级消息 / scene 场景
 * 控制器调用：
 *   var v = this.validate("User");
 *   if (!v.check(this.req.all(), "register")) { this.error(v.firstError()); return; }
 * ========================================================================== */

UserValidate = {

    rule: {
        username:  { required: true, minlength: 3, maxlength: 20, label: "用户名" },
        email:     { required: true, email: true, label: "邮箱" },
        homepage:  { url: true, label: "个人主页" },
        password:  { required: true, minlength: 6, label: "密码" },
        confirm:   { required: true, confirm: "password", label: "确认密码" },
        mobile:    { mobile: true, label: "手机号" }
    },

    /* 类级自定义消息：键为 "字段.规则名"，覆盖默认提示 */
    message: {
        "username.required": "请填写用户名",
        "email.required": "请填写邮箱"
    },

    /* 场景：同一验证器在不同提交场景下只校验指定字段 */
    scene: {
        form:     ["username", "email", "homepage"],
        register: ["username", "email", "password", "confirm", "mobile"],
        login:    ["username", "password"]
    }
};

FastAsp.validators.User = UserValidate;
