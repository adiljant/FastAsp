<%@Language="JScript" CodePage="65001"%>
<h1><%= e(title) %></h1>
<form method="post" enctype="multipart/form-data" action="<%= U("Index/submit") %>">
    <%= Sec.field() %>
    <p>用户名（3-20 位）：<input type="text" name="username" /></p>
    <p>邮箱：<input type="text" name="email" /></p>
    <p>个人主页（可选，URL）：<input type="text" name="homepage" /></p>
    <p>验证码：<input type="text" name="captcha" style="width:90px" />
        <img src="/captcha.asp" onclick="this.src='/captcha.asp?_='+Math.random()" alt="点击刷新验证码" style="vertical-align:middle" /></p>
    <p>头像（jpg/png/gif/bmp/webp）：<input type="file" name="avatar" /></p>
    <p><button type="submit">提交表单</button></p>
</form>
