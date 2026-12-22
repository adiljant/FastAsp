<%@Language="JScript" CodePage="65001"%>
<h1><%= e(title) %></h1>
<p>ID：<%= item.id %></p>
<p>昵称：<%= e(item.name) %></p>
<p><a href="<%= U("User/index") %>">← 返回列表</a></p>
