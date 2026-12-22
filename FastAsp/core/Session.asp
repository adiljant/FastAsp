/* ==========================================================================
 * FastAsp / Session.asp
 * Session 薄封装（内建 ASP Session 对象在闭包内引用，避免同名冲突）
 *   FA_Session("uid")              读取
 *   FA_Session("uid", 123)         写入
 *   FA_Session("uid", null)         删除
 *   FA_Session({ uid: 123, name: "阿地江" })  批量写入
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
        /* 批量写入：第一个参数为对象 */
        if (k !== null && typeof k === "object" && !(k instanceof Array)) {
            var key;
            for (key in k) {
                if (k.hasOwnProperty(key)) {
                    if (k[key] === null) remove(key); else set(key, k[key]);
                }
            }
            return;
        }
        if (v === undefined) return get(k);
        if (v === null) { remove(k); return; }
        set(k, v);
    };
})();
