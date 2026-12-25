<%
/* ==========================================================================
 * FastAsp / Helpers.asp
 * 全局工具函数集 F（对应 MoAspEnginer 的 F 助手）
 * 纯 JScript（ECMAScript 3 兼容，Classic ASP 运行）
 * ========================================================================== */

var F = (function () {

    /* 应用物理根目录（core 的上一级），由 Bootstrap 注入 */
    var root = "";

    function setRoot(p) { root = p; }
    function getRoot() { return root; }

    /* 相对路径 -> 物理路径；已是绝对路径则原样返回 */
    function mapPath(rel) {
        if (rel === null || rel === undefined) return "";
        rel = String(rel);
        if (/^[A-Za-z]:[\\\/]/.test(rel)) return rel;
        if (root) {
            var norm = rel.replace(/^[\\\/]+/, "");
            return F.joinPath(root, norm);
        }
        return Server.MapPath(rel);
    }

    function joinPath() {
        var parts = [], i, p;
        for (i = 0; i < arguments.length; i++) {
            p = arguments[i];
            if (p === null || p === undefined || p === "") continue;
            parts.push(String(p).replace(/^[\\\/]+|[\\\/]+$/g, ""));
        }
        return parts.join("\\");
    }

    /* ---------------- 类型与字符串 ---------------- */

    function isEmpty(v) {
        return v === "" || v === null || v === undefined;
    }

    function trim(s) {
        if (s === null || s === undefined) return "";
        return String(s).replace(/^\s+|\s+$/g, "");
    }

    function toStr(v) {
        if (v === null || v === undefined) return "";
        return String(v);
    }

    function toInt(v, def) {
        var n = parseInt(v, 10);
        return isNaN(n) ? (def === undefined ? 0 : def) : n;
    }

    function toBool(v) {
        if (typeof v === "boolean") return v;
        var s = String(v).toLowerCase();
        return s === "1" || s === "true" || s === "on" || s === "yes";
    }

    function inArray(arr, val) {
        if (!arr || !arr.length) return false;
        for (var i = 0; i < arr.length; i++) {
            if (arr[i] === val) return true;
        }
        return false;
    }

    /* 数组判断（兼容跨实例 / 类数组） */
    function isArray(v) {
        return v !== null && v !== undefined && typeof v === "object" &&
            typeof v.length === "number" && !(typeof v === "string");
    }

    function upper(s) { return String(s === null || s === undefined ? "" : s).toUpperCase(); }
    function lower(s) { return String(s === null || s === undefined ? "" : s).toLowerCase(); }

    /* 当前时间字符串 yyyy-MM-dd HH:mm:ss */
    function now() { return formatDate(new Date()); }

    /* 取扩展名（小写，不含点） */
    function getExt(name) {
        var n = String(name || "");
        var idx = n.lastIndexOf(".");
        return idx >= 0 ? lower(n.substring(idx + 1)) : "";
    }

    /* 简单字符串哈希（用于缓存文件名，避免非法字符） */
    function hashCode(s) {
        s = String(s || "");
        var h = 0, i, c;
        for (i = 0; i < s.length; i++) {
            c = s.charCodeAt(i);
            h = ((h << 5) - h + c) | 0;
        }
        return "h" + Math.abs(h).toString(36);
    }

    /* 对象合并，src 覆盖 dest，返回 dest */
    function extend(dest) {
        var i, src, k;
        for (i = 1; i < arguments.length; i++) {
            src = arguments[i];
            if (!src) continue;
            for (k in src) {
                if (src.hasOwnProperty(k)) dest[k] = src[k];
            }
        }
        return dest;
    }

    /* 模板字符串："你好 {0}，版本 {1}" */
    function format(tpl) {
        var args = arguments;
        return String(tpl).replace(/\{(\d+)\}/g, function (m, i) {
            var v = args[parseInt(i, 10) + 1];
            return v === undefined || v === null ? "" : v;
        });
    }

    /* 生成随机字符串（数字+字母） */
    function randomStr(len) {
        len = len || 6;
        var chars = "abcdefghijklmnopqrstuvwxyz0123456789";
        var out = "", i;
        for (i = 0; i < len; i++) {
            out += chars.charAt(Math.floor(Math.random() * chars.length));
        }
        return out;
    }

    function randomNum(len) {
        len = len || 4;
        var out = "", i;
        for (i = 0; i < len; i++) out += Math.floor(Math.random() * 10);
        return out;
    }

    /* 把 "2Mb" / "512kb" / "1Gb" 换算成字节；纯数字按字节处理 */
    function sizeToBytes(v) {
        if (v === null || v === undefined || v === "") return -1;
        if (typeof v === "number") return v;
        var s = String(v).toLowerCase().replace(/\s+/g, "");
        var num = parseFloat(s.replace(/[^\d.]/g, ""));
        if (isNaN(num)) return -1;
        var mul = 1;
        if (s.indexOf("gb") >= 0) mul = 1073741824;
        else if (s.indexOf("mb") >= 0) mul = 1048576;
        else if (s.indexOf("kb") >= 0) mul = 1024;
        return Math.floor(num * mul);
    }

    /* 日期格式化：yyyy-MM-dd HH:mm:ss */
    function formatDate(d, fmt) {
        d = d || new Date();
        if (!(d instanceof Date)) d = new Date(d);
        if (isNaN(d.getTime())) return "";
        function pad(n) { return n < 10 ? "0" + n : "" + n; }
        fmt = fmt || "yyyy-MM-dd HH:mm:ss";
        return fmt
            .replace("yyyy", d.getFullYear())
            .replace("MM", pad(d.getMonth() + 1))
            .replace("dd", pad(d.getDate()))
            .replace("HH", pad(d.getHours()))
            .replace("mm", pad(d.getMinutes()))
            .replace("ss", pad(d.getSeconds()));
    }

    /* 转成 JS 字符串字面量（用于视图模板编译） */
    function jsStringLiteral(s) {
        return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"')
            .replace(/\r/g, "\\r").replace(/\n/g, "\\n").replace(/\t/g, "\\t") + '"';
    }

    /* ---------------- 文件系统（FSO） ---------------- */

    function fso() {
        return Server.CreateObject("Scripting.FileSystemObject");
    }

    function fileExists(p) {
        try { return fso().FileExists(mapPath(p)); } catch (e) { return false; }
    }

    function dirExists(p) {
        try { return fso().FolderExists(mapPath(p)); } catch (e) { return false; }
    }

    function readFile(p) {
        var fp = mapPath(p);
        try {
            var st = Server.CreateObject("ADODB.Stream");
            st.Charset = "utf-8";
            st.Mode = 3;
            st.Type = 2;
            st.Open();
            st.LoadFromFile(fp);
            var text = st.ReadText();
            st.Close();
            return text;
        } catch (e) {
            /* 无 ADODB.Stream 的引擎（如 ASPPY）回退 FSO 读取 */
            var f = fso().OpenTextFile(fp, 1, false, -1);
            var fallback = f.ReadAll();
            f.Close();
            return fallback;
        }
    }

    function writeFile(p, text) {
        var fp = mapPath(p);
        createDirRecursive(parentDir(fp));
        var f = fso().CreateTextFile(fp, true, true); /* Unicode */
        f.Write(text);
        f.Close();
        return true;
    }

    /* 追加写入（日志用） */
    function appendFile(p, text) {
        var fp = mapPath(p);
        createDirRecursive(parentDir(fp));
        var f = fso().OpenTextFile(fp, 8, true, -1); /* ForAppending, Unicode */
        f.Write(text);
        f.Close();
        return true;
    }

    function parentDir(p) {
        var fp = mapPath(p);
        return fso().GetParentFolderName(fp);
    }

    function createDirRecursive(dirPath) {
        dirPath = mapPath(dirPath);
        var o = fso();
        if (o.FolderExists(dirPath)) return true;
        var parent = o.GetParentFolderName(dirPath);
        if (parent && parent !== dirPath) createDirRecursive(parent);
        o.CreateFolder(dirPath);
        return true;
    }

    /* 列出目录下指定后缀文件 */
    function listFiles(dir, ext) {
        var out = [];
        try {
            var folder = fso().GetFolder(mapPath(dir));
            var files = folder.Files;
            var e = new Enumerator(files);
            for (; !e.atEnd(); e.moveNext()) {
                var name = e.item().Name;
                if (!ext || name.slice(-ext.length).toLowerCase() === ext.toLowerCase()) {
                    out.push(name);
                }
            }
        } catch (err) { }
        return out;
    }

    /* ---------------- 调试输出 ---------------- */

    function dump(obj) {
        try {
            if (typeof JSON !== "undefined" && JSON.stringify) {
                return JSON.stringify(obj, null, 2);
            }
        } catch (e) { }
        return String(obj);
    }

    return {
        setRoot: setRoot,
        getRoot: getRoot,
        mapPath: mapPath,
        joinPath: joinPath,
        isEmpty: isEmpty,
        trim: trim,
        toStr: toStr,
        toInt: toInt,
        toBool: toBool,
        inArray: inArray,
        isArray: isArray,
        upper: upper,
        lower: lower,
        now: now,
        getExt: getExt,
        hashCode: hashCode,
        extend: extend,
        format: format,
        randomStr: randomStr,
        randomNum: randomNum,
        sizeToBytes: sizeToBytes,
        formatDate: formatDate,
        jsStringLiteral: jsStringLiteral,
        fso: fso,
        fileExists: fileExists,
        dirExists: dirExists,
        readFile: readFile,
        writeFile: writeFile,
        appendFile: appendFile,
        parentDir: parentDir,
        createDirRecursive: createDirRecursive,
        listFiles: listFiles,
        dump: dump
    };
})();
%>
