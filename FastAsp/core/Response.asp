<%
/* ==========================================================================
 * FastAsp / Response.asp
 * 响应对象封装：输出、JSON、跳转、头、状态码、Cookie、下载、结束
 * ========================================================================== */

function FastResponse() {
    this._ended = false;
    this._statusSent = false;
}

var _STATUS_TEXT = {
    200: "OK", 201: "Created", 202: "Accepted", 204: "No Content",
    301: "Moved Permanently", 302: "Found", 303: "See Other", 304: "Not Modified",
    307: "Temporary Redirect", 308: "Permanent Redirect",
    400: "Bad Request", 401: "Unauthorized", 403: "Forbidden", 404: "Not Found",
    405: "Method Not Allowed", 406: "Not Acceptable", 408: "Request Timeout",
    409: "Conflict", 410: "Gone", 413: "Payload Too Large", 415: "Unsupported Media Type",
    422: "Unprocessable Entity", 429: "Too Many Requests",
    500: "Internal Server Error", 501: "Not Implemented", 502: "Bad Gateway",
    503: "Service Unavailable", 504: "Gateway Timeout"
};

FastResponse.prototype.write = function (str) {
    if (this._ended) return;
    Response.Write(str);
};

FastResponse.prototype.setHeader = function (name, value) {
    try { Response.AddHeader(String(name), String(value)); } catch (e) { }
};

FastResponse.prototype.contentType = function (ct, charset) {
    Response.ContentType = ct || "text/html";
    if (charset) Response.Charset = charset;
};

/* 状态行：接受数字码或完整状态串；数字自动补标准原因短语 */
FastResponse.prototype.status = function (code) {
    if (code === null || code === undefined || code === "") return;
    var s = String(code).replace(/[\r\n]/g, "");
    if (/^\d+$/.test(s)) {
        var n = parseInt(s, 10);
        s = n + " " + (_STATUS_TEXT[n] || "Status");
    }
    try { Response.Status = s; } catch (e) { }
};

/* 输出 JSON；data 可为对象或已序列化字符串 */
FastResponse.prototype.json = function (data, code) {
    if (this._ended) return;
    if (code) this.status(code);
    Response.ContentType = "application/json";
    Response.Charset = "utf-8";
    var body = (typeof data === "string") ? data : Json.stringify(data);
    this.write(body);
    this.end();
};

FastResponse.prototype.redirect = function (url) {
    if (this._ended) return;
    var u = String(url === null || url === undefined ? "" : url).replace(/[\r\n]/g, "");
    if (u === "") return;
    Response.Redirect(u);
    this._ended = true;
};

FastResponse.prototype.cookie = function (name, value, opts) {
    FA_Cookie(name, value, opts);
};

/* 文件下载：路径限制在站点根内（规范化后比对），文件名做 RFC 5987 编码并过滤头注入字符 */
FastResponse.prototype.download = function (filePath, suggestName) {
    if (this._ended) return;
    var physical;
    try { physical = F.mapPath(filePath); } catch (eMap) {
        this.status(403);
        this.write("Forbidden");
        this.end();
        return;
    }
    var root = F.getRoot();
    if (root) {
        /* 规范化（折叠 .. / .、统一斜杠、转小写）后再比对，避免 "E:\aspweb\..\x" 前缀误判 */
        var rootNorm = F.normalizePath(root).replace(/\\+$/g, "");
        var physNorm = F.normalizePath(physical);
        if (physNorm !== rootNorm && physNorm.indexOf(rootNorm + "\\") !== 0) {
            this.status(403);
            this.write("Forbidden");
            this.end();
            return;
        }
    }
    if (!F.fileExists(physical)) {
        this.status(404);
        this.write("File not found");
        this.end();
        return;
    }
    var stream = Server.CreateObject("ADODB.Stream");
    stream.Type = 1;
    stream.Open();
    stream.LoadFromFile(physical);
    var name = suggestName || physical.replace(/^[\\\/]+/, "").split(/[\\\/]/).pop();
    name = String(name).replace(/[\r\n"\\\/]/g, "_");
    var asciiName = name.replace(/[^\x20-\x7E]/g, "_");
    this.setHeader("Content-Disposition",
        'attachment; filename="' + asciiName + '"; filename*=UTF-8\'\'' + encodeURIComponent(name));
    this.setHeader("Content-Length", String(stream.Size));
    this.setHeader("X-Content-Type-Options", "nosniff");
    Response.ContentType = "application/octet-stream";
    Response.BinaryWrite(stream.Read());
    stream.Close();
    this.end();
};

FastResponse.prototype.end = function () {
    if (this._ended) return;
    this._ended = true;
    Response.End();
};
%>