/* ==========================================================================
 * FastAsp / Cookie.asp
 * Cookie 薄封装：FA_Cookie(name) 读取；FA_Cookie(name, value, opts) 写入；FA_Cookie(name, null) 删除
 * opts: { expires: 分钟数, path: "/", domain: "", secure: false, httponly: true }
 * ========================================================================== */

var FA_Cookie = (function () {

    function get(name) {
        var v = Request.Cookies(name);
        if (v === null || v === undefined) return "";
        return String(v);
    }

    function set(name, value, opts) {
        opts = opts || {};
        var c = Response.Cookies(name);
        c.Value = value;
        if (opts.expires !== undefined && opts.expires !== null) {
            var exp = new Date(new Date().getTime() + opts.expires * 60 * 1000);
            c.Expires = exp;
        }
        c.Path = opts.path || "/";
        if (opts.domain) c.Domain = opts.domain;
        if (opts.secure) c.Secure = true;
        c.HttpOnly = (opts.httponly === false) ? false : true;
    }

    function remove(name) {
        set(name, "", { expires: -1 });
    }

    return function (name, value, opts) {
        if (value === undefined) return get(name);
        if (value === null) { remove(name); return; }
        set(name, value, opts);
    };
})();
