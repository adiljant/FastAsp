# -*- coding: utf-8 -*-
"""FastAsp 冒烟回归：关键 GET/JSON 路径状态码与内容标记校验（不跟随跳转）。"""
import urllib.request, urllib.error, sys, io

BASE = "http://localhost:81"
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


OPENER = urllib.request.build_opener(NoRedirect)

CASES = [
    ("GET", "/index.asp", 200, "FastAsp"),
    ("GET", "/home/Index/index.html", 200, "首页"),
    ("GET", "/default.asp", 200, None),
    ("GET", "/home/Article/index.html", 200, "文章列表"),
    ("GET", "/home/User/index.html", 200, None),
    ("GET", "/home/Index/about.html", 200, None),
    ("GET", "/home/Article/show/2.html", 200, None),
    ("GET", "/api.asp", 200, "FastAsp"),
    ("GET", "/api/User/index.html", 200, None),
    ("GET", "/api/User/show/2.html", 200, None),
    ("GET", "/api/User/show/99.html", 404, "用户不存在"),
    ("GET", "/admin.asp", 302, None),
    ("GET", "/captcha.asp", 200, "<svg"),
    ("GET", "/home/NoCtrl/index.html", 404, None),
    ("GET", "/home/Index/nomethod.html", 404, None),
    # 安全回归：基类动作黑名单 / 开放重定向 / 源码与数据拦截
    ("GET", "/Index/session/AdminLogin/1", 404, None),
    ("GET", "/index.asp?c=Index&a=redirect&id=http://evil.com", 404, None),
    ("GET", "/core/Helpers.asp", 404, None),
    ("GET", "/apps/home/Conf/Config.asp", 404, None),
    ("GET", "/public/data/fastasp.mdb", 404, None),
    ("GET", "/public/logs/20261226.log", 404, None),
    # 2026-12-27 修复回归：部署根非发布文件拦截 / 分页翻页
    ("GET", "/README.md", 404, None),
    ("GET", "/home/Article/index.html?page=2", 200, "detail/1.html"),
    # 分页路由（route.pageMode = path）：/控制器/动作/page/N.html，第 1 页省略页码段
    ("GET", "/home/Article/index/page/2.html", 200, "detail/1.html"),
    ("GET", "/home/Article/index/page/3.html", 200, None),
    ("GET", "/home/User/index/page/2.html", 200, None),
]

ok = 0
fail = 0
for method, path, expect_status, marker in CASES:
    req = urllib.request.Request(BASE + path, method=method)
    try:
        with OPENER.open(req, timeout=10) as resp:
            code = resp.getcode()
            body = resp.read().decode("utf-8", "replace")
    except urllib.error.HTTPError as e:
        code = e.code
        body = e.read().decode("utf-8", "replace")
    except Exception as e:
        code = -1
        body = repr(e)
    marker_ok = True if not marker else (marker in body)
    status_ok = code == expect_status
    passed = status_ok and marker_ok
    if passed:
        ok += 1
        print("PASS %-4s %-42s %d" % (method, path, code))
    else:
        fail += 1
        print("FAIL %-4s %-42s status=%d expect=%d marker=%s body_head=%r" % (
            method, path, code, expect_status, marker_ok, body[:80]))

# 越界分页应返回空列表（P1-2 修复回归：不再重复末页）
try:
    with OPENER.open(BASE + "/home/Article/index.html?page=3", timeout=10) as resp:
        body3 = resp.read().decode("utf-8", "replace")
        overrun = "detail/" in body3
except Exception as e:
    overrun = False
if overrun:
    fail += 1
    print("FAIL GET  /home/Article/index.html?page=3 越界页仍返回数据")
else:
    ok += 1
    print("PASS GET  /home/Article/index.html?page=3 越界页为空")

# 伪造 X-Rewrite-URL 头不得切入其它应用（P2-3 修复回归）
try:
    req = urllib.request.Request(BASE + "/", headers={"X-Rewrite-URL": "/home/Article/index.html"})
    with OPENER.open(req, timeout=10) as resp:
        body = resp.read().decode("utf-8", "replace")
        hijacked = "文章列表" in body
except Exception as e:
    hijacked = False
if hijacked:
    fail += 1
    print("FAIL HDR  X-Rewrite-URL 伪造切入其它应用仍生效")
else:
    ok += 1
    print("PASS HDR  X-Rewrite-URL 伪造被忽略")

# 路径分页链接：首页分页条应生成 /home/User/index/page/2.html，第 1 页不带页码段
try:
    with OPENER.open(BASE + "/home/User/index.html", timeout=10) as resp:
        body = resp.read().decode("utf-8", "replace")
    link_ok = ('/home/User/index/page/2.html' in body) and ('index.html?page=' not in body)
except Exception as e:
    link_ok = False
if link_ok:
    ok += 1
    print("PASS GET  /home/User/index.html 分页链接为 /page/2.html 形态")
else:
    fail += 1
    print("FAIL GET  /home/User/index.html 分页链接未按 pageMode=path 生成")

# 路径页码可被查询串覆盖：/page/2.html?page=1 应显示第 1 页数据
try:
    with OPENER.open(BASE + "/home/Article/index/page/2.html?page=1", timeout=10) as resp:
        body = resp.read().decode("utf-8", "replace")
    override_ok = "detail/12.html" in body
except Exception as e:
    override_ok = False
if override_ok:
    ok += 1
    print("PASS GET  /home/Article/index/page/2.html?page=1 查询串覆盖路径页码")
else:
    fail += 1
    print("FAIL GET  /home/Article/index/page/2.html?page=1 查询串未覆盖路径页码")

print("\n==== 冒烟结果: PASS=%d FAIL=%d ====" % (ok, fail))
sys.exit(1 if fail else 0)
