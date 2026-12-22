<%@Language="JScript" CodePage="65001"%>
<h1><%= e(article.title) %></h1>
<p><%= e(article.summary) %></p>
<p>文章编号：<%= article.id %></p>
<p><a href="<%= U("Article/index") %>">← 返回列表</a></p>
