/* ==========================================================================
 * FastAsp / Controller.asp
 * 控制器基类 + extend 继承助手
 * 业务控制器写法：
 *   IndexController = FastController.extend({
 *       index: function () { ... },
 *       show: function (id) { ... }
 *   });
 * ========================================================================== */

function FastController() {
    this.req = FastAsp.request;
    this.res = FastAsp.response;
    this.view = FastAsp.view;
    this.router = FastAsp.router;
    this.route = FastAsp.router.route;
    this.app = FastAsp.config.app;
    this.layout = null;   /* 控制器级布局覆盖，null 走配置默认布局 */
    this.authRules = null; /* 权限规则映射：{ action: 规则 / false / "*" }，交给 Access 守卫 */
}

/* Session 读写：session(key) 读 / session(key, value) 写 / session(key, null) 删 */
FastController.prototype.session = function (k, v) { return FA_Session(k, v); };

/* Cookie 读写：cookie(name) 读 / cookie(name, value, opts) 写 / cookie(name, null) 删 */
FastController.prototype.cookie = function (n, v, opts) { return FA_Cookie(n, v, opts); };

/* ---- 鉴权守卫 ---- */
/* 是否已登录（默认会话键 FastAspUid，可传自定义键如 AdminLogin） */
FastController.prototype.isLogin = function (sessionKey) {
    return !!FA_Session(sessionKey || "FastAspUid");
};

/* 读取当前登录标识（会话值） */
FastController.prototype.loginUser = function (sessionKey) {
    return FA_Session(sessionKey || "FastAspUid");
};

/* 要求登录：未登录跳转 loginUrl 并结束响应；返回是否通过 */
FastController.prototype.requireLogin = function (loginUrl, sessionKey) {
    var k = sessionKey || "FastAspUid";
    if (!FA_Session(k)) {
        if (loginUrl) this.res.redirect(loginUrl);
        this.res.end();
        return false;
    }
    return true;
};

/* Access 权限组件实例（配置 access.enabled 后可用） */
FastController.prototype.access = function () { return FastAsp.access; };

/* 只判断权限，不终止请求（模板 / 菜单显隐用） */
FastController.prototype.auth = function (rule) {
    return FastAsp.access ? FastAsp.access.auth(rule) : false;
};

/* 校验权限，不通过终止请求（401/403） */
FastController.prototype.checkAuth = function (rule, msg) {
    if (!FastAsp.access) return true;
    return FastAsp.access.check(rule, msg);
};

/* 缓存读写：cache(key) 读 / cache(key, value, ttl) 写 */
FastController.prototype.cache = function (k, v, ttl) {
    if (v === undefined) return Cache.get(k);
    Cache.set(k, v, ttl);
    return true;
};

/* 验证码校验 */
FastController.prototype.checkCaptcha = function (input) { return Captcha.check(input); };

/* 赋值到视图 */
FastController.prototype.assign = function (name, value) {
    this.view.assign(name, value);
    return this;
};

/* 布局解析：控制器 this.layout > 配置 view.layout；false / "" / null 表示关闭 */
FastController.prototype.resolveLayout = function () {
    var l = this.layout;
    if (l === null || l === undefined) l = this.config("view.layout");
    if (l === false || l === "" || l === null || l === undefined) return null;
    return l;
};

/* 渲染模板并输出；传入 layout 显式指定，否则按 resolveLayout 解析；null 关闭母版 */
FastController.prototype.display = function (template, layout) {
    if (layout === undefined) this.view.setLayout(this.resolveLayout());
    else this.view.setLayout(layout);
    this.res.write(this.view.render(template));
};

/* 仅渲染模板返回字符串，不输出；withLayout=false 时不套布局 */
FastController.prototype.fetch = function (template, withLayout) {
    if (withLayout === false) {
        var saved = this.view.getLayout();
        this.view.setLayout(null);
        var html = this.view.render(template);
        this.view.setLayout(saved);
        return html;
    }
    this.view.setLayout(this.resolveLayout());
    return this.view.render(template);
};

FastController.prototype.redirect = function (url) {
    this.res.redirect(url);
};

FastController.prototype.json = function (data, code) {
    this.res.json(data, code);
};

/* 校验助手：
 * this.validate("UserValidate")  按独立验证器名称（apps/<app>/Validate/）
 * this.validate({ field: { required: true } })  内联规则（兼容旧写法）
 * 返回已绑定请求数据的 Validator，可 .check(data?, scene?) */
FastController.prototype.validate = function (name, data) {
    var rules, options = null;
    if (typeof name === "string") {
        var src = FastAsp.validators[name];
        if (!src) { throw new Error("验证器不存在: " + name); }
        rules = src.rule || src.rules || {};
        options = {
            messages: src.message || src.messages || {},
            scene: src.scene || src.scenes || {}
        };
    } else {
        rules = name;
    }
    return new Validator(rules, data || this.req.all(), options);
};

/* 统一提示页（对齐 FastPHP renderResult）：页面模式展示 msg，url 存在时 3 秒后自动跳转 */
FastController.prototype.jump = function (status, msg, url, code) {
    var title = status === 0 ? "操作成功" : "提示";
    var msgHtml = Security.htmlEncode(String(msg || ""));
    var urlHtml = url ? Security.htmlEncode(String(url)) : "";
    var head = urlHtml ? "<meta http-equiv='refresh' content='3;url=" + urlHtml + "'>" : "";
    var link = urlHtml
        ? "<p><a href='" + urlHtml + "'>如果没有自动跳转，请点击这里</a></p>"
        : "<p><a href='javascript:history.back()'>返回上一页</a></p>";
    this.res.status(code || 200);
    this.res.write("<!DOCTYPE html><html><head><meta charset='utf-8'>" + head +
        "<title>" + title + "</title></head><body style='font-family:-apple-system,sans-serif;text-align:center;padding:80px 20px;color:#333;'>" +
        "<h2>" + msgHtml + "</h2>" + link + "</body></html>");
    this.res.end();
};

/* 成功提示：Ajax / JSON 返回 JSON；否则跳提示页（可选 url 自动跳转） */
FastController.prototype.success = function (msg, url) {
    if (this.req.isAjax() || this.req.isJson()) {
        this.json({ code: 1, msg: msg, url: url || "", data: null });
        return;
    }
    this.jump(0, msg, url, 200);
};

/* 失败提示：Ajax / JSON 返回 JSON；否则跳提示页（可选 url 自动跳转） */
FastController.prototype.error = function (msg, url, code) {
    if (this.req.isAjax() || this.req.isJson()) {
        this.json({ code: code || 0, msg: msg, data: null });
        return;
    }
    this.jump(1, msg, url, code || 200);
};

/* 模型工厂：取注册模型实例 */
FastController.prototype.model = function (name) { return FastAsp.model(name); };

/* 包装数据集为 FastCollection */
FastController.prototype.collection = function (items) { return FastCollection.make(items); };

/* ---------------- 路由内省 ---------------- */

FastController.prototype.appName = function () { return this.route.app || ""; };
FastController.prototype.controllerName = function () { return this.route.controller || ""; };
FastController.prototype.actionName = function () { return this.route.action || ""; };
FastController.prototype.routeInfo = function () { return this.route; };

/* 配置读写助手 */
FastController.prototype.config = function (key, value) { return Config(key, value); };

/* 分页助手：返回 FastPager 实例 */
FastController.prototype.paginate = function (total, listRows) {
    var page = this.req.int("page", 1);
    var self = this;
    var current = this.route.controller + "/" + this.route.action;
    var builder = function (p) { return self.router.buildUrl(current, { page: p }); };
    return new FastPager(total, page, listRows, builder);
};

/* 动作执行前钩子：默认执行 authRules 守卫；子类覆写时可调用父类逻辑 */
FastController.prototype.beforeAction = function () {
    if (this.authRules && FastAsp.access) FastAsp.access.guardRules(this.authRules, this.route.action);
};

/* 继承助手：复制方法到子类原型 */
FastController.extend = function (methods) {
    function Child() { FastController.call(this); }
    Child.prototype = new FastController();
    Child.prototype.constructor = Child;
    for (var k in methods) {
        if (methods.hasOwnProperty(k)) Child.prototype[k] = methods[k];
    }
    return Child;
};

/* ==========================================================================
 * FastAuthController：受保护控制器基类
 * 统一在 beforeAction 做登录守卫，子类只需配置 loginUrl / sessionKey /
 * guestActions，无需在每个控制器里重复写登录判断。
 *   AdminIndex = FastAuthController.extend({
 *       sessionKey: "AdminLogin",
 *       guestActions: ["login", "logout"],
 *       index: function () { ... },
 *       login: function () { ... }
 *   });
 * ========================================================================== */

function FastAuthController() {
    FastController.call(this);
    this.loginUrl = "";          /* 留空默认跳当前应用 Index/login */
    this.sessionKey = "FastAspUid";
    this.guestActions = [];      /* 免登录动作白名单 */
}

FastAuthController.prototype = new FastController();
FastAuthController.prototype.constructor = FastAuthController;

FastAuthController.prototype.beforeAction = function () {
    if (F.inArray(this.guestActions, this.route.action)) return;
    var url = this.loginUrl || this.router.buildUrl("Index/login");
    this.requireLogin(url, this.sessionKey);
};

FastAuthController.extend = function (methods) {
    function Child() { FastAuthController.call(this); }
    Child.prototype = new FastAuthController();
    Child.prototype.constructor = Child;
    for (var k in methods) {
        if (methods.hasOwnProperty(k)) Child.prototype[k] = methods[k];
    }
    return Child;
};
