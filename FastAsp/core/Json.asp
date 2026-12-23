<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Json.asp
 * 极简 JSON 编解码（Classic ASP JScript 5.8 无内置 JSON，这里自带一份）
 * 支持：对象、数组、字符串、数字、布尔、null
 * ========================================================================== */

var Json = (function () {

    function encode(value) {
        if (value === null || value === undefined) return "null";
        var t = typeof value;
        if (t === "boolean") return value ? "true" : "false";
        if (t === "number") return isFinite(value) ? String(value) : "null";
        if (t === "string") return encodeString(value);
        if (t === "object") {
            if (value instanceof Array) return encodeArray(value);
            return encodeObject(value);
        }
        return "null";
    }

    function encodeString(s) {
        var out = '"', i, c, code;
        for (i = 0; i < s.length; i++) {
            c = s.charAt(i);
            code = s.charCodeAt(i);
            switch (c) {
                case '"': out += '\\"'; break;
                case '\\': out += "\\\\"; break;
                case '\b': out += "\\b"; break;
                case '\f': out += "\\f"; break;
                case '\n': out += "\\n"; break;
                case '\r': out += "\\r"; break;
                case '\t': out += "\\t"; break;
                default:
                    if (code < 32) out += "\\u" + ("0000" + code.toString(16)).slice(-4);
                    else out += c;
            }
        }
        return out + '"';
    }

    function encodeArray(arr) {
        var parts = [], i;
        for (i = 0; i < arr.length; i++) parts.push(encode(arr[i]));
        return "[" + parts.join(",") + "]";
    }

    function encodeObject(obj) {
        var parts = [], k, v;
        for (k in obj) {
            if (!obj.hasOwnProperty(k)) continue;
            v = obj[k];
            if (v === undefined || typeof v === "function") continue;
            parts.push(encodeString(k) + ":" + encode(v));
        }
        return "{" + parts.join(",") + "}";
    }

    /* 极简解析：依赖 JScript 原生 eval（受信数据场景） */
    function decode(text) {
        if (text === null || text === undefined || text === "") return null;
        var s = String(text).replace(/^\s+|\s+$/g, "");
        if (s === "") return null;
        try {
            return eval("(" + s + ")");
        } catch (e) {
            return null;
        }
    }

    return { stringify: encode, parse: decode };
})();
%>
