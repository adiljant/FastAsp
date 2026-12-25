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
            /* 演示账号 admin / 123456：口令以加盐哈希存储，Hash.password_verify 恒定时间比对，
               不再明文比对。生产环境应改为从用户模型读取哈希校验。 */
            var auth = this.config("adminAuth") || {};
            if (name === auth.user && Hash.password_verify(pwd, auth.passHash)) {
                FA_Session("AdminLogin", "1");
                FA_Session("AdminUser", name);
                Security.resetToken();   /* 登录后重置 CSRF 令牌，防会话固定 */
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
