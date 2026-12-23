<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Str.asp
 * 字符串扩展类（静态单例 FastStr）：大小写、裁剪、截取、查找、拆分、
 * 截断与填充；纯 ES3 兼容，输入 null / undefined 按空串处理
 * ========================================================================== */

var FastStr = (function () {

    function str(v) { return v === null || v === undefined ? "" : String(v); }

    function len(s) { return str(s).length; }
    function trim(s) { return F.trim(s); }
    function ltrim(s) { return str(s).replace(/^\s+/, ""); }
    function rtrim(s) { return str(s).replace(/\s+$/, ""); }
    function lower(s) { return F.lower(s); }
    function upper(s) { return F.upper(s); }

    function ucfirst(s) {
        s = str(s);
        return s === "" ? "" : s.charAt(0).toUpperCase() + s.substring(1).toLowerCase();
    }

    function ucwords(s) {
        return str(s).toLowerCase().replace(/(^|\s)([a-z])/g, function (m, sp, ch) {
            return sp + ch.toUpperCase();
        });
    }

    function substr(s, start, len) {
        s = str(s);
        var n = s.length;
        if (start < 0) start = Math.max(0, n + start);
        if (len === undefined) return s.substring(start);
        if (len < 0) { var end = n + len; return s.substring(start, end < start ? start : end); }
        return s.substring(start, start + len);
    }

    function replace(search, replace, subject) {
        if (search === "") return str(subject);
        return str(subject).split(String(search)).join(String(replace === null || replace === undefined ? "" : replace));
    }

    function pos(haystack, needle, offset) {
        return str(haystack).indexOf(String(needle), offset || 0);
    }

    function contains(haystack, needle) { return pos(haystack, needle) >= 0; }

    function startsWith(s, prefix) { return str(s).indexOf(str(prefix)) === 0; }
    function endsWith(s, suffix) {
        s = str(s); suffix = str(suffix);
        return suffix === "" ? true : s.length >= suffix.length &&
            s.substring(s.length - suffix.length) === suffix;
    }

    function explode(sep, s, limit) {
        var parts = str(s).split(String(sep));
        if (limit === undefined || limit === null) return parts;
        if (limit > 0) {
            if (parts.length <= limit) return parts;
            var head = parts.slice(0, limit - 1);
            head.push(parts.slice(limit - 1).join(String(sep)));
            return head;
        }
        if (limit < 0) return parts.slice(0, Math.max(0, parts.length + limit));
        return [str(s)];
    }

    function implode(glue, arr) {
        if (!F.isArray(arr)) return "";
        var out = [], i;
        for (i = 0; i < arr.length; i++) out.push(arr[i] === null || arr[i] === undefined ? "" : arr[i]);
        return out.join(String(glue === null || glue === undefined ? "" : glue));
    }

    /* 按字符数截断，超出追加后缀 */
    function limit(s, n, suffix) {
        s = str(s);
        if (s.length <= n) return s;
        return s.substring(0, n) + (suffix === undefined ? "..." : suffix);
    }

    function repeat(s, n) {
        var out = "", i;
        for (i = 0; i < Number(n || 0); i++) out += str(s);
        return out;
    }

    function padLeft(s, n, pad) {
        s = str(s); pad = str(pad || " ");
        while (s.length < n) s = pad + s;
        return s.substring(0, Math.max(n, s.length));
    }

    function padRight(s, n, pad) {
        s = str(s); pad = str(pad || " ");
        while (s.length < n) s += pad;
        return s.substring(0, Math.max(n, s.length));
    }

    function random(len) { return F.randomStr(len || 6); }

    return {
        len: len,
        trim: trim,
        ltrim: ltrim,
        rtrim: rtrim,
        lower: lower,
        upper: upper,
        ucfirst: ucfirst,
        ucwords: ucwords,
        substr: substr,
        replace: replace,
        pos: pos,
        contains: contains,
        startsWith: startsWith,
        endsWith: endsWith,
        explode: explode,
        implode: implode,
        limit: limit,
        repeat: repeat,
        padLeft: padLeft,
        padRight: padRight,
        random: random
    };
})();
%>
