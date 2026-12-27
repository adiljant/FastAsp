<%
/* ==========================================================================
 * FastAsp / Request.asp
 * 请求对象封装：GET / POST / Cookie / Server / Header / 方法判断 / 客户端信息 / 上传文件
 * 说明：
 *   - 值存在性判断：parameter 同名空值不会被 GET 覆盖（POST 优先且“存在即返回”）
 *   - multipart/form-data：字段来自 Uploader 解析结果（不访问 Request.Form）
 *   - application/json：请求体经 Request.BinaryRead 读取并按 Json 解析，仅读一次
 * ========================================================================== */

function FastRequest() {
    /* 上传解析器实例（Bootstrap 在 multipart 请求时挂载） */
    this.uploader = null;
    this._jsonCache = null;      /* JSON 请求体解析结果缓存 */
    this._jsonRead = false;      /* 是否已尝试读取 JSON 请求体 */
    this._routePage = null;      /* 路由解析出的页码（pageMode=path / dash） */
    this._routePageKey = "page"; /* 路由页码对应的参数名（route.pageKey） */
}

/* 记录路由解析出的页码：作为 page 参数默认值，查询串 ?page=N 仍可覆盖 */
FastRequest.prototype.setRoutePage = function (key, page) {
    this._routePageKey = String(key || "page");
    this._routePage = F.toInt(page, 0);
};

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
        else s = "";
    } catch (e) {
        s = String(v);
    }
    if (s === "" || s === "undefined") return def === undefined ? "" : def;
    return s;
};

FastRequest.prototype._isMultipart = function () {
    return this.header("Content-Type").toLowerCase().indexOf("multipart/form-data") >= 0;
};

/* 字段是否存在（含空值）：查询串 / 表单 / multipart 字段 / JSON 体 */
FastRequest.prototype._hasForm = function (name) {
    if (this._isMultipart()) {
        if (!this.uploader) return false;
        return this.uploader.fields[name] !== undefined;
    }
    var o = this._collect(Request.Form);
    return o.hasOwnProperty(name);
};

FastRequest.prototype._hasQuery = function (name) {
    var o = this._collect(Request.QueryString);
    return o.hasOwnProperty(name);
};

FastRequest.prototype._hasJson = function (name) {
    var j = this.jsonBody();
    return j !== null && j !== undefined && typeof j === "object" && j.hasOwnProperty(name);
};

FastRequest.prototype._formValue = function (name) {
    if (this._isMultipart()) {
        if (!this.uploader) return "";
        var v = this.uploader.fields[name];
        if (v === undefined || v === null) return "";
        if (v instanceof Array) v = v.length ? v[0] : "";
        return String(v);
    }
    return this._val(Request.Form, name, "");
};

/* ---------------- 参数读取 ---------------- */

FastRequest.prototype.get = function (name, def) {
    return this._hasQuery(name) ? this._val(Request.QueryString, name, "") : (def === undefined ? "" : def);
};

FastRequest.prototype.post = function (name, def) {
    if (this._isMultipart()) {
        if (this.uploader && this.uploader.fields[name] !== undefined) {
            return this._formValue(name);
        }
        return def === undefined ? "" : def;
    }
    var v = this._val(Request.Form, name, "");
    if (v === "undefined") v = "";
    if (this._hasForm(name)) return v;
    return def === undefined ? "" : def;
};

/* 混合取值：优先 POST 表单（存在即返回，空值不回落），其次 JSON 体，最后 GET */
FastRequest.prototype.param = function (name, def) {
    if (this._hasForm(name)) return this._formValue(name);
    if (this._hasJson(name)) {
        var jv = this.jsonBody()[name];
        return (jv === null || jv === undefined) ? (def === undefined ? "" : def) : String(jv);
    }
    if (this._hasQuery(name)) return this.get(name, def);
    /* 路径分页页码（route.pageMode = path / dash）：查询串未给出 page 时作为默认值 */
    if (this._routePage && (name === this._routePageKey || name === "page")) return String(this._routePage);
    return def === undefined ? "" : def;
};

FastRequest.prototype.input = function (name, def) { return this.param(name, def); };

/* 整型参数（安全转换，防注入） */
FastRequest.prototype.int = function (name, def) {
    return F.toInt(this.param(name), def === undefined ? 0 : def);
};

/* 全部 GET / POST 参数 */
FastRequest.prototype.query = function () { return this._collect(Request.QueryString); };

FastRequest.prototype.form = function () {
    if (this._isMultipart()) {
        var out = {};
        if (this.uploader) {
            for (var k in this.uploader.fields) {
                if (!this.uploader.fields.hasOwnProperty(k)) continue;
                var v = this.uploader.fields[k];
                out[k] = (v instanceof Array) ? v.join(",") : String(v);
            }
        }
        return out;
    }
    return this._collect(Request.Form);
};

FastRequest.prototype.all = function () {
    var out = this.query(), f = this.form(), k;
    for (k in f) { if (f.hasOwnProperty(k)) out[k] = f[k]; }
    var j = this.jsonBody();
    if (j && typeof j === "object") {
        for (k in j) { if (j.hasOwnProperty(k) && out[k] === undefined) out[k] = j[k]; }
    }
    /* 清除内部路由参数之外的无关空对象 */
    return out;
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

/* JSON 请求体解析（仅 application/json 且方法 POST/PUT/PATCH 等；缓存首次结果） */
FastRequest.prototype.jsonBody = function () {
    if (this._jsonRead) return this._jsonCache;
    this._jsonRead = true;
    this._jsonCache = null;
    try {
        var ct = this.header("Content-Type").toLowerCase();
        if (ct.indexOf("application/json") < 0 && ct.indexOf("text/json") < 0) return null;
        var method = this.server("REQUEST_METHOD").toUpperCase();
        if (method !== "POST" && method !== "PUT" && method !== "PATCH") return null;
        var total = Request.TotalBytes;
        if (total <= 0) return null;
        var raw = Request.BinaryRead(total);
        var text = "";
        if (typeof raw === "string") {
            /* 部分引擎把字节折成 latin-1 字符串 */
            try {
                text = decodeURIComponent(escape(raw));
            } catch (e0) { text = raw; }
        } else {
            var st = Server.CreateObject("ADODB.Stream");
            st.Type = 1; st.Mode = 3; st.Open();
            st.Write(raw);
            st.Position = 0;
            st.Type = 2;
            st.Charset = "utf-8";
            text = st.ReadText();
            st.Close();
        }
        var parsed = Json.parse(text);
        if (parsed !== null && typeof parsed === "object") this._jsonCache = parsed;
    } catch (e) { this._jsonCache = null; }
    return this._jsonCache;
};

/* Session 访问助手 */
FastRequest.prototype.session = function (key, value) {
    return FA_Session(key, value);
};

/* 经过 XSS 清洗后的参数（输出到页面时建议配合 e() 转义）。
   security.xss=false 时不做清洗，原样返回——框架不对全部入参自动清洗，
   反射型 XSS 的主防线是视图里 e() 转义。 */
FastRequest.prototype.clean = function (name, def) {
    var v = this.param(name, def);
    try {
        if (typeof FastAsp !== "undefined" && FastAsp.config) {
            var sec = FastAsp.config.security || {};
            if (sec.xss === false) return v;
        }
    } catch (e) { }
    return Security.xssClean(v);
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

/* 真实请求方法（支持 _method 隐藏域 / X-HTTP-Method-Override 覆盖；
   覆盖仅对 POST 生效，且限定在允许的方法白名单内） */
FastRequest.prototype.method = function () {
    var m = this.server("REQUEST_METHOD").toUpperCase();
    if (m !== "POST") return m;
    var override = this.header("X-HTTP-Method-Override");
    if (!override) {
        /* 不访问 Request.Form 以防 multipart 场景触发 0206 */
        if (this._isMultipart()) override = this.uploader ? this.uploader.field("_method") : "";
        else if (this._hasForm("_method")) override = this._formValue("_method");
    }
    var up = String(override || "").toUpperCase();
    if (up === "PUT" || up === "DELETE" || up === "PATCH") m = up;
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
    if (this.server("HTTPS") === "on" || this.server("SERVER_PORT") === "443") return true;
    /* 可信代理转发场景 */
    try {
        var remote = this.server("REMOTE_ADDR");
        var cfg = FastAsp.config.security || {};
        if (F.ipInList(remote, cfg.trustedProxies || []) &&
            this.header("X-Forwarded-Proto").toLowerCase() === "https") return true;
    } catch (e) { }
    return false;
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

/* 客户端 IP：仅当 REMOTE_ADDR 位于可信代理列表时才采信 X-Forwarded-For / X-Real-IP */
FastRequest.prototype.ip = function () {
    var remote = this.server("REMOTE_ADDR");
    var trusted = [];
    try { trusted = (FastAsp.config.security || {}).trustedProxies || []; } catch (e) { }
    if (F.ipInList(remote, trusted)) {
        var candidates = [this.header("X-Forwarded-For"), this.header("X-Real-IP"), this.header("Client-IP")];
        for (var i = 0; i < candidates.length; i++) {
            var raw = candidates[i];
            if (!raw) continue;
            var ip = raw.split(",")[0];
            ip = F.trim(ip);
            if (/^\d{1,3}(\.\d{1,3}){3}$|^[0-9a-fA-F:]+$/.test(ip)) return ip;
        }
    }
    return remote;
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