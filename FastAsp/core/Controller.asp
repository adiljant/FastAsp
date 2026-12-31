<%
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
    /* 防御性取值：基类原型在框架装配前就可能被继承链引用，此时 FastAsp 尚未就绪 */
    var fa = (typeof FastAsp !== "undefined" && FastAsp) ? FastAsp : null;
    this.req = fa ? fa.request : null;
    this.res = fa ? fa.response : null;
    this.view = fa ? fa.view : null;
    this.router = fa ? fa.router : null;
    this.route = (this.router && this.router.route) ? this.router.route : null;
    this.app = (fa && fa.config) ? fa.config.app : null;
    this.layout = null;   /* 控制器级布局覆盖，null 走配置默认布局 */
    this.authRules = null; /* 权限规则映射：{ action: 规则 / false / "*" }，交给 Access 守卫 */
}

/* 动作黑名单：基类方法不得作为 URL 动作暴露
   （由 Bootstrap.findAction 调用；返回 true 表示该名称不可路由） */
FastController._reservedActions = {
    "session": 1, "cookie": 1, "cache": 1, "redirect": 1, "display": 1, "fetch": 1,
    "json": 1, "jump": 1, "success": 1, "error": 1, "assign": 1, "assignAll": 1,
    "validate": 1, "model": 1, "collection": 1, "paginate": 1, "config": 1,
    "isLogin": 1, "loginUser": 1, "requireLogin": 1, "access": 1, "auth": 1,
    "checkAuth": 1, "checkCaptcha": 1, "resolveLayout": 1, "beforeAction": 1,
    "appName": 1, "controllerName": 1, "actionName": 1, "routeInfo": 1,
    "checkToken": 1
};
FastController.isReservedActionName = function (name) {
    if (!name) return true;
    var n = String(name);
    if (n.charAt(0) === "_") return true;
    if (n === "constructor" || n === "prototype" || n === "toString" || n === "valueOf" ||
        n === "hasOwnProperty" || n === "isPrototypeOf" || n === "propertyIsEnumerable") return true;
    if (FastController._reservedActions[n] === 1) return true;
    if (typeof FastController.prototype[n] === "function") return true;
    if (typeof FastAuthController !== "undefined" && FastAuthController &&
        typeof FastAuthController.prototype[n] === "function") return true;
    return false;
};

/* ES3 安全的原型链继承：复制基类原型但不调用基类构造函数（避免装配前访问 FastAsp） */
function __inherits(Base) {
    function Ctor() {}
    Ctor.prototype = Base.prototype;
    return new Ctor();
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

/* 统一提示页（对齐 FastPHP renderResult）：通过视图引擎渲染 core/tpl/jump.tpl，
   页面模式展示 msg，url 存在时按 delay 秒自动跳转 */
FastController.prototype.jump = function (status, msg, url, code) {
    var ok = (status === 0);
    var data = {
        ok: ok,
        msg: String(msg || (ok ? "操作成功" : "提示")),
        url: url ? String(url) : "",
        delay: 3,
        code: code || 200,
        version: (typeof FastAsp !== "undefined" && FastAsp.version) ? FastAsp.version : ""
    };
    this.res.status(data.code);
    var html = this.view ? this.view.renderFile("core/tpl/jump.tpl", data) : "";
    if (html === "") {
        /* 视图不可用时回退到内联兜底页，保证提示不丢失 */
        var urlHtml = data.url ? Security.htmlEncode(data.url) : "";
        var head = urlHtml ? "<meta http-equiv='refresh' content='3;url=" + urlHtml + "'>" : "";
        html = "<!DOCTYPE html><html><head><meta charset='utf-8'>" + head +
            "<title>" + Security.htmlEncode(data.msg) + "</title></head><body style='font-family:sans-serif;text-align:center;padding:80px 20px'>" +
            "<h2>" + Security.htmlEncode(data.msg) + "</h2>" +
            (urlHtml ? "<p><a href='" + urlHtml + "'>如果没有自动跳转，请点击这里</a></p>"
                     : "<p><a href='javascript:history.back()'>返回上一页</a></p>") +
            "</body></html>";
    }
    this.res.write(html);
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
    Child.prototype = __inherits(FastController);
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
}

FastAuthController.prototype = __inherits(FastController);
FastAuthController.prototype.constructor = FastAuthController;
/* 守卫默认配置放在原型上，避免基类构造函数的实例字段遮蔽子类 extend 覆盖的
   loginUrl / sessionKey / guestActions */
FastAuthController.prototype.loginUrl = "";          /* 留空默认跳当前应用 Index/login */
FastAuthController.prototype.sessionKey = "FastAspUid";
FastAuthController.prototype.guestActions = [];      /* 免登录动作白名单 */

FastAuthController.prototype.beforeAction = function () {
    var act = String(this.route.action || "").toLowerCase(), isGuest = false;
    for (var i = 0; i < (this.guestActions || []).length; i++) {
        if (String(this.guestActions[i]).toLowerCase() === act) { isGuest = true; break; }
    }
    if (!isGuest) {
        var url = this.loginUrl || this.router.buildUrl("Index/login");
        if (!this.requireLogin(url, this.sessionKey)) return;
    }
    if (this.authRules && FastAsp.access) FastAsp.access.guardRules(this.authRules, this.route.action);
};

FastAuthController.extend = function (methods) {
    function Child() { FastAuthController.call(this); }
    Child.prototype = __inherits(FastAuthController);
    Child.prototype.constructor = Child;
    for (var k in methods) {
        if (methods.hasOwnProperty(k)) Child.prototype[k] = methods[k];
    }
    return Child;
};
%>
