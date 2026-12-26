<%
/* ==========================================================================
 * FastAsp / Cookie.asp
 * Cookie 薄封装
 *   FA_Cookie("name")                       读取
 *   FA_Cookie("name", "value", opts)        写入
 *   FA_Cookie("name", null)                 删除
 *   FA_Cookie({ n1: "v1", n2: "v2" }, opts) 批量写入
 * opts: { expires: 分钟数, expire: 分钟数(别名), path: "/", domain: "",
 *         secure: false, httponly: true, samesite: "Lax" }
 * 说明：经 F.writeCookie 以 Set-Cookie 头写入，支持 SameSite；HTTPS 自动 Secure。
 * ========================================================================== */

var FA_Cookie = (function () {

    function get(name) {
        var v = Request.Cookies(name);
        if (v === null || v === undefined) return "";
        return String(v);
    }

    function set(name, value, opts) {
        opts = opts || {};
        /* 统一走 F.writeCookie：支持 SameSite / HTTPS 自动 Secure / HttpOnly；
           未显式指定 path/domain/secure/httponly/samesite 时由 writeCookie 读 cookie 分组默认 */
        F.writeCookie(name, value, {
            expires: (opts.expires !== undefined && opts.expires !== null) ? opts.expires : opts.expire,
            path: opts.path,
            domain: opts.domain,
            secure: opts.secure,
            httponly: opts.httponly,
            samesite: opts.samesite
        });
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
