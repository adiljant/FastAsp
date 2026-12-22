<%@Language="JScript" CodePage="65001"%>
<h1><%= e(title) %></h1>
<% if (!list || list.length === 0) { %>
    <p>暂无用户（未配置数据库、表为空，或数据库连接不可用）。</p>
<% } else { %>
    <ul>
        <% for (var i = 0; i < list.length; i++) { var u = list[i]; %>
            <li><%= e(u.id) %> - <%= e(u.name) %>（<%= e(u.role || "会员") %>）</li>
        <% } %>
    </ul>
    <%= pager %>
<% } %>
