<%
/* ==========================================================================
 * FastAsp / Request.asp
 * 请求对象封装：GET / POST / Cookie / Server / Header / 方法判断 / 客户端信息 / 上传文件
 * ========================================================================== */

function FastRequest() {
    /* 上传解析器实例（Bootstrap 在 multipart 请求时挂载） */
    this.uploader = null;
}

/* 集合 -> 普通对象（同名多值按逗号拼接） */
FastRequest.prototype._collect = function (col) {
    var o = {};
    try {
        var e = new Enumerator(col);
        for (; !e.atEnd(); e.moveNext()) {
            var key = e.item();
            o[key] = String(col(key));
        }
    } catch (err) { }
    return o;
};

FastRequest.prototype._val = function (col, name, def) {
    var v;
    try { v = col(name); } catch (e) { v = null; }
    if (v === null || v === undefined) return def === undefined ? "" : def;
    var s = "";
    try {
        /* 经典 ASP 集合（QueryString/Form/Cookie）：存在多值时 Enumerator 可枚举；
           缺键时返回空集合对象，不能用 typeof 或 String() 判断（String(空集合)=="undefined"） */
        var en = new Enumerator(v);
        if (!en.atEnd()) s = String(en.item());
    } catch (e) {
        s = String(v);
    }
    if (s === "" || s === "undefined") return def === undefined ? "" : def;
    return s;
};

/* ---------------- 参数读取 ---------------- */

FastRequest.prototype.get = function (name, def) {
    return this._val(Request.QueryString, name, def);
};

FastRequest.prototype.post = function (name, def) {
    return this._val(Request.Form, name, def);
};

/* 混合取值：优先 POST，其次 GET */
FastRequest.prototype.param = function (name, def) {
    var p = this.post(name);
    if (p !== "") return p;
    return this.get(name, def);
};

FastRequest.prototype.input = function (name, def) { return this.param(name, def); };

/* 整型参数（安全转换，防注入） */
FastRequest.prototype.int = function (name, def) {
    return F.toInt(this.param(name), def === undefined ? 0 : def);
};

/* 全部 GET / POST 参数 */
FastRequest.prototype.query = function () { return this._collect(Request.QueryString); };
FastRequest.prototype.form = function () { return this._collect(Request.Form); };
FastRequest.prototype.all = function () {
    return F.extend(this.query(), this.form());
};

/* 只取指定键的参数 */
FastRequest.prototype.only = function (keys) {
    var all = this.all(), out = {}, i;
    for (i = 0; i < keys.length; i++) {
        if (all[keys[i]] !== undefined) out[keys[i]] = all[keys[i]];
    }
    return out;
};

/* 排除指定键后的参数 */
FastRequest.prototype.except = function (keys) {
    var all = this.all(), out = {}, k;
    for (k in all) {
        if (!F.inArray(keys, k)) out[k] = all[k];
    }
    return out;
};

/* Session 访问助手 */
FastRequest.prototype.session = function (key, value) {
    return FA_Session(key, value);
};

/* 经过 XSS 清洗后的参数（输出到页面时建议配合 e() 转义） */
FastRequest.prototype.clean = function (name, def) {
    return Security.xssClean(this.param(name, def));
};

/* ---------------- Cookie / Server / Header ---------------- */

FastRequest.prototype.cookie = function (name) { return FA_Cookie(name); };

FastRequest.prototype.server = function (name) {
    var v;
    try { v = Request.ServerVariables(name); } catch (e) { v = null; }
    if (v === null || v === undefined) return "";
    var s = "";
    try {
        /* ServerVariables 缺键返回空集合对象，不能直接 String()（结果为 "undefined"） */
        var en = new Enumerator(v);
        if (!en.atEnd()) s = String(en.item()); else s = String(v);
    } catch (e) { s = String(v); }
    if (s === "" || s === "undefined") return "";
    return s;
};

/* HTTP 请求头（自动补 HTTP_ 前缀） */
FastRequest.prototype.header = function (name) {
    var key = "HTTP_" + String(name).replace(/-/g, "_").toUpperCase();
    return this.server(key);
};

/* ---------------- 请求方法与类型 ---------------- */

/* 真实请求方法（支持 _method 隐藏域 / X-HTTP-Method-Override 覆盖） */
FastRequest.prototype.method = function () {
    var m = this.server("REQUEST_METHOD").toUpperCase();
    var override = this.header("X-HTTP-Method-Override") || this.post("_method") || this.get("_method");
    if (override) m = String(override).toUpperCase();
    return m;
};

FastRequest.prototype.isGet = function () { return this.method() === "GET"; };
FastRequest.prototype.isPost = function () { return this.method() === "POST"; };
FastRequest.prototype.isPut = function () { return this.method() === "PUT"; };
FastRequest.prototype.isDelete = function () { return this.method() === "DELETE"; };
FastRequest.prototype.isOptions = function () { return this.method() === "OPTIONS"; };
FastRequest.prototype.isHead = function () { return this.method() === "HEAD"; };
FastRequest.prototype.isAjax = function () {
    return this.header("X-Requested-With").toLowerCase() === "xmlhttprequest";
};
/* 是否 JSON 请求（Content-Type: application/json） */
FastRequest.prototype.isJson = function () {
    return this.header("Content-Type").toLowerCase().indexOf("application/json") >= 0;
};
FastRequest.prototype.isHttps = function () {
    return this.server("HTTPS") === "on" || this.server("SERVER_PORT") === "443";
};

/* ---------------- URL / 客户端信息 ---------------- */

FastRequest.prototype.uri = function () {
    var u = this.server("REQUEST_URI");
    if (u === "") u = this.server("SCRIPT_NAME") + (this.server("QUERY_STRING") ? "?" + this.server("QUERY_STRING") : "");
    return u;
};

FastRequest.prototype.pathInfo = function () {
    return this.server("PATH_INFO");
};

FastRequest.prototype.referer = function () { return this.server("HTTP_REFERER"); };
FastRequest.prototype.userAgent = function () { return this.server("HTTP_USER_AGENT"); };

FastRequest.prototype.ip = function () {
    var ip = this.server("HTTP_X_FORWARDED_FOR");
    if (ip !== "") {
        var idx = ip.indexOf(",");
        if (idx > 0) ip = ip.substring(0, idx);
        return F.trim(ip);
    }
    ip = this.server("HTTP_CLIENT_IP");
    if (ip !== "") return F.trim(ip);
    return this.server("REMOTE_ADDR");
};

/* ---------------- 上传文件 ---------------- */

FastRequest.prototype.file = function (name) {
    if (!this.uploader) return null;
    return this.uploader.file(name);
};

FastRequest.prototype.files = function () {
    if (!this.uploader) return [];
    return this.uploader.files;
};
%>
