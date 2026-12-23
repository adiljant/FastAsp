# -*- coding: utf-8 -*-
"""
FastAsp 三后端（SQLite / Access / MySQL）分段对比压测

分组：
    static     不触库：首页 / 关于页（度量框架路由 + 视图基线）
    db_list    触库列表：文章列表、用户列表（含 COUNT 分页）
    db_detail  触库详情：文章详情、用户详情

用法:
    python tests/db_bench.py --backend mysql --base http://127.0.0.1:8199
    python tests/db_bench.py --backend sqlite
    python tests/db_bench.py --backend access

输出:
    tests/db-bench-<backend>.json
"""
import argparse
import concurrent.futures
import json
import os
import statistics
import time
import urllib.request
import urllib.error
from datetime import datetime

# (分组, 路径列表)
GROUPS = {
    "static": [
        "/index.asp",
        "/home/Index/about.html",
    ],
    "db_list": [
        "/home/Article/index.html",
        "/home/User/index.html",
    ],
    "db_detail": [
        "/home/Article/show/3.html",
        "/home/User/show/2.html",
    ],
}

# 并发档位: (线程数, 预热次数, 采样次数)
LEVELS = [
    (1, 5, 30),
    (10, 10, 60),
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
    except Exception as e:
        return (time.perf_counter() - start) * 1000.0, -1, type(e).__name__


def bench_group(base, paths, workers, warmup, samples):
    # 预热：不参与统计
    for _ in range(warmup):
        for p in paths:
            hit(base, p)

    tasks = []
    for i in range(samples):
        tasks.append(paths[i % len(paths)])

    latencies, status_count, errors = [], {}, {}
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
    ok = status_count.get("200", 0)
    return {
        "workers": workers,
        "samples": samples,
        "wall_seconds": round(wall, 3),
        "rps": round(len(tasks) / wall, 2) if wall > 0 else 0,
        "latency_ms": {
            "avg": round(statistics.mean(latencies), 2) if latencies else 0,
            "p50": round(percentile(lat_sorted, 50), 2),
            "p95": round(percentile(lat_sorted, 95), 2),
            "p99": round(percentile(lat_sorted, 99), 2),
            "max": round(lat_sorted[-1], 2) if latencies else 0,
        },
        "status_count": status_count,
        "error_rate": round((len(tasks) - ok) / len(tasks) * 100, 2),
        "errors": errors,
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--backend", required=True,
                    choices=["sqlite", "access", "mysql"], help="数据库后端标签")
    ap.add_argument("--base", default="http://127.0.0.1:8199")
    ap.add_argument("--out", default=None)
    args = ap.parse_args()

    print("FastAsp 分库压测  backend=%s  base=%s  time=%s" % (
        args.backend, args.base, datetime.now().isoformat()))

    results = {
        "backend": args.backend,
        "base": args.base,
        "timestamp": datetime.now().isoformat(),
        "groups": {},
    }

    for gname, paths in GROUPS.items():
        results["groups"][gname] = []
        for workers, warmup, samples in LEVELS:
            res = bench_group(args.base, paths, workers, warmup, samples)
            results["groups"][gname].append(res)
            l = res["latency_ms"]
            print("  [%s] w=%d 采样=%d | RPS=%s | 平均=%sms p50=%s p95=%s p99=%s | 错误率=%s%% | 状态=%s" % (
                gname, workers, res["samples"], res["rps"], l["avg"],
                l["p50"], l["p95"], l["p99"], res["error_rate"], res["status_count"]))

    out = args.out or os.path.join(
        os.path.dirname(os.path.abspath(__file__)),
        "db-bench-%s.json" % args.backend)
    with open(out, "w", encoding="utf-8") as f:
        json.dump(results, f, ensure_ascii=False, indent=2)
    print("\n结果已写入: %s" % out)


if __name__ == "__main__":
    main()
