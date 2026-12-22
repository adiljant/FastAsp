/* ==========================================================================
 * home / Index 控制器
 * 动作：index 首页 / about 关于 / form 表单演示 / submit 提交（验证+上传）
 * ========================================================================== */

IndexController = FastController.extend({

    /* 读取并清除 Flash 提示 */
    _flash: function () {
        var raw = FA_Session("FastAspFlash");
        if (!raw) return null;
        FA_Session("FastAspFlash", null);
        return Json.parse(raw);
    },

    index: function () {
        this.assign("title", "FastAsp 首页");
        this.assign("flash", this._flash());
        this.assign("year", new Date().getFullYear());
        this.display("Index/index");
    },

    about: function () {
        this.assign("title", "关于 FastAsp");
        this.assign("flash", this._flash());
        this.display("Index/about");
    },

    /* 表单页（GET 展示） */
    form: function () {
        this.assign("title", "表单验证与上传演示");
        this.assign("flash", this._flash());
        this.display("Index/form");
    },

    /* 表单提交（POST）：验证 -> 上传 -> 跳转 */
    submit: function () {
        var v = this.validate({
            username: { required: true, minlength: 3, maxlength: 20, label: "用户名" },
            email: { required: true, email: true, label: "邮箱" },
            homepage: { url: true, label: "个人主页" }
        });

        if (!v.check(this.req.all())) {
            this.error(v.firstError());
            return;
        }

        /* 验证码校验 */
        if (!this.checkCaptcha(this.req.post("captcha"))) {
            this.error("验证码错误，请刷新后重试");
            return;
        }

        /* 处理上传（表单 enctype="multipart/form-data"） */
        var up = this.req.uploader;
        var fileInfo = null;
        if (up.files.length > 0) {
            if (up.error) { this.error(up.error); return; }
            up.save("avatar");
            var f = up.file("avatar");
            fileInfo = (f instanceof Array) ? f[0] : f;
        }

        FA_Session("FastAspFlash", Json.stringify({
            type: "success",
            msg: "提交成功，欢迎 " + this.req.post("username") + (fileInfo ? "，头像已上传" : "")
        }));
        this.redirect(this.router.buildUrl("Index/form"));
    }
});
