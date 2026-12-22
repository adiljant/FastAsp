/* ==========================================================================
 * admin / Index 控制器：登录校验（Session 守卫）+ 后台首页 + 退出
 * ========================================================================== */

IndexController = FastController.extend({

    /* 动作前钩子：未登录访问非 login 动作时跳转登录页 */
    beforeAction: function () {
        var logged = FA_Session("AdminLogin");
        if (!logged && this.route.action !== "login") {
            this.redirect(this.router.buildUrl("Index/login"));
        }
    },

    index: function () {
        this.assign("title", "后台首页");
        this.assign("adminUser", FA_Session("AdminUser"));
        this.display("Index/index");
    },

    login: function () {
        if (this.req.isPost()) {
            var name = this.req.post("username");
            var pwd = this.req.post("password");
            /* 演示账号：admin / 123456；项目中应走模型校验 + 密码哈希 */
            if (name === "admin" && pwd === "123456") {
                FA_Session("AdminLogin", "1");
                FA_Session("AdminUser", name);
                this.redirect(this.router.buildUrl("Index/index"));
                return;
            }
            this.error("用户名或密码错误");
            return;
        }
        this.assign("title", "后台登录");
        this.display("Index/login");
    },

    logout: function () {
        FA_Session("AdminLogin", null);
        FA_Session("AdminUser", null);
        this.redirect(this.router.buildUrl("Index/login"));
    }
});
