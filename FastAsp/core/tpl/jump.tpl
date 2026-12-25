<% /* ==========================================================================
 * FastAsp / core/tpl/jump.tpl
 * 统一提示 / 跳转页（控制器 success() / error() / jump() 的页面输出）
 * 由视图引擎直接渲染（FastView.renderFile），不套布局，自带完整样式。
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
:root{
  --fp-ok:#16a34a; --fp-ok-bg:#f0fdf4; --fp-ok-border:#bbf7d0;
  --fp-err:#dc2626; --fp-err-bg:#fef2f2; --fp-err-border:#fecaca;
  --fp-text:#1f2937; --fp-muted:#6b7280; --fp-card:#ffffff;
  --fp-border:#e5e7eb; --fp-accent:<%= ok ? "var(--fp-ok)" : "var(--fp-err)" %>;
}
*{box-sizing:border-box;}
body{
  margin:0; min-height:100vh; display:flex; align-items:center; justify-content:center;
  font-family:-apple-system,BlinkMacSystemFont,"Segoe UI","PingFang SC","Microsoft YaHei",sans-serif;
  background:linear-gradient(160deg,#f8fafc 0%,#eef2f7 100%); color:var(--fp-text);
  padding:20px;
}
.fp-card{
  width:100%; max-width:420px; background:var(--fp-card); border:1px solid var(--fp-border);
  border-radius:18px; padding:40px 32px 28px; text-align:center;
  box-shadow:0 10px 34px rgba(15,23,42,.10), 0 2px 8px rgba(15,23,42,.06);
}
.fp-icon{
  width:64px; height:64px; margin:0 auto 20px; border-radius:50%;
  display:flex; align-items:center; justify-content:center;
  background:<%= ok ? "var(--fp-ok-bg)" : "var(--fp-err-bg)" %>;
  color:var(--fp-accent); border:2px solid <%= ok ? "var(--fp-ok-border)" : "var(--fp-err-border)" %>;
}
.fp-icon svg{width:34px; height:34px;}
.fp-card h1{font-size:1.28rem; font-weight:700; margin:0 0 12px; color:var(--fp-text); word-break:break-word;}
.fp-lead{font-size:.95rem; color:var(--fp-muted); margin:0 0 20px; line-height:1.6;}
.fp-count{color:var(--fp-accent); font-weight:700;}
.fp-actions{display:flex; gap:10px; justify-content:center; flex-wrap:wrap;}
.fp-btn{
  display:inline-block; padding:9px 20px; border-radius:10px; font-size:.92rem; font-weight:600;
  text-decoration:none; cursor:pointer; border:1.5px solid var(--fp-border); color:var(--fp-text);
  background:#fff; transition:all .16s ease;
}
.fp-btn:hover{border-color:var(--fp-accent); color:var(--fp-accent);}
.fp-btn-primary{background:var(--fp-accent); border-color:var(--fp-accent); color:#fff;}
.fp-btn-primary:hover{color:#fff; opacity:.92;}
.fp-foot{
  margin-top:24px; padding-top:18px; border-top:1px dashed var(--fp-border);
  font-size:.78rem; color:var(--fp-muted);
}
.fp-foot a{color:var(--fp-muted); text-decoration:none;}
.fp-foot a:hover{color:var(--fp-accent);}
</style>
</head>
<body>
<div class="fp-card">
  <div class="fp-icon">
    <% if (ok) { %><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M20 6L9 17l-5-5"/></svg>
    <% } else { %><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 9v4"/><path d="M12 17h.01"/><circle cx="12" cy="12" r="9"/></svg>
    <% } %></div>
  <h1><%= e(msg) %></h1>
  <% if (url) { %><p class="fp-lead">页面将在 <b class="fp-count" id="fp-count"><%= delay %></b> 秒后自动跳转</p>
  <div class="fp-actions">
    <a class="fp-btn fp-btn-primary" href="<%= e(url) %>">立即前往</a>
  </div>
  <% } else { %><p class="fp-lead">可以返回上一页继续操作。</p>
  <div class="fp-actions">
    <a class="fp-btn" href="javascript:history.back()">返回上一页</a>
  </div>
  <% } %></div>
  <div class="fp-foot">
    FastAsp<% if (version) { %> <%= e(version) %><% } %> · <a href="https://github.com/adiljant/FastAsp" target="_blank" rel="noopener">github.com/adiljant/FastAsp</a>
  </div>
</div>
<% if (url) { %><script type="text/javascript">
(function(){
  var el = document.getElementById("fp-count"), n = <%= delay %>;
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
