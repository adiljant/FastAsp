<%
/* ==========================================================================
 * FastAsp / Security.asp
 * 安全组件：HTML 转义、XSS 过滤、SQL 转义、CSRF Token
 * ========================================================================== */

var Security = (function () {

    /* HTML 实体编码（视图输出默认走这里，防 XSS 反射） */
    function htmlEncode(s) {
        if (s === null || s === undefined) return "";
        return String(s)
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
            .replace(/"/g, "&quot;")
            .replace(/'/g, "&#39;");
    }

    function htmlDecode(s) {
        if (s === null || s === undefined) return "";
        return String(s)
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">")
            .replace(/&quot;/g, '"').replace(/&#39;/g, "'")
            .replace(/&amp;/g, "&");
    }

    /* 去除全部 HTML 标签 */
    function stripTags(s) {
        if (s === null || s === undefined) return "";
        return String(s).replace(/<[^>]*>/g, "");
    }

    /* XSS 清洗：删除脚本块、事件属性、javascript: 伪协议 */
    function xssClean(s) {
        if (s === null || s === undefined) return "";
        var t = String(s);
        /* <script> 块（含内联文本） */
        t = t.replace(/<script[\s\S]*?<\/script>/gi, "");
        /* 事件属性 onxxx=...（同时匹配空白、斜杠及引号紧贴场景） */
        t = t.replace(/[\s\/"']on\w+\s*=\s*("[^"]*"|'[^']*'|[^\s>]+)/gi, " ");
        /* 伪协议（含常见实体/空白绕过） */
        t = t.replace(/j\s*a\s*v\s*a\s*s\s*c\s*r\s*i\s*p\s*t\s*:/gi, "");
        t = t.replace(/vbscript\s*:/gi, "");
        t = t.replace(/data\s*:\s*text\/html/gi, "");
        /* 内联危险标签 */
        t = t.replace(/<\/?(iframe|object|embed|link|meta|style|svg|math|details)[\s\S]*?>/gi, "");
        /* HTML 注释 */
        t = t.replace(/<!--[\s\S]*?-->/g, "");
        return t;
    }

    /* SQL 字符串转义：单引号双写；MySQL 额外转义反斜杠序列（未开 NO_BACKSLASH_ESCAPES 时 \\ 会被当转义符） */
    function sqlEscape(v, driver) {
        if (v === null || v === undefined) return "";
        var s = String(v);
        if (String(driver || "").toUpperCase() === "MYSQL") {
            s = s.replace(/\\/g, "\\\\").replace(/'/g, "\\'");
            s = s.replace(/\0/g, "\\0").replace(/\n/g, "\\n").replace(/\r/g, "\\r").replace(/\x1a/g, "\\Z");
            return s;
        }
        return s.replace(/'/g, "''");
    }

    /* 增强版 SQL 安全：参数值转义（不做关键字剥离，避免破坏合法数据；仅去除 NUL） */
    function sqlSafe(v, driver) {
        var t = sqlEscape(v, driver);
        return t.replace(/\u0000/g, "");
    }

    /* 整型强制转换（用于 id 等数值参数，杜绝注入） */
    function intSafe(v) {
        var n = parseInt(v, 10);
        return isNaN(n) ? 0 : n;
    }

    /* CSRF Token（存 Session） */
    var TOKEN_KEY = "FastAspCsrfToken";

    function token() {
        var t = FA_Session(TOKEN_KEY);
        if (F.isEmpty(t)) {
            t = F.randomToken(40);
            FA_Session(TOKEN_KEY, t);
        }
        return t;
    }

    function field() {
        return '<input type="hidden" name="_csrf" value="' + htmlEncode(token()) + '" />';
    }

    function check(tokenValue) {
        var saved = FA_Session(TOKEN_KEY);
        if (F.isEmpty(saved) || F.isEmpty(tokenValue)) return false;
        return Hash.hashEqual(saved, tokenValue);
    }

    /* 重置令牌（登录后调用，防会话固定） */
    function resetToken() {
        FA_Session(TOKEN_KEY, null);
        return token();
    }

    return {
        htmlEncode: htmlEncode,
        htmlDecode: htmlDecode,
        stripTags: stripTags,
        xssClean: xssClean,
        sqlEscape: sqlEscape,
        sqlSafe: sqlSafe,
        intSafe: intSafe,
        token: token,
        field: field,
        checkCsrf: check,
        resetToken: resetToken
    };
})();
%>
