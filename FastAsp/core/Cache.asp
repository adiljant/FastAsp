/* ==========================================================================
 * FastAsp / Cache.asp
 * 文件缓存：按 key 落盘 JSON，支持 TTL（秒）；供模型查询 / 控制器结果复用
 * 配置（ThinkPHP 风格 cache 分组）：
 *   cache: { path: "public/cache", prefix: "fa_", ttl: 3600 }
 * ========================================================================== */

var Cache = (function () {

    function cfg() {
        var c = (typeof Config === "function") ? Config("cache") : null;
        return F.extend({ path: "public/cache", prefix: "fa_", ttl: 3600 }, c || {});
    }

    function fileOf(key) {
        var c = cfg();
        return F.joinPath(c.path, c.prefix + F.hashCode(key) + ".cache.json");
    }

    function set(key, data, ttl) {
        var c = cfg();
        var life = (ttl === undefined || ttl === null) ? c.ttl : ttl;
        var expire = Number(life) > 0 ? new Date().getTime() + Number(life) * 1000 : 0;
        var payload = { expire: expire, data: data };
        try { F.writeFile(fileOf(key), Json.stringify(payload)); return true; }
        catch (e) { return false; }
    }

    function get(key, def) {
        var f = fileOf(key);
        if (!F.fileExists(f)) return def === undefined ? null : def;
        var row;
        try { row = Json.parse(F.readFile(f)); } catch (e) { return def === undefined ? null : def; }
        if (!row) return def === undefined ? null : def;
        if (row.expire && row.expire < new Date().getTime()) { remove(key); return def === undefined ? null : def; }
        return row.data === undefined ? (def === undefined ? null : def) : row.data;
    }

    function has(key) {
        return get(key, "__missing__") !== "__missing__";
    }

    function remove(key) {
        try {
            var f = F.mapPath(fileOf(key));
            var o = F.fso();
            if (o.FileExists(f)) o.DeleteFile(f);
        } catch (e) { }
        return true;
    }

    /* 清空缓存目录下全部 .cache.json */
    function clear() {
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

    return {
        set: set,
        get: get,
        has: has,
        delete: remove,
        clear: clear
    };
})();
