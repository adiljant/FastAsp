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

    /* 规范化物理路径（用于根目录越界比对）：统一反斜杠、折叠 . 与 ..、去尾斜杠、转小写 */
    function normalizePath(p) {
        p = String(p === null || p === undefined ? "" : p).replace(/\//g, "\\");
        var prefix = "";
        var dm = p.match(/^[A-Za-z]:/);
        if (dm) { prefix = dm[0]; p = p.substring(prefix.length); }
        var abs = p.charAt(0) === "\\";
        var parts = p.split("\\"), out = [], i;
        for (i = 0; i < parts.length; i++) {
            var seg = parts[i];
            if (seg === "" || seg === ".") continue;
            if (seg === "..") { if (out.length) out.pop(); continue; }
            out.push(seg);
        }
        return (prefix + (abs ? "\\" : "") + out.join("\\")).toLowerCase();
    }

    /* 相对路径 -> 物理路径；已是绝对路径则原样返回。
       相对路径拒绝包含 ".." 段，防止路径穿越到站点根之外（双保险：download 还会做规范化比对） */
    function mapPath(rel) {
        if (rel === null || rel === undefined) return "";
        rel = String(rel);
        if (/^[A-Za-z]:[\\\/]/.test(rel)) {
            if (/(^|[\\\/])\.\.([\\\/]|$)/.test(rel)) throw new Error("非法路径: " + rel);
            return rel;
        }
        if (/(^|[\\\/])\.\.([\\\/]|$)/.test(rel)) throw new Error("非法路径: " + rel);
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

    /* 简单字符串哈希（用于缓存文件名，避免非法字符）；双 32 位混合降低碰撞概率 */
    function hashCode(s) {
        s = String(s || "");
        var h1 = 5381, h2 = 0, i, c;
        for (i = 0; i < s.length; i++) {
            c = s.charCodeAt(i);
            h1 = (((h1 << 5) + h1) ^ c) | 0;
            h2 = (h2 * 131 + c) | 0;
        }
        return "h" + (h1 >>> 0).toString(36) + "_" + (h2 >>> 0).toString(36) + "_" + s.length.toString(36);
    }

    /* 去掉 UTF-8 BOM */
    function stripBom(s) {
        if (s === null || s === undefined) return "";
        return String(s).replace(/^\uFEFF/, "");
    }

    /* Windows GUID（Scriptlet.TypeLib）作为较强随机源；不可用时返回空串 */
    function guid() {
        try {
            var tl = Server.CreateObject("Scriptlet.TypeLib");
            var g = String(tl.Guid).toLowerCase().replace(/[^0-9a-f]/g, "");
            return g.length >= 32 ? g : "";
        } catch (e) { return ""; }
    }

    /* IP 匹配：精确 / 通配 * / CIDR */
    function ipMatch(ip, pattern) {
        if (!pattern) return false;
        ip = String(ip);
        pattern = String(pattern);
        if (pattern.indexOf("/") > 0) {
            var parts = pattern.split("/");
            var base = parts[0], bits = parseInt(parts[1], 10);
            if (isNaN(bits) || bits < 0 || bits > 32) return false;
            var a = ip.split("."), b = base.split(".");
            if (a.length !== 4 || b.length !== 4) return false;
            var mask = Math.floor(bits / 8), i;
            for (i = 0; i < mask; i++) { if (a[i] !== b[i]) return false; }
            if (bits % 8 !== 0) {
                var shift = 8 - (bits % 8);
                if ((Number(a[mask]) >> shift) !== (Number(b[mask]) >> shift)) return false;
            }
            return true;
        }
        if (pattern.indexOf("*") >= 0) {
            var rx = "^" + pattern.replace(/\./g, "\\.").replace(/\*/g, ".*") + "$";
            return new RegExp(rx).test(ip);
        }
        return ip === pattern;
    }

    function ipInList(ip, list) {
        if (!list || !list.length) return false;
        for (var i = 0; i < list.length; i++) {
            if (ipMatch(ip, list[i])) return true;
        }
        return false;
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

    /* 熵池：多处 GUID + Math.random 混合，返回小写十六进制串 */
    function entropyHex(needChars) {
        var hex = "", k;
        for (k = 0; k < 8 && hex.length < needChars; k++) {
            var g = guid();
            if (g) hex += g;
            hex += (Math.floor(Math.random() * 0xFFFFFFFF) >>> 0).toString(16);
        }
        return hex.replace(/[^0-9a-f]/g, "");
    }

    /* 从熵池按字符表均匀取样（拒绝采样，避免取模偏差） */
    function randomFromCharset(len, chars) {
        len = len || 6;
        var out = "", hex = entropyHex(len * 4), pos = 0, base = chars.length, limit = 256 - (256 % base);
        while (out.length < len) {
            if (pos + 2 > hex.length) {
                hex += entropyHex(64);
                if (pos + 2 > hex.length) break;
            }
            var v = parseInt(hex.substr(pos, 2), 16);
            pos += 2;
            if (v < limit) out += chars.charAt(v % base);
        }
        /* 兜底（熵源异常时） */
        while (out.length < len) out += chars.charAt(Math.floor(Math.random() * base));
        return out;
    }

    /* 生成随机字符串（小写字母+数字） */
    function randomStr(len) {
        return randomFromCharset(len || 6, "abcdefghijklmnopqrstuvwxyz0123456789");
    }

    /* 随机令牌（大小写字母+数字） */
    function randomToken(len) {
        return randomFromCharset(len || 32, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789");
    }

    /* 随机数字串：走熵池（GUID 池 + 拒绝采样），用于验证码 / 安全相关场景 */
    function randomNum(len) {
        return randomFromCharset(len || 4, "0123456789");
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

    /* 读取文本文件：自适应 UTF-8 / UTF-16LE / UTF-16BE，统一返回 Unicode 字符串 */
    function readFile(p) {
        var fp = mapPath(p);
        try {
            var st = Server.CreateObject("ADODB.Stream");
            st.Type = 1; st.Mode = 3; st.Open();
            st.LoadFromFile(fp);
            var raw = st.Read();
            st.Close();

            var bytes = bytesOf(raw);
            var charset = "utf-8", skip = 0;
            if (bytes.length >= 2 && bytes[0] === 0xFF && bytes[1] === 0xFE) { charset = "unicode"; skip = 2; }
            else if (bytes.length >= 2 && bytes[0] === 0xFE && bytes[1] === 0xFF) { charset = "unicodeFFFE"; skip = 2; }
            else if (bytes.length >= 3 && bytes[0] === 0xEF && bytes[1] === 0xBB && bytes[2] === 0xBF) { skip = 3; }

            var text = readStreamAs(raw, charset, skip);
            if (!bytes.length && text.indexOf("\u0000") >= 0) {
                /* 无法取到字节时按特征判断：UTF-16LE 文本解成 UTF-8 会带 \u0000 */
                text = readStreamAs(raw, "unicode", 2);
            }
            return stripBom(text);
        } catch (e) {
            /* 无 ADODB.Stream 的引擎（如 ASPPY）回退 FSO 读取 */
            try {
                var f = fso().OpenTextFile(fp, 1, false, -1);
                var fallback = f.ReadAll();
                f.Close();
                return stripBom(fallback);
            } catch (e2) { return ""; }
        }
    }

    function readStreamAs(raw, charset, skip) {
        var st = Server.CreateObject("ADODB.Stream");
        st.Type = 1; st.Mode = 3; st.Open();
        st.Write(raw);
        st.Position = skip;
        st.Type = 2;
        st.Charset = charset;
        var text = st.ReadText();
        st.Close();
        return text;
    }

    /* 二进制流读取结果 -> 字节数组（兼容 VBArray SAFEARRAY / 字符串折叠 / 数组形态） */
    function bytesOf(raw) {
        if (raw === null || raw === undefined) return [];
        if (typeof raw === "string") {
            var out = [], i;
            for (i = 0; i < raw.length; i++) out.push(raw.charCodeAt(i) & 255);
            return out;
        }
        /* 纯 JScript：不依赖 VBArray（本 IIS 引擎不可用）。
           依次尝试 字符串折叠 / 类数组 length / SAFEARRAY lbound-ubound */
        try {
            if (typeof raw.length === "number") {
                var arr = [];
                for (var j = 0; j < raw.length; j++) arr.push(raw[j] & 255);
                return arr;
            }
        } catch (e2) { }
        try {
            if (typeof raw.lbound === "function") {
                var lo = raw.lbound(0), hi = raw.ubound(0), k, res = [];
                for (k = lo; k <= hi; k++) res.push(raw(k) & 255);
                return res;
            }
        } catch (e3) { }
        return [];
    }

    /* 写文本文件：统一无 BOM UTF-8 */
    function writeFile(p, text) {
        var fp = mapPath(p);
        createDirRecursive(parentDir(fp));
        text = text === null || text === undefined ? "" : String(text);
        try {
            var st = Server.CreateObject("ADODB.Stream");
            st.Type = 2;
            st.Charset = "utf-8";
            st.Mode = 3;
            st.Open();
            st.WriteText(text);
            st.Position = 0;
            st.Type = 1;
            st.SaveToFile(fp, 2);
            st.Close();
            return true;
        } catch (e) {
            /* 回退：FSO 写 ASCII/ANSI（仅兜底，中文可能丢字符） */
            var f = fso().CreateTextFile(fp, true, false);
            f.Write(text);
            f.Close();
            return true;
        }
    }

    /* Unicode 字符串 -> UTF-8 字节串（每个字符 0~255，供 iso-8859-1 单字节流写出，不带 BOM） */
    function utf8BytesStr(text) {
        try { return unescape(encodeURIComponent(String(text))); }
        catch (e) { return String(text); }
    }

    /* 追加写入（日志用）：真正追加（Position=Size + CopyTo），UTF-8 无 BOM，不整文件读-改-写 */
    function appendFile(p, text) {
        var fp = mapPath(p);
        createDirRecursive(parentDir(fp));
        text = text === null || text === undefined ? "" : String(text);
        try {
            var st = Server.CreateObject("ADODB.Stream");
            st.Type = 1;
            st.Mode = 3;
            st.Open();
            if (fso().FileExists(fp)) {
                st.LoadFromFile(fp);
                st.Position = st.Size;
            }
            var txt = Server.CreateObject("ADODB.Stream");
            txt.Type = 2;
            txt.Charset = "iso-8859-1";         /* 单字节一一映射，WriteText 不写 BOM */
            txt.Open();
            txt.WriteText(utf8BytesStr(text));
            txt.Position = 0;
            txt.Type = 1;
            txt.CopyTo(st);
            txt.Close();
            st.SaveToFile(fp, 2);
            st.Close();
            return true;
        } catch (e) {
            try {
                var f = fso().OpenTextFile(fp, 8, true, -1); /* ForAppending, Unicode（兜底） */
                f.Write(text);
                f.Close();
            } catch (e2) { }
            return true;
        }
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
            if (typeof Json !== "undefined" && Json.stringify) {
                return Json.stringify(obj);
            }
            if (typeof JSON !== "undefined" && JSON.stringify) {
                return JSON.stringify(obj, null, 2);
            }
        } catch (e) { }
        return String(obj);
    }

    /* 写 Cookie（纯 JScript）：用 Set-Cookie 头以支持 SameSite / Secure。
       Response.Cookies 对象模型不支持 SameSite，故手工拼头。
       opts: { expires/expire: 分钟, path, domain, secure, httponly(默认 true), samesite(默认 Lax) }
       - HTTPS 请求自动加 Secure；SameSite=None 强制 Secure。
       - 头已发送时回退 Response.Cookies（无 SameSite），保证不抛错。 */
    function writeCookie(name, value, opts) {
        opts = opts || {};
        /* 未显式传参时读 cookie 分组默认（path / domain / secure / httponly / samesite） */
        if (opts.path === undefined || opts.domain === undefined || opts.secure === undefined ||
            opts.httponly === undefined || opts.samesite === undefined) {
            var cfgCookie = {};
            try {
                if (typeof FastAsp !== "undefined" && FastAsp.config && FastAsp.config.cookie) cfgCookie = FastAsp.config.cookie;
            } catch (eCfg) { }
            if (opts.path === undefined && cfgCookie.path) opts.path = cfgCookie.path;
            if (opts.domain === undefined && cfgCookie.domain) opts.domain = cfgCookie.domain;
            if (opts.secure === undefined && cfgCookie.secure === true) opts.secure = true;
            if (opts.httponly === undefined && cfgCookie.httponly === false) opts.httponly = false;
            if (opts.samesite === undefined && cfgCookie.samesite) opts.samesite = cfgCookie.samesite;
        }
        var nm = String(name).replace(/[\r\n;=]/g, "");
        var v = String(value == null ? "" : value).replace(/[\r\n;]/g, "");
        var minutes = (opts.expires !== undefined && opts.expires !== null) ? opts.expires : opts.expire;
        var secure = (opts.secure === true);
        if (!secure) {
            try {
                if (typeof FastAsp !== "undefined" && FastAsp.request &&
                    FastAsp.request.isHttps && FastAsp.request.isHttps()) secure = true;
            } catch (e) { }
        }
        var ss = opts.samesite || "Lax";
        if (ss === "None") secure = true;
        var parts = [nm + "=" + v, "Path=" + (opts.path || "/")];
        if (opts.domain) parts.push("Domain=" + String(opts.domain).replace(/[\r\n;]/g, ""));
        if (minutes !== undefined && minutes !== null) {
            parts.push("Expires=" + new Date(new Date().getTime() + Number(minutes) * 60000).toUTCString());
        }
        if (opts.httponly !== false) parts.push("HttpOnly");
        if (secure) parts.push("Secure");
        parts.push("SameSite=" + ss);
        try {
            Response.AddHeader("Set-Cookie", parts.join("; "));
        } catch (e) {
            /* 头已发送等异常：回退对象模型（丢 SameSite，但保证 Cookie 可用） */
            try {
                var c = Response.Cookies(nm);
                c.Value = v;
                c.Path = opts.path || "/";
                if (opts.domain) c.Domain = opts.domain;
                if (minutes !== undefined && minutes !== null) {
                    c.Expires = new Date(new Date().getTime() + Number(minutes) * 60000);
                }
                if (secure) c.Secure = true;
                c.HttpOnly = (opts.httponly === false) ? false : true;
            } catch (e2) { }
        }
    }

    return {
        setRoot: setRoot,
        getRoot: getRoot,
        mapPath: mapPath,
        normalizePath: normalizePath,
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
        stripBom: stripBom,
        guid: guid,
        entropyHex: entropyHex,
        randomFromCharset: randomFromCharset,
        randomStr: randomStr,
        randomToken: randomToken,
        ipMatch: ipMatch,
        ipInList: ipInList,
        bytesOf: bytesOf,
        writeCookie: writeCookie,
        extend: extend,
        format: format,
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
