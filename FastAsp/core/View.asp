<%
/* ==========================================================================
 * FastAsp / View.asp
 * 视图引擎（对齐 FastPHP tools/View）：读取 .asp 模板 -> 编译为 JScript 函数 ->
 * 注入数据渲染；支持布局（layouts/）、区块（start/stop/section）、片段（part）
 *
 * 模板语法：代码块（业务逻辑）、输出表达式（原样输出变量）、
 * 转义输出表达式（e(变量)，HTML 转义防 XSS）；定界符写法见 _compile 内正则
 * 数据通过裸变量、$ 对象或 viewData 读取：title / $.users / viewData.users
 * U("article/show", {id:5}) 生成 URL
 *
 * 布局 / 区块 API（模板内通过 view.xxx 调用）：
 *   view.layout("main")                 模板内声明布局（优先级最高）
 *   view.start("content")               开始捕获区块
 *   view.stop()                         结束捕获（同名区块追加）
 *   view.section("content")             输出区块；content 缺省为子模板整页
 *   view.section("title", "默认标题")   区块不存在时输出默认值
 *   view.hasSection("title")            区块是否已定义
 *   view.part("partials/nav", {uid:1})  引入片段
 * ========================================================================== */

function FastView(config, request, response, router) {
    this.cfg = config;
    this.req = request;
    this.res = response;
    this.router = router;
    this.data = { flash: null, msg: null, title: "", year: null };
    this.access = null;   /* FastAsp.access 实例，由 Bootstrap 装配 */

    /* 布局与区块状态（对齐 FastPHP View） */
    this.blocks = {};
    this.stack = [];
    this.layout = null;
    this.content = "";
    this._out = [];
}

FastView.prototype.assign = function (name, value) {
    this.data[name] = value;
    return this;
};

FastView.prototype.assignAll = function (obj) {
    F.extend(this.data, obj || {});
    return this;
};

/* ---------------- 布局 ---------------- */

FastView.prototype.setLayout = function (name) {
    this.layout = name;
    return this;
};

FastView.prototype.getLayout = function () {
    return this.layout;
};

/* ---------------- 区块 ---------------- */

/* 开始捕获一个区块：记录当前输出位置 */
FastView.prototype.start = function (name) {
    this.stack.push({ name: String(name), at: this._out.length });
};

/* 结束捕获；同名区块追加 */
FastView.prototype.stop = function () {
    if (!this.stack.length) return false;
    var seg = this.stack.pop();
    var buf = this._out.splice(seg.at, this._out.length - seg.at).join("");
    if (this.blocks[seg.name] !== undefined) this.blocks[seg.name] += buf;
    else this.blocks[seg.name] = buf;
    return seg.name;
};

/* 输出区块；不存在时输出默认值。content 缺省回退到上一层整页内容 */
FastView.prototype.section = function (name, def) {
    if (name === "content" && this.blocks["content"] === undefined) {
        this._out.push(this.content);
        return;
    }
    this._out.push(this.blocks[name] !== undefined ? this.blocks[name] : (def === undefined ? "" : def));
};

FastView.prototype.hasSection = function (name) {
    return this.blocks[name] !== undefined;
};

FastView.prototype.blocksOf = function () {
    return this.blocks;
};

FastView.prototype.contentOf = function () {
    return this.content;
};

/* ---------------- 片段 ---------------- */

/* 引入片段，片段可访问控制器变量与区块 API */
FastView.prototype.part = function (name, data) {
    var f = this._locate(name);
    if (!f) return false;
    var parentOut = this._out;
    var html = this._capture(f, data || {});
    this._out = parentOut;
    parentOut.push(html);
    return true;
};

/* ---------------- 文件定位 ---------------- */

FastView.prototype.routeController = function () {
    return this.router ? this.router.route.controller : this.cfg.defaultController;
};

/* 视图名 -> 文件；找不到再回退 partials/ 目录。
   视图名含 ".." 段时 mapPath 会抛错（防路径越界），这里收敛为"未找到" */
FastView.prototype._locate = function (name) {
    try { return this._locate0(name); } catch (e) { return null; }
};

FastView.prototype._locate0 = function (name) {
    var tpl = String(name || "").replace(/^[\\\/]+|[\\\/]+$/g, "");
    if (tpl === "") return null;
    var parts = tpl.split("/");
    var rel, alt;
    if (parts.length >= 2) {
        rel = F.joinPath(this.cfg.appDir, this.cfg.app, this.cfg.viewDir, parts[0], parts[1]);
        alt = F.joinPath(this.cfg.appDir, this.cfg.app, this.cfg.viewDir, "partials", parts[0], parts[1]);
    } else {
        rel = F.joinPath(this.cfg.appDir, this.cfg.app, this.cfg.viewDir, this.routeController(), parts[0]);
        alt = F.joinPath(this.cfg.appDir, this.cfg.app, this.cfg.viewDir, "partials", parts[0]);
    }
    rel += ".asp";
    alt += ".asp";
    if (F.fileExists(F.mapPath(rel))) return { rel: rel, full: F.mapPath(rel) };
    if (F.fileExists(F.mapPath(alt))) return { rel: alt, full: F.mapPath(alt) };
    return null;
};

/* 布局名 -> layouts/<name>.asp，找不到再按普通视图找 */
FastView.prototype._locateLayout = function (name) {
    try {
        var n = String(name || "").replace(/^[\\\/]+|[\\\/]+$/g, "");
        if (n === "") return null;
        var lay = F.joinPath(this.cfg.appDir, this.cfg.app, this.cfg.viewDir, "layouts", n + ".asp");
        if (F.fileExists(F.mapPath(lay))) return { rel: lay, full: F.mapPath(lay) };
    } catch (e) { return null; }
    return this._locate(name);
};

/* ---------------- 编译与渲染 ---------------- */

/* 模板文本 -> 可执行 JScript 代码 */
FastView.prototype._compile = function (text) {
    text = String(text || "").replace(/^\uFEFF/, "");
    /* 剥离首行服务端指令标签（纯字符串判断，避免在正则/字符串里出现标签分隔符字面量） */
    var nlIdx = text.search(/\r|\n/);
    var head = nlIdx >= 0 ? text.substring(0, nlIdx) : text;
    var h = head.replace(/^[\s\uFEFF]+/, "");
    if (h.charAt(0) === "<" && h.charAt(1) === "%" && h.charAt(2) === "@" && h.indexOf("%" + ">") >= 0) {
        text = nlIdx >= 0 ? text.substring(nlIdx + 1) : "";
    }
    var body = "";
    var re = new RegExp("<" + "%" + "([\\s\\S]*?)" + "%" + ">", "g");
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
    /* 编译产物只含 __out.push 与模板脚本；裸数据变量由 _capture 注入局部 var，
       不使用 with($)，避免标识符遮蔽与作用域穿透 */
    var code = "var __out = out;\n" + body + "\nreturn __out.join('');";
    return code;
};

/* 捕获单个模板输出；返回 HTML 字符串 */
FastView.prototype._capture = function (file, data) {
    var text = F.readFile(file.full);
    var code = this._compile(text);
    var self = this;
    var out = [];
    this._out = out;
    var merged = F.extend({}, this.data, data || {});
    /* 把注入数据声明为局部变量，模板中可直接用裸名（title/list/...）
       不使用 with($)，避免标识符遮蔽与原型链穿透 */
    var varDecl = "";
    var k;
    for (k in merged) {
        if (merged.hasOwnProperty(k) && k !== "viewData" && /^[A-Za-z_$][A-Za-z0-9_$]*$/.test(k)) {
            varDecl += "var " + k + " = __data[\"" + k + "\"];\n";
        }
    }
    /* 文档约定：数据既可用裸变量 / $.key，也可用 viewData.key 读取 */
    varDecl += "var viewData = __data;\n";
    var bodyWithVars = varDecl + code;
    var fn;
    try {
        fn = new Function("$", "e", "U", "req", "res", "__content", "Sec", "config",
            "session", "cookie", "input", "view", "out", "__data",
            "isset", "empty", "is_null", "is_array", "is_object", "is_string", "in_array", "count", "value",
            "trim", "strtolower", "strtoupper", "strlen", "substr", "explode", "implode", "str_replace", "strpos",
            "array_keys", "array_unique", "is_email", "is_url", "is_mobile", "is_alpha",
            "FastDate", "FastStr", "FastArr", bodyWithVars);
    } catch (ex) {
        var detail = "模板编译错误[" + (ex.number !== undefined ? ex.number.toString(16) : "?") +
            "] line=" + ex.line + " col=" + ex.column + " : " + ex.description;
        try { Log.error(detail + " @ " + (file.rel || file.full)); } catch (eLog) { }
        if (this.cfg && this.cfg.debug) return "<!-- " + detail + " -->";
        return "";
    }
    var urlBuilder = function (p, params) { return self.router ? self.router.buildUrl(p, params) : "#"; };

    /* 模板内可用的视图助手（绑定当前捕获的 out） */
    var helper = {
        layout: function (name) { self.layout = name; },
        start: function (name) { self.start(name); },
        stop: function () { self.stop(); },
        section: function (name, def) { self.section(name, def); },
        hasSection: function (name) { return self.hasSection(name); },
        part: function (name, pdata) { self.part(name, pdata); },
        /* 权限判断（只返回布尔，不终止请求）；未启用 Access 时一律 false */
        auth: function (rule) { return self.access ? self.access.auth(rule) : false; },
        access: function () { return self.access; }
    };

    fn(merged, Security.htmlEncode, urlBuilder, this.req, this.res, this.content, Security,
        this.cfg, FA_Session, FA_Cookie,
        function (n, d) { return self.req ? self.req.param(n, d) : ""; },
        helper, out, merged,
        isset, empty, is_null, is_array, is_object, is_string, in_array, count, value,
        trim, strtolower, strtoupper, strlen, substr, explode, implode, str_replace, strpos,
        array_keys, array_unique, is_email, is_url, is_mobile, is_alpha,
        FastDate, FastStr, FastArr);
    var joined = out.join("");
    return joined;
};

/* 渲染视图，并按需套一层或多层布局（对齐 FastPHP render） */
FastView.prototype.render = function (name, data) {
    var f = this._locate(name);
    if (!f) {
        if (this.cfg.debug) return "<!-- FastAsp: 模板未找到 " + name + " -->";
        try { if (this.res && this.res.status) this.res.status(404); } catch (e) { }
        return "";
    }
    var retained = this.layout;            /* 保留控制器 / 上次指定的布局 */
    this.blocks = {};
    this.stack = [];
    this.layout = null;                    /* 模板里可以再声明并覆盖 */
    this.content = "";

    var body = this._capture(f, data);
    if (this.layout === null) this.layout = retained;

    var guard = 0;
    while (this.layout !== null && this.layout !== undefined && guard++ < 10) {
        var layoutName = this.layout;
        this.layout = null;
        if (!this.blocks["content"] || F.trim(this.blocks["content"]) === "") {
            this.blocks["content"] = body;
        }
        this.content = body;
        var lf = this._locateLayout(layoutName);
        if (!lf) break;
        body = this._capture(lf, {});
    }
    return body;
};

/* 仅渲染模板返回字符串；withLayout=false 时不套布局 */
FastView.prototype.fetch = function (name, withLayout) {
    if (withLayout === false) {
        var saved = this.layout;
        this.layout = null;
        var html = this.render(name);
        this.layout = saved;
        return html;
    }
    return this.render(name);
};

/* 直接渲染指定物理路径的模板（不套布局），用于框架级独立页（如 core/tpl/jump.tpl）。
   path 支持相对站点根的路径或绝对路径，经 mapPath 解析为物理路径。 */
FastView.prototype.renderFile = function (path, data) {
    var full = F.mapPath(path);
    if (!F.fileExists(full)) {
        if (this.cfg.debug) return "<!-- FastAsp: 模板未找到 " + path + " -->";
        try { if (this.res && this.res.status) this.res.status(404); } catch (e) { }
        return "";
    }
    var savedLayout = this.layout;
    this.layout = null;
    this.blocks = {};
    this.stack = [];
    var html = this._capture({ full: full }, data);
    this.layout = savedLayout;
    return html;
};
%>
