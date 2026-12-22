/* ==========================================================================
 * admin / Index 控制器：继承 FastAuthController，登录守卫由基类统一处理
 * 子类只需声明 sessionKey 与免登录动作白名单，无需重复写登录判断
 * ========================================================================== */

IndexController = FastAuthController.extend({

    /* 后台会话键；login / logout 免登录 */
    sessionKey: "AdminLogin",
    guestActions: ["login", "logout"],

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
