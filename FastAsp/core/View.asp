/* ==========================================================================
 * FastAsp / View.asp
 * 视图引擎：读取 .asp 模板 -> 编译为 JScript 函数 -> 注入数据渲染；支持母版布局
 * 模板语法：
 *   <% 业务逻辑 %>
 *   <%= 变量 %>            原样输出
 *   <%= e(变量) %>         HTML 转义输出（防 XSS）
 *   数据通过 $ 或 viewData 读取：$("users") / viewData.users
 *   U("article/show", {id:5}) 生成 URL
 * ========================================================================== */

function FastView(config, request, response, router) {
    this.cfg = config;
    this.req = request;
    this.res = response;
    this.router = router;
    this.data = {};
}

FastView.prototype.assign = function (name, value) {
    this.data[name] = value;
    return this;
};

FastView.prototype.assignAll = function (obj) {
    F.extend(this.data, obj || {});
    return this;
};

/* 定位模板文件：模板标识 "Controller/Action" 或 "Action" */
FastView.prototype._resolveFile = function (template) {
    var tpl = String(template || "").replace(/^[\\\/]+|[\\\/]+$/g, "");
    var parts = tpl.split("/");
    var rel;
    if (parts.length >= 2) {
        rel = F.joinPath(this.cfg.appDir, this.cfg.app, this.cfg.viewDir, parts[0], parts[1]);
    } else {
        rel = F.joinPath(this.cfg.appDir, this.cfg.app, this.cfg.viewDir, this.routeController(), parts[0]);
    }
    rel = rel + ".asp";
    return { rel: rel, full: F.mapPath(rel) };
};

FastView.prototype.routeController = function () {
    return this.router ? this.router.route.controller : this.cfg.defaultController;
};

/* 模板文本 -> 可执行 JScript 代码 */
FastView.prototype._compile = function (text) {
    text = String(text || "").replace(/<%@[\s\S]*?%>/g, "");
    var body = "";
    var re = /<%([\s\S]*?)%>/g;
    var last = 0, m;
    while ((m = re.exec(text)) !== null) {
        if (m.index > last) {
            body += "__out.push(" + F.jsStringLiteral(text.substring(last, m.index)) + ");\n";
        }
        var chunk = m[1];
        if (chunk.charAt(0) === "=") {
            body += "__out.push(String(" + chunk.substring(1) + "));\n";
        } else {
            body += chunk + "\n";
        }
        last = re.lastIndex;
    }
    if (last < text.length) {
        body += "__out.push(" + F.jsStringLiteral(text.substring(last)) + ");\n";
    }
    /* with($) 让模板中的裸数据变量（title/list/...）解析到注入对象 */
    var code = "var viewData=$;var __out=[];\nwith ($) {\n" + body + "\n}\nreturn __out.join('');";
    return code;
};

/* 渲染单个模板，返回 HTML 字符串 */
FastView.prototype.fetch = function (template) {
    var f = this._resolveFile(template);
    if (!F.fileExists(f.full)) {
        if (this.cfg.debug) return "<!-- FastAsp: 模板未找到 " + f.rel + " -->";
        return "";
    }
    var text = F.readFile(f.full);
    var code = this._compile(text);
    var fn;
    try {
        fn = new Function("$", "e", "U", "req", "res", "__content", "Sec", "config", "session", "cookie", "input", code);
    } catch (ex) {
        return "<!-- 模板编译错误: " + ex.description + " -->";
    }
    var self = this;
    var urlBuilder = function (p, params) { return self.router.buildUrl(p, params); };
    return fn(this.data, Security.htmlEncode, urlBuilder, this.req, this.res, "", Security,
        Config, FA_Session, FA_Cookie,
        function (n, d) { return self.req ? self.req.param(n, d) : ""; });
};

/* 默认布局名（分组 view.layout 优先，兼容扁平 layout） */
FastView.prototype._defaultLayout = function () {
    if (this.cfg.view && this.cfg.view.layout !== undefined) return this.cfg.view.layout;
    return this.cfg.layout;
};

/* 渲染（可套母版）；layout 传 null 表示不使用布局 */
FastView.prototype.render = function (template, layout) {
    var inner = this.fetch(template);
    var layoutName = (layout === undefined) ? this._defaultLayout() : layout;
    if (!layoutName) return inner;

    var layoutRel = F.joinPath(this.cfg.appDir, this.cfg.app, this.cfg.viewDir, layoutName + ".asp");
    if (!F.fileExists(F.mapPath(layoutRel))) return inner;

    var text = F.readFile(F.mapPath(layoutRel));
    var code = this._compile(text);
    var fn = new Function("$", "e", "U", "req", "res", "__content", "Sec", "config", "session", "cookie", "input", code);
    var self = this;
    var urlBuilder = function (p, params) { return self.router.buildUrl(p, params); };
    return fn(this.data, Security.htmlEncode, urlBuilder, this.req, this.res, inner, Security,
        Config, FA_Session, FA_Cookie,
        function (n, d) { return self.req ? self.req.param(n, d) : ""; });
};
