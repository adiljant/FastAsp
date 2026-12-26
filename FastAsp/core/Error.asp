<%
/* ==========================================================================
 * FastAsp / Error.asp
 * 统一异常与错误页处理：Ajax 返回 JSON，普通请求输出友好页面；
 * debug 开启时显示详细错误信息，关闭时只显示通用提示
 * ========================================================================== */

var FastError = (function () {

    function isAjax() {
        try { return FastAsp.request.isAjax() || FastAsp.request.isJson(); } catch (e) { return false; }
    }

    function report(err, where) {
        var debug = FastAsp.config.debug;
        var msg = (err && err.description) ? err.description : String(err);
        var number = (err && err.number) ? err.number : "";

        try { Log.error(where + ": " + msg + (number !== "" ? " (" + number + ")" : "")); } catch (e) { }

        if (isAjax()) {
            var body = { code: 0, msg: debug ? (where + ": " + msg) : "服务器内部错误", data: null };
            FastAsp.response.status("500 Internal Server Error");
            FastAsp.response.setHeader("Content-Type", "application/json; charset=utf-8");
            FastAsp.response.write(Json.stringify(body));
            FastAsp.response.end();
            return;
        }

        FastAsp.response.status("500 Internal Server Error");
        var html = "<div style='padding:24px;font-family:Arial,sans-serif;max-width:720px;margin:0 auto'>" +
            "<h2>FastAsp 错误提示</h2>";
        if (debug) {
            html += "<p><b>位置：</b>" + Security.htmlEncode(where) + "</p>" +
                "<p><b>错误号：</b>" + Security.htmlEncode(String(number)) + "</p>" +
                "<pre style='background:#f5f5f5;padding:12px;border:1px solid #eee'>" +
                Security.htmlEncode(msg) + "</pre>";
        } else {
            html += "<p>服务器内部错误，请稍后重试。</p>";
        }
        html += "<p><a href='javascript:history.back()'>返回上一页</a></p></div>";
        FastAsp.response.write(html);
        FastAsp.response.end();
    }

    function notFound() {
        if (isAjax()) {
            FastAsp.response.json({ code: 404, msg: "页面不存在", data: null }, "404 Not Found");
            return;
        }
        FastAsp.response.status("404 Not Found");
        FastAsp.response.write("<div style='padding:40px;font-family:Arial,sans-serif;text-align:center'>" +
            "<h2>404</h2><p>请求的页面不存在</p>" +
            "<p><a href='/'>返回首页</a></p></div>");
        FastAsp.response.end();
    }

    return { report: report, notFound: notFound };
})();
%>
