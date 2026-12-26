<% /* ==========================================================================
 * FastAsp / core/tpl/jump.tpl
 * 统一提示 / 跳转页（控制器 success() / error() / jump() 的页面输出）
 * 由视图引擎直接渲染（FastView.renderFile），不套布局，自带完整样式。
 * 视觉风格对齐 Bootstrap 5（卡片 / 徽章 / 按钮 / 排版），样式内联，无外部依赖。
 *
 * 注入变量（jump() 传入）：
 *   ok      true 成功 / false 失败
 *   msg     提示文字
 *   url     跳转地址；空表示不跳转
 *   delay   自动跳转秒数
 *   code    HTTP 状态码
 *   version 框架版本号
 * ========================================================================== */ %>
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title><%= e(msg) %></title>
<% if (url) { %><meta http-equiv="refresh" content="<%= delay %>;url=<%= e(url) %>">
<% } %><style>
/* ---- Bootstrap 5 风格设计令牌 ---- */
:root{
  --bs-body-bg:#f8f9fa; --bs-body-color:#212529; --bs-secondary:#6c757d;
  --bs-primary:#0d6efd; --bs-success:#198754; --bs-danger:#dc3545;
  --bs-border:#dee2e6; --bs-card-bg:#ffffff;
  --bs-accent:<%= ok ? "var(--bs-success)" : "var(--bs-danger)" %>;
  --bs-accent-soft:<%= ok ? "#d1e7dd" : "#f8d7da" %>;
  --bs-accent-ring:<%= ok ? "rgba(25,135,84,.25)" : "rgba(220,53,69,.25)" %>;
}
*{box-sizing:border-box;}
html,body{height:100%;}
body{
  margin:0; background:var(--bs-body-bg); color:var(--bs-body-color);
  font-family:system-ui,-apple-system,"Segoe UI",Roboto,"Helvetica Neue",Arial,
    "PingFang SC","Hiragino Sans GB","Microsoft YaHei",sans-serif;
  font-size:1rem; line-height:1.5;
  display:flex; flex-direction:column; align-items:center; justify-content:center;
  gap:1.25rem; padding:1.5rem;
}
/* ---- Bootstrap 卡片 ---- */
.fa-card{
  width:100%; max-width:440px; background:var(--bs-card-bg);
  border:1px solid rgba(0,0,0,.08); border-radius:.75rem;
  box-shadow:0 .5rem 1.5rem rgba(0,0,0,.08), 0 0 0 1px rgba(0,0,0,.02);
  padding:2.5rem 2.25rem 1.5rem; text-align:center;
}
/* ---- 圆形状态徽章 ---- */
.fa-badge{
  width:72px; height:72px; margin:0 auto 1.5rem; border-radius:50%;
  display:flex; align-items:center; justify-content:center;
  background:var(--bs-accent-soft); color:var(--bs-accent);
  box-shadow:inset 0 0 0 1px var(--bs-accent-ring);
}
.fa-badge svg{width:40px; height:40px;}
/* ---- 标题与正文（Bootstrap 排版） ---- */
.fa-card h1{font-size:1.4rem; font-weight:600; margin:0 0 .75rem; word-break:break-word;}
.fa-lead{font-size:1rem; color:var(--bs-secondary); margin:0 0 1.75rem;}
.fa-count{color:var(--bs-accent); font-weight:600; font-variant-numeric:tabular-nums;}
/* ---- Bootstrap 按钮 ---- */
.fa-actions{display:flex; gap:.75rem; justify-content:center; flex-wrap:wrap; margin-bottom:1.75rem;}
.fa-btn{
  display:inline-block; padding:.55rem 1.5rem; border-radius:.5rem; font-size:1rem; font-weight:500;
  line-height:1.5; text-decoration:none; cursor:pointer; border:1px solid transparent;
  transition:background-color .15s ease,border-color .15s ease,box-shadow .15s ease;
}
.fa-btn-primary{background:var(--bs-accent); color:#fff; border-color:var(--bs-accent);}
.fa-btn-primary:hover{background:<%= ok ? "#15573f" : "#bb2d3b" %>; border-color:<%= ok ? "#15573f" : "#bb2d3b" %>; box-shadow:0 .25rem .5rem rgba(0,0,0,.15);}
.fa-btn-outline{background:#fff; color:var(--bs-body-color); border-color:var(--bs-border);}
.fa-btn-outline:hover{background:#f8f9fa; color:var(--bs-body-color); border-color:#adb5bd;}
/* ---- 页脚 ---- */
.fa-foot{
  margin-top:1.25rem; padding-top:1.25rem; border-top:1px solid var(--bs-border);
  font-size:.875rem; color:var(--bs-secondary);
}
.fa-foot a{color:var(--bs-secondary); text-decoration:none;}
.fa-foot a:hover{color:var(--bs-body-color); text-decoration:underline;}
</style>
</head>
<body>
<div class="fa-card">
  <div class="fa-badge">
    <% if (ok) { %><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><path d="M20 6L9 17l-5-5"/></svg>
    <% } else { %><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M12 8v5"/><path d="M12 16.5h.01"/></svg>
    <% } %></div>
  <h1><%= e(msg) %></h1>
  <% if (url) { %><p class="fa-lead">页面将在 <span class="fa-count" id="fa-count"><%= delay %></span> 秒后自动跳转</p>
  <div class="fa-actions">
    <a class="fa-btn fa-btn-primary" href="<%= e(url) %>">立即前往</a>
  </div>
  <% } else { %><p class="fa-lead">您可以返回上一页继续操作。</p>
  <div class="fa-actions">
    <a class="fa-btn fa-btn-outline" href="javascript:history.back()">返回上一页</a>
  </div>
  <% } %></div>
  <div class="fa-foot">
    FastAsp<% if (version) { %> <%= e(version) %><% } %> · <a href="https://github.com/adiljant/FastAsp" target="_blank" rel="noopener">github.com/adiljant/FastAsp</a>
  </div>
<% if (url) { %><script type="text/javascript">
(function(){
  var el = document.getElementById("fa-count"), n = <%= delay %>;
  if (!el) { return; }
  var t = setInterval(function(){
    n = n - 1;
    if (n <= 0) { clearInterval(t); return; }
    el.innerHTML = n;
  }, 1000);
})();
</script>
<% } %></body>
</html>
