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

    /* 严格 JSON 解析（递归下降，不依赖 eval，ES3 兼容） */
    function decode(text) {
        if (text === null || text === undefined) return null;
        var s = String(text);
        if (s.charCodeAt(0) === 0xFEFF) s = s.substring(1);
        var i = 0, n = s.length;
        function skipWs() {
            while (i < n) {
                var c = s.charAt(i);
                if (c === " " || c === "\t" || c === "\r" || c === "\n") i++;
                else break;
            }
        }
        function fail() { throw { jsonError: true, message: "JSON 解析失败 @" + i }; }
        function parseString() {
            var quote = s.charAt(i);
            if (quote !== '"' && quote !== "'") fail();
            i++;
            var out = "";
            while (i < n) {
                var c = s.charAt(i++);
                if (c === quote) return out;
                if (c !== "\\") { out += c; continue; }
                if (i >= n) fail();
                var esc = s.charAt(i++);
                if (esc === '"') out += '"';
                else if (esc === "'") out += "'";
                else if (esc === "\\") out += "\\";
                else if (esc === "/") out += "/";
                else if (esc === "b") out += "\b";
                else if (esc === "f") out += "\f";
                else if (esc === "n") out += "\n";
                else if (esc === "r") out += "\r";
                else if (esc === "t") out += "\t";
                else if (esc === "u") {
                    if (i + 4 > n) fail();
                    var code = parseInt(s.substring(i, i + 4), 16);
                    if (isNaN(code)) fail();
                    out += String.fromCharCode(code);
                    i += 4;
                } else fail();
            }
            fail();
        }
        function parseNumber() {
            var st = i;
            if (s.charAt(i) === "-") i++;
            while (i < n && /[0-9]/.test(s.charAt(i))) i++;
            if (s.charAt(i) === ".") { i++; while (i < n && /[0-9]/.test(s.charAt(i))) i++; }
            if (s.charAt(i) === "e" || s.charAt(i) === "E") {
                i++;
                if (s.charAt(i) === "+" || s.charAt(i) === "-") i++;
                while (i < n && /[0-9]/.test(s.charAt(i))) i++;
            }
            var numStr = s.substring(st, i);
            if (numStr === "" || numStr === "-" || isNaN(Number(numStr))) fail();
            return Number(numStr);
        }
        function parseValue() {
            skipWs();
            if (i >= n) fail();
            var c = s.charAt(i);
            if (c === "{") return parseObject();
            if (c === "[") return parseArray();
            if (c === '"' || c === "'") return parseString();
            if (c === "-" || (c >= "0" && c <= "9")) return parseNumber();
            if (s.substring(i, i + 4) === "true") { i += 4; return true; }
            if (s.substring(i, i + 5) === "false") { i += 5; return false; }
            if (s.substring(i, i + 4) === "null") { i += 4; return null; }
            fail();
        }
        function parseObject() {
            i++; /* { */
            var obj = {};
            skipWs();
            if (s.charAt(i) === "}") { i++; return obj; }
            while (i < n) {
                skipWs();
                var key = parseString();
                skipWs();
                if (s.charAt(i) !== ":") fail();
                i++;
                obj[key] = parseValue();
                skipWs();
                var c = s.charAt(i++);
                if (c === "}") return obj;
                if (c !== ",") fail();
            }
            fail();
        }
        function parseArray() {
            i++; /* [ */
            var arr = [];
            skipWs();
            if (s.charAt(i) === "]") { i++; return arr; }
            while (i < n) {
                arr.push(parseValue());
                skipWs();
                var c = s.charAt(i++);
                if (c === "]") return arr;
                if (c !== ",") fail();
            }
            fail();
        }
        try {
            var v = parseValue();
            skipWs();
            return i >= n ? v : null;
        } catch (e) {
            return null;
        }
    }

    return { stringify: encode, parse: decode };
})();
%>
