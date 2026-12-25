# -*- coding: utf-8 -*-
"""
FastAsp 并发压力测试（配合 ASPPY 跨平台 ASP 服务器）

用法:
    python tests/load_test.py [--base http://127.0.0.1:8199] [--rounds 20]

输出:
    控制台逐档位汇总；结果写入 tests/load-result.json
"""
import argparse
import concurrent.futures
import json
import os
import statistics
import sys
import time
import urllib.request
import urllib.error
from datetime import datetime

# 压测目标路由（均为 GET 200 路径，避开会 302 跳转的守卫页）
ENDPOINTS = [
    "/index.asp",                       # home 首页（布局 + 子模板渲染）
    "/home/Article/index.html",         # 文章列表（分页 + 演示数据）
    "/home/Article/show/2.html",       # 文章详情
    "/home/User/index.html",            # 用户列表（模型工厂，DB 不可用降级）
    "/api.asp",                         # API JSON 响应
    "/captcha.asp",                     # SVG 验证码生成（含 Session 写盘）
]

# 并发档位：(线程数, 每线程轮次)
LEVELS = [
    (10, 20),
    (20, 20),
    (40, 20),
    (60, 20),
    (80, 20),
]


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k):
        return None


OPENER = urllib.request.build_opener(NoRedirect)


def percentile(sorted_vals, p):
    if not sorted_vals:
        return 0.0
    k = (len(sorted_vals) - 1) * p / 100.0
    f = int(k)
    c = min(f + 1, len(sorted_vals) - 1)
    if f == c:
        return sorted_vals[f]
    return sorted_vals[f] + (sorted_vals[c] - sorted_vals[f]) * (k - f)


def hit(base, path):
    """单次请求，返回 (耗时ms, 状态码, 错误类型)。"""
    url = base + path
    req = urllib.request.Request(url, method="GET")
    start = time.perf_counter()
    try:
        with OPENER.open(req, timeout=15) as resp:
            code = resp.getcode()
            resp.read()
        return (time.perf_counter() - start) * 1000.0, code, ""
    except urllib.error.HTTPError as e:
        return (time.perf_counter() - start) * 1000.0, e.code, "HTTPError"
    except Exception as e:  # 超时/连接拒绝等
        return (time.perf_counter() - start) * 1000.0, -1, type(e).__name__


def run_level(base, workers, rounds):
    tasks = []
    # 每个线程轮次内按 ENDPOINTS 循环，保证各路径均匀命中
    for w in range(workers):
        for r in range(rounds):
            tasks.append(ENDPOINTS[(w * rounds + r) % len(ENDPOINTS)])

    latencies = []
    status_count = {}
    errors = {}
    t0 = time.perf_counter()

    with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
        futures = [pool.submit(hit, base, p) for p in tasks]
        for fut in concurrent.futures.as_completed(futures):
            ms, code, err = fut.result()
            latencies.append(ms)
            status_count[str(code)] = status_count.get(str(code), 0) + 1
            if err:
                errors[err] = errors.get(err, 0) + 1

    wall = time.perf_counter() - t0
    lat_sorted = sorted(latencies)
    total = len(latencies)
    return {
        "workers": workers,
        "rounds": rounds,
        "total": total,
        "wall_seconds": round(wall, 3),
        "rps": round(total / wall, 2) if wall > 0 else 0,
        "latency_ms": {
            "avg": round(statistics.mean(latencies), 2) if latencies else 0,
            "p50": round(percentile(lat_sorted, 50), 2),
            "p95": round(percentile(lat_sorted, 95), 2),
            "p99": round(percentile(lat_sorted, 99), 2),
            "max": round(lat_sorted[-1], 2) if lat_sorted else 0,
            "min": round(lat_sorted[0], 2) if lat_sorted else 0,
        },
        "status_count": status_count,
        "errors": errors,
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", default="http://127.0.0.1:8199")
    ap.add_argument("--rounds", type=int, default=None, help="覆盖每线程轮次")
    ap.add_argument("--out", default=None)
    args = ap.parse_args()

    levels = LEVELS
    if args.rounds is not None:
        levels = [(w, args.rounds) for w, _ in LEVELS]

    print("FastAsp 压测  base=%s  time=%s" % (args.base, datetime.now().isoformat()))
    results = {"base": args.base, "endpoints": ENDPOINTS, "levels": []}

    for workers, rounds in levels:
        print("-> 档位 workers=%d rounds=%d ..." % (workers, rounds), flush=True)
        res = run_level(args.base, workers, rounds)
        # 429 为限流（预期防护行为）单独统计；硬错误 = 非 200 且非 429（500/超时/断连等）
        ok = res["status_count"].get("200", 0)
        throttled = res["status_count"].get("429", 0)
        hard = res["total"] - ok - throttled
        res["throttled"] = throttled
        res["hard_errors"] = hard
        res["error_rate"] = round(hard / res["total"] * 100, 2)
        results["levels"].append(res)
        l = res["latency_ms"]
        print("   完成 %d 请求 | RPS=%s | 平均=%sms p50=%s p95=%s p99=%s | 硬错误率=%s%% 限流=%d | 状态=%s" % (
            res["total"], res["rps"], l["avg"], l["p50"], l["p95"], l["p99"],
            res["error_rate"], throttled, res["status_count"]))

    out = args.out or os.path.join(os.path.dirname(os.path.abspath(__file__)), "load-result.json")
    with open(out, "w", encoding="utf-8") as f:
        json.dump(results, f, ensure_ascii=False, indent=2)
    print("\n结果已写入: %s" % out)


if __name__ == "__main__":
    main()
