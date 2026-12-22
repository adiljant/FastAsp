<%@Language="JScript" CodePage="65001"%>
<h1><%= e(title) %></h1>
<% for (var i = 0; i < list.length; i++) { var a = list[i]; %>
    <div class="article-item">
        <a href="<%= U("Article/show", { id: a.id }) %>"><%= e(a.title) %></a>
        <p><%= e(a.summary) %></p>
    </div>
<% } %>
<%= pager %>
