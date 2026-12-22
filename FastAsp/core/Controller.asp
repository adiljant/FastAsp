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
}

/* Session 读写：session(key) 读 / session(key, value) 写 / session(key, null) 删 */
FastController.prototype.session = function (k, v) { return FA_Session(k, v); };

/* Cookie 读写：cookie(name) 读 / cookie(name, value, opts) 写 / cookie(name, null) 删 */
FastController.prototype.cookie = function (n, v, opts) { return FA_Cookie(n, v, opts); };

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

/* 成功提示：Ajax 直接返回 JSON；否则 Flash 存 Session 后跳转 */
FastController.prototype.success = function (msg, url) {
    if (this.req.isAjax() || this.req.isJson()) {
        this.json({ code: 1, msg: msg, url: url || "", data: null });
        return;
    }
    FA_Session("FastAspFlash", Json.stringify({ type: "success", msg: msg }));
    if (url) this.res.redirect(url);
};

/* 失败提示：Ajax / JSON 请求返回 JSON，否则输出简单错误页 */
FastController.prototype.error = function (msg, code) {
    if (this.req.isAjax() || this.req.isJson()) {
        this.json({ code: code || 0, msg: msg, data: null });
        return;
    }
    this.res.status(code || 200);
    this.res.write("<div style='padding:20px;font-family:sans-serif'><h3>提示</h3><p>" +
        Security.htmlEncode(msg) + "</p><p><a href='javascript:history.back()'>返回上一页</a></p></div>");
    this.res.end();
};

/* 模型工厂：取注册模型实例 */
FastController.prototype.model = function (name) { return FastAsp.model(name); };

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

/* 动作执行前钩子（子类覆写） */
FastController.prototype.beforeAction = function () { };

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
