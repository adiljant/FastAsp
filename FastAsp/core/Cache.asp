<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Cache.asp
 * 缓存组件，支持两种驱动（配置 cache 分组）：
 *   driver: "file"    文件型（默认）：按 key 落盘 JSON，支持 TTL（秒）
 *   driver: "memory"  内存型：当前进程内键值 + 过期时间
 *
 * 配置：
 *   cache: { driver: "file", path: "public/cache", prefix: "fa_", ttl: 3600 }
 * 供模型查询 / 控制器结果 / 限流计数复用。
 * ========================================================================== */

var Cache = (function () {

    function cfg() {
        var c = (typeof Config === "function") ? Config("cache") : null;
        return F.extend({ driver: "file", path: "public/cache", prefix: "fa_", ttl: 3600 }, c || {});
    }

    function isMemory() { return cfg().driver === "memory"; }

    /* ---------------- memory 驱动 ---------------- */

    var mem = {};

    function memSet(key, data, ttl) {
        var life = (ttl === undefined || ttl === null) ? cfg().ttl : ttl;
        var expire = Number(life) > 0 ? new Date().getTime() + Number(life) * 1000 : 0;
        mem[key] = { expire: expire, data: data };
        return true;
    }

    function memGet(key, def) {
        var row = mem[key];
        if (!row) return def === undefined ? null : def;
        if (row.expire && row.expire < new Date().getTime()) { delete mem[key]; return def === undefined ? null : def; }
        return row.data === undefined ? (def === undefined ? null : def) : row.data;
    }

    function memRemove(key) { delete mem[key]; return true; }

    function memClear() { mem = {}; return true; }

    /* ---------------- file 驱动 ---------------- */

    function fileOf(key) {
        var c = cfg();
        return F.joinPath(c.path, c.prefix + F.hashCode(key) + ".cache.json");
    }

    function fileSet(key, data, ttl) {
        var c = cfg();
        var life = (ttl === undefined || ttl === null) ? c.ttl : ttl;
        var expire = Number(life) > 0 ? new Date().getTime() + Number(life) * 1000 : 0;
        var payload = { expire: expire, data: data };
        try { F.writeFile(fileOf(key), Json.stringify(payload)); return true; }
        catch (e) { return false; }
    }

    function fileGet(key, def) {
        var f = fileOf(key);
        if (!F.fileExists(f)) return def === undefined ? null : def;
        var row;
        try { row = Json.parse(F.readFile(f)); } catch (e) { return def === undefined ? null : def; }
        if (!row) return def === undefined ? null : def;
        if (row.expire && row.expire < new Date().getTime()) { fileRemove(key); return def === undefined ? null : def; }
        return row.data === undefined ? (def === undefined ? null : def) : row.data;
    }

    function fileRemove(key) {
        try {
            var f = F.mapPath(fileOf(key));
            var o = F.fso();
            if (o.FileExists(f)) o.DeleteFile(f);
        } catch (e) { }
        return true;
    }

    function fileClear() {
        var c = cfg();
        try {
            var folder = F.mapPath(c.path);
            var o = F.fso();
            if (!o.FolderExists(folder)) return true;
            var files = new Enumerator(o.GetFolder(folder).Files);
            for (; !files.atEnd(); files.moveNext()) {
                var name = files.item().Name;
                if (F.lower(name.substr(-11)) === ".cache.json") o.DeleteFile(files.item().Path);
            }
        } catch (e) { }
        return true;
    }

    /* ---------------- 统一入口 ---------------- */

    function set(key, data, ttl) { return isMemory() ? memSet(key, data, ttl) : fileSet(key, data, ttl); }

    function get(key, def) { return isMemory() ? memGet(key, def) : fileGet(key, def); }

    function has(key) { return get(key, "__missing__") !== "__missing__"; }

    function remove(key) { return isMemory() ? memRemove(key) : fileRemove(key); }

    function clear() { return isMemory() ? memClear() : fileClear(); }

    return {
        set: set,
        get: get,
        has: has,
        delete: remove,
        clear: clear
    };
})();
%>
