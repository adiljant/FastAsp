/* ==========================================================================
 * FastAsp / Session.asp
 * Session 薄封装：FA_Session(key) 读取；FA_Session(key, value) 写入；FA_Session(key, null) 删除
 * 内建 ASP Session 对象在闭包内引用，避免与封装函数同名冲突
 * ========================================================================== */

var FA_Session = (function () {
    var intrinsic = Session; /* ASP 内建 Session 对象 */

    function get(k) {
        var raw = intrinsic(k);
        return raw === null || raw === undefined ? "" : String(raw);
    }
    function set(k, v) { intrinsic(k) = v; }
    function remove(k) {
        try { intrinsic.Contents.Remove(k); } catch (e) { }
    }

    return function (k, v) {
        if (v === undefined) return get(k);
        if (v === null) { remove(k); return; }
        set(k, v);
    };
})();
