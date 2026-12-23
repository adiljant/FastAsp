<%@ Language="JScript" CodePage="65001" %>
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
        /* 事件属性 onxxx="..." / onxxx='...' / onxxx=... */
        t = t.replace(/\son\w+\s*=\s*("[^"]*"|'[^']*'|[^\s>]+)/gi, "");
        /* 伪协议 */
        t = t.replace(/javascript\s*:/gi, "");
        t = t.replace(/vbscript\s*:/gi, "");
        t = t.replace(/data\s*:\s*text\/html/gi, "");
        /* 内联 iframe / object / embed */
        t = t.replace(/<(iframe|object|embed|link|meta)[\s\S]*?>/gi, "");
        /* HTML 注释 */
        t = t.replace(/<!--[\s\S]*?-->/g, "");
        return t;
    }

    /* SQL 字符串转义：单引号双写（ACCESS / MSSQL / MySQL 通用） */
    function sqlEscape(v) {
        if (v === null || v === undefined) return "";
        return String(v).replace(/'/g, "''");
    }

    /* 增强版 SQL 安全：转义 + 剥离注释与危险关键字（参数值场景使用） */
    function sqlSafe(v) {
        var t = sqlEscape(v);
        t = t.replace(/--/g, "").replace(/\/\*/g, "").replace(/\*\//g, "");
        return t;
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
            t = F.randomStr(16) + F.randomNum(6);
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
        return String(saved) === String(tokenValue);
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
        checkCsrf: check
    };
})();
%>
