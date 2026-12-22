<%@Language="JScript" CodePage="65001"%>
<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="utf-8">
    <title><%= e(title || "FastAsp 后台") %></title>
    <style>
        body { margin: 0; font-family: "Microsoft YaHei", Arial, sans-serif; background: #eef1f5; }
        .bar { background: #34495e; color: #fff; padding: 12px 24px; }
        .bar a { color: #fff; margin-left: 16px; text-decoration: none; }
        main { max-width: 760px; margin: 24px auto; background: #fff; padding: 24px; border-radius: 8px; }
        form p { line-height: 2; }
        input { padding: 6px 10px; border: 1px solid #ccc; border-radius: 4px; }
        button { padding: 8px 20px; background: #34495e; color: #fff; border: 0; border-radius: 4px; }
    </style>
</head>
<body>
<div class="bar">
    <strong>FastAsp 后台</strong>
    <a href="<%= U("Index/index") %>">首页</a>
    <a href="<%= U("Index/logout") %>">退出登录</a>
</div>
<main><%= __content %></main>
</body>
</html>
