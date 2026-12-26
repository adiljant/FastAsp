<%
/* ==========================================================================
 * FastAsp / Session.asp
 * Session 薄封装，支持两种驱动（配置 session 分组）：
 *   driver: "native"  经典 ASP 内建 Session（默认，内存型）
 *   driver: "file"    文件型：按 SID Cookie 落盘 JSON，可跨进程 / 持久化
 *
 *   FA_Session("uid")                        读取
 *   FA_Session("uid", 123)                   写入
 *   FA_Session("uid", null)                   删除
 *   FA_Session({ uid: 123, name: "阿地江" })  批量写入
 *
 * file 驱动配置：
 *   session: { driver: "file", path: "public/session", prefix: "",
 *              cookie: "FA_SID", expire: 1440 }
 * ========================================================================== */

var FA_Session = (function () {

    var native = Session; /* ASP 内建 Session 对象（native 驱动引用） */

    function cfg() {
        var c = (typeof Config === "function") ? Config("session") : null;
        return F.extend({
            driver: "native",        /* native / file */
            path: "public/session", /* file 驱动落盘目录 */
            prefix: "",              /* 文件名前缀 */
            cookie: "FA_SID",        /* 保存会话 ID 的 Cookie 名 */
            expire: 1440             /* 会话有效期（分钟） */
        }, c || {});
    }

    /* ---------------- file 驱动内部 ---------------- */

    var bag = null; /* 当前请求内缓存的会话数据对象 */

    /* 取会话 ID：优先 Cookie，缺失则生成并种回 HttpOnly Cookie
       Cookie 值必须为合法 ID（字母数字、长度 8-64），否则视为无效并重新生成，
       防止路径穿越（..\ 等）写入会话目录外 */
    function sid() {
        var c = cfg();
        var ck = c.cookie || "FA_SID";
        var existing = "";
        try {
            var sc = Request.Cookies(ck);
            if (sc && sc.Value !== null && sc.Value !== undefined) existing = String(sc.Value);
        } catch (e) { }
        if (existing && /^[A-Za-z0-9]{8,64}$/.test(existing)) return existing;

        var id = F.randomStr(24);
        var min = Number(c.expire) || 1440;
        /* HttpOnly + SameSite=Lax；HTTPS 时 F.writeCookie 自动加 Secure */
        F.writeCookie(ck, id, { expires: min, path: "/", httponly: true, samesite: "Lax" });
        return id;
    }

    function fileOf() {
        var c = cfg();
        return F.joinPath(c.path, (c.prefix || "") + sid() + ".sess.json");
    }

    function removeFile(f) {
        try {
            var o = F.fso(), fp = F.mapPath(f);
            if (o.FileExists(fp)) o.DeleteFile(fp);
        } catch (e) { }
    }

    /* 读取并解析会话文件；过期则清空 */
    function loadBag() {
        if (bag !== null) return bag;
        bag = {};
        var f = fileOf();
        if (F.fileExists(f)) {
            var row = null;
            try { row = Json.parse(F.readFile(f)); } catch (e) { row = null; }
            if (row) {
                if (row.expire && row.expire < new Date().getTime()) {
                    removeFile(f);
                } else if (row.data && typeof row.data === "object") {
                    bag = row.data;
                }
            }
        }
        return bag;
    }

    function saveBag() {
        var c = cfg();
        var expire = Number(c.expire) > 0 ? new Date().getTime() + Number(c.expire) * 60 * 1000 : 0;
        F.writeFile(fileOf(), Json.stringify({ expire: expire, data: bag }));
    }

    function fileGet(k) {
        var b = loadBag();
        return b[k] === undefined ? "" : String(b[k]);
    }

    function fileSet(k, v) {
        var b = loadBag();
        if (v === null) { delete b[k]; } else { b[k] = v; }
        saveBag();
    }

    function fileBatch(obj) {
        var b = loadBag(), key;
        for (key in obj) {
            if (obj.hasOwnProperty(key)) {
                if (obj[key] === null) delete b[key]; else b[key] = obj[key];
            }
        }
        saveBag();
    }

    /* ---------------- native 驱动内部 ---------------- */

    function nativeGet(k) {
        var raw = native(k);
        return raw === null || raw === undefined ? "" : String(raw);
    }

    function nativeSet(k, v) { native(k) = v; }

    function nativeRemove(k) {
        try { native.Contents.Remove(k); } catch (e) { }
    }

    /* 列出当前会话袋中所有键（供登出时批量清理 token 等使用） */
    function keys() {
        var c = cfg();
        var arr = [];
        try {
            if (c.driver === "file") {
                var b = loadBag();
                for (var k in b) if (b.hasOwnProperty(k)) arr.push(k);
            } else {
                var e = new Enumerator(native.Contents);
                for (; !e.atEnd(); e.moveNext()) arr.push(String(e.item()));
            }
        } catch (e) { }
        return arr;
    }

    /* ---------------- 统一入口 ---------------- */

    var api = function (k, v) {
        var c = cfg();
        var isFile = c.driver === "file";

        /* 批量写入：第一个参数为对象 */
        if (k !== null && typeof k === "object" && !(k instanceof Array)) {
            if (isFile) {
                fileBatch(k);
            } else {
                var x;
                for (x in k) {
                    if (k.hasOwnProperty(x)) {
                        if (k[x] === null) nativeRemove(x); else nativeSet(x, k[x]);
                    }
                }
            }
            return;
        }

        if (v === undefined) return isFile ? fileGet(k) : nativeGet(k);
        if (v === null) {
            if (isFile) fileSet(k, null); else nativeRemove(k);
            return;
        }
        if (isFile) fileSet(k, v); else nativeSet(k, v);
    };

    /* 暴露：列出当前会话袋所有键（挂在函数对象上再返回，否则 return 之后不可达） */
    api.keys = keys;
    return api;
})();
%>
