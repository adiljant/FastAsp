<%@Language="JScript" CodePage="65001"%>
<h1><%= e(title) %></h1>
<form method="post" action="<%= U("Index/login") %>">
    <%= (view.access() && view.access().cfg.enabled && view.access().cfg.token) ? view.access().tokenField("Index/login") : Sec.field() %>
    <p>账号：<input type="text" name="username" /></p>
    <p>密码：<input type="password" name="password" /></p>
    <p><button type="submit">登录</button></p>
</form>
<p style="color:#888">演示账号 admin / 123456</p>
