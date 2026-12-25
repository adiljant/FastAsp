<%@Language="JScript" CodePage="65001"%>
<%
/* FastAsp 拦截落地页：源码目录 / 运行时数据 / 敏感扩展名被 URL Rewrite 转发到此，
   统一返回 404（不泄露资源是否存在）。独立页，不依赖框架。 */
Response.Status = "404 Not Found";
Response.ContentType = "text/html";
Response.Charset = "utf-8";
Response.Write("<!DOCTYPE html><html><head><meta charset='utf-8'><title>404</title></head>" +
    "<body style='font-family:Arial,sans-serif;text-align:center;padding:60px;color:#333'>" +
    "<h2>404</h2><p>请求的资源不存在或禁止访问</p><p><a href='/'>返回首页</a></p></body></html>");
Response.End();
%>