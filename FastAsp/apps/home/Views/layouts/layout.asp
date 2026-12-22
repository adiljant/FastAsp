<%@Language="JScript" CodePage="65001"%>
<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title><%= e(title || "FastAsp") %></title>
    <style>
        * { box-sizing: border-box; }
        body { margin: 0; font-family: "Microsoft YaHei", Arial, sans-serif; background: #f4f6f8; color: #222; }
        header { background: #2c3e50; padding: 14px 24px; }
        header a { color: #fff; margin-right: 18px; text-decoration: none; }
        header a:hover { text-decoration: underline; }
        main { max-width: 860px; margin: 24px auto; background: #fff; padding: 24px; border-radius: 8px; }
        .flash { background: #e8f5e9; border: 1px solid #a5d6a7; color: #2e7d32; padding: 10px 14px; border-radius: 6px; margin-bottom: 16px; }
        footer { text-align: center; color: #888; padding: 20px; font-size: 13px; }
        ul { line-height: 1.9; }
        .article-item { border-bottom: 1px solid #eee; padding: 12px 0; }
        form p { line-height: 2; }
        input[type=text], input[type=email], input[type=file] { padding: 6px 10px; border: 1px solid #ccc; border-radius: 4px; }
        button { padding: 8px 22px; background: #2c3e50; color: #fff; border: 0; border-radius: 4px; cursor: pointer; }
        .pagination { margin-top: 18px; }
        .pagination a, .pagination span { display: inline-block; padding: 5px 11px; margin-right: 6px; border: 1px solid #ddd; border-radius: 4px; text-decoration: none; color: #2c3e50; }
        .pagination a.active { background: #2c3e50; color: #fff; }
        .pagination .disabled { color: #bbb; }
        .pagination .info { border: 0; color: #888; }
    </style>
</head>
<body>
<header>
    <strong style="color:#fff">FastAsp</strong>
    <a href="<%= U("Index/index") %>">首页</a>
    <a href="<%= U("Article/index") %>">文章</a>
    <a href="<%= U("User/index") %>">用户</a>
    <a href="<%= U("Index/form") %>">表单演示</a>
    <a href="<%= U("Index/about") %>">关于</a>
</header>
<main>
    <% if (flash) { %>
        <div class="flash"><%= e(flash.msg) %></div>
    <% } %>
    <%= __content %>
</main>
<footer>FastAsp &copy; <%= year || "" %> Classic ASP + JScript MVC Framework</footer>
</body>
</html>
