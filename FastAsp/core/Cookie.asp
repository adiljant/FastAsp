<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Cookie.asp
 * Cookie 薄封装
 *   FA_Cookie("name")                       读取
 *   FA_Cookie("name", "value", opts)        写入
 *   FA_Cookie("name", null)                 删除
 *   FA_Cookie({ n1: "v1", n2: "v2" }, opts) 批量写入
 * opts: { expires: 分钟数, expire: 分钟数(别名), path: "/", domain: "",
 *         secure: false, httponly: true }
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
        var minutes = (opts.expires !== undefined && opts.expires !== null) ? opts.expires : opts.expire;
        if (minutes !== undefined && minutes !== null) {
            var exp = new Date(new Date().getTime() + Number(minutes) * 60 * 1000);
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
        /* 批量写入：第一个参数为对象 */
        if (name !== null && typeof name === "object" && !(name instanceof Array)) {
            var key;
            for (key in name) {
                if (name.hasOwnProperty(key)) {
                    if (name[key] === null) remove(key); else set(key, name[key], value);
                }
            }
            return;
        }
        if (value === undefined) return get(name);
        if (value === null) { remove(name); return; }
        set(name, value, opts);
    };
})();
%>
