# -*- coding: utf-8 -*-
"""FastAsp 冒烟回归：关键 GET/JSON 路径状态码与内容标记校验（不跟随跳转）。"""
import urllib.request, urllib.error, sys, io

BASE = "http://127.0.0.1:8199"
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


OPENER = urllib.request.build_opener(NoRedirect)

CASES = [
    ("GET", "/index.asp", 200, "FastAsp"),
    ("GET", "/index.asp/home/Index/index.html", 200, "首页"),
    ("GET", "/default.asp", 200, None),
    ("GET", "/home/Article/index.html", 200, "文章列表"),
    ("GET", "/home/User/index.html", 200, None),
    ("GET", "/home/Index/about.html", 200, None),
    ("GET", "/home/Article/show/2.html", 200, None),
    ("GET", "/api.asp", 200, "FastAsp"),
    ("GET", "/api.asp/User/index.html", 200, None),
    ("GET", "/api.asp/User/show/2.html", 200, None),
    ("GET", "/api.asp/User/show/99.html", 404, "用户不存在"),
    ("GET", "/admin.asp", 302, None),
    ("GET", "/captcha.asp", 200, "<text "),
    ("GET", "/home/NoCtrl/index.html", 404, None),
    ("GET", "/home/Index/nomethod.html", 404, None),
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

print("\n==== 冒烟结果: PASS=%d FAIL=%d ====" % (ok, fail))
sys.exit(1 if fail else 0)
