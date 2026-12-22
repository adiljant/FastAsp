<%@Language="JScript" CodePage="65001"%>
<h1><%= e(title) %></h1>
<p>欢迎使用 <b>FastAsp</b> —— 跑在经典 ASP（JScript）上的现代化 MVC 框架，为老 ASP 开发者平滑过渡而设计。</p>
<ul>
    <li>多应用：<code>apps/home</code>、<code>apps/admin</code>、<code>apps/api</code> 互不干扰</li>
    <li>多入口：<code>index.asp</code>、<code>admin.asp</code>、<code>api.asp</code> 分别绑定应用</li>
    <li>Request / Response 封装：参数、Cookie、Header、JSON、跳转、下载</li>
    <li>表单验证 + multipart 上传类，扩展名校验与大小限制</li>
    <li>内置 XSS 转义清洗、SQL 安全转义、CSRF Token</li>
</ul>
<p><a href="<%= U("Article/index") %>">查看文章示例 →</a></p>
