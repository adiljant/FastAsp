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
}

/* 赋值到视图 */
FastController.prototype.assign = function (name, value) {
    this.view.assign(name, value);
    return this;
};

/* 渲染模板并输出（可传 layout=null 关闭母版） */
FastController.prototype.display = function (template, layout) {
    this.res.write(this.view.render(template, layout));
};

/* 仅渲染模板返回字符串，不输出 */
FastController.prototype.fetch = function (template) {
    return this.view.fetch(template);
};

FastController.prototype.redirect = function (url) {
    this.res.redirect(url);
};

FastController.prototype.json = function (data, code) {
    this.res.json(data, code);
};

/* 校验助手：返回已绑定请求数据的 Validator */
FastController.prototype.validate = function (rules) {
    return new Validator(rules, this.req.all());
};

/* 成功提示（Flash 存 Session 后跳转） */
FastController.prototype.success = function (msg, url) {
    FA_Session("FastAspFlash", Json.stringify({ type: "success", msg: msg }));
    if (url) this.res.redirect(url);
};

/* 失败提示：Ajax 返回 JSON，否则输出简单错误页 */
FastController.prototype.error = function (msg, code) {
    if (this.req.isAjax()) {
        this.res.json({ code: code || 0, msg: msg, data: null });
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
