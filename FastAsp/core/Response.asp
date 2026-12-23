<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Response.asp
 * 响应对象封装：输出、JSON、跳转、头、状态码、Cookie、下载、结束
 * ========================================================================== */

function FastResponse() {
    this._ended = false;
}

FastResponse.prototype.write = function (str) {
    if (this._ended) return;
    Response.Write(str);
};

FastResponse.prototype.setHeader = function (name, value) {
    Response.AddHeader(name, value);
};

FastResponse.prototype.contentType = function (ct, charset) {
    Response.ContentType = ct || "text/html";
    if (charset) Response.Charset = charset;
};

FastResponse.prototype.status = function (code) {
    Response.Status = String(code);
};

/* 输出 JSON；data 可为对象或已序列化字符串 */
FastResponse.prototype.json = function (data, code) {
    if (code) this.status(code);
    this.setHeader("Content-Type", "application/json; charset=utf-8");
    var body = (typeof data === "string") ? data : Json.stringify(data);
    this.write(body);
    this.end();
};

FastResponse.prototype.redirect = function (url) {
    Response.Redirect(url);
    this._ended = true;
};

FastResponse.prototype.cookie = function (name, value, opts) {
    FA_Cookie(name, value, opts);
};

/* 文件下载 */
FastResponse.prototype.download = function (filePath, suggestName) {
    var physical = F.mapPath(filePath);
    if (!F.fileExists(physical)) {
        this.status("404 Not Found");
        this.write("File not found");
        this.end();
        return;
    }
    var stream = Server.CreateObject("ADODB.Stream");
    stream.Type = 1;
    stream.Open();
    stream.LoadFromFile(physical);
    var name = suggestName || physical.replace(/^[\\\/]+/, "").split(/[\\\/]/).pop();
    this.setHeader("Content-Disposition", "attachment; filename=\"" + name + "\"");
    this.setHeader("Content-Length", String(stream.Size));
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
