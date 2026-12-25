---
sidebar_position: 12
slug: /testing
---

# 测试与压测

框架自带测试脚本位于仓库 `tests/` 目录，支持两种承载环境：

- **真机 IIS + JScript 5.8**（主要验证环境，已完成回归与压测）；
- [ASPPY](https://github.com/PieterCooreman/ASPPY) 纯 Python 跨平台参考引擎（无 IIS 的机器上验证行为，性能数字不代表真机）。

## 1. 启动承载环境

### 真机 IIS（推荐）

按 [安装与部署](./installation) 把 `FastAsp/` 部署为 IIS 站点（示例绑定 `http://localhost:81/`），确认 `web.config` 重写规则生效。脚本默认 `BASE = "http://localhost:81"`，端口不同时修改脚本头部常量。

### ASPPY 参考引擎（可选）

```bash
# 指向 ASPPY 本地副本根目录
set PYTHONPATH=<ASPPY 根目录>

# host port docroot（docroot 指向 FastAsp 框架根目录）
python -m ASPPY.server 127.0.0.1 8199 <FastAsp 框架根目录>
```

> ASPPY 用于跨平台行为验证；其单进程 GIL + 每请求编译的瓶颈与真机 IIS 完全不同，压测数字不可互相套用。

## 2. 冒烟测试（21 项）

```bash
python tests/smoke_check.py
```

脚本不跟随 302 跳转，逐条校验状态码与内容标记，**21 PASS / 0 FAIL** 为通过：

| 分组 | 覆盖用例 |
| --- | --- |
| home 页面 | `/index.asp`、`/home/Index/index.html`、`/default.asp`、`/home/Article/index.html`、`/home/User/index.html`、`/home/Index/about.html`、`/home/Article/show/2.html` |
| api JSON | `/api.asp`、`/api/User/index.html`、`/api/User/show/2.html`、`/api/User/show/99.html`（404） |
| 守卫 | `/admin.asp` 未登录 302 |
| 验证码 | `/captcha.asp` 返回 `<svg`（粗体文本渲染，`<text>` 节点） |
| 404 兜底 | 未知控制器、未知动作 |
| 安全回归 | 基类动作黑名单 `/Index/session/...` → 404；`?a=redirect&id=http://evil.com` → 404；`/core/Helpers.asp`、`/apps/home/Conf/Config.asp`、`/public/data/fastasp.mdb`、`/public/logs/*.log` → 404 |

除自动化用例外，以下闭环需带 Cookie 会话手工 / 脚本验证（已在真机 IIS 回归通过）：

- 验证码生成 → 回传校验通过；错误码被拒；一次性销毁；
- admin 登录：无 `_csrf` 的 POST 被 403 拦截；错误口令返回错误提示；正确口令（加盐哈希比对）登录后进入后台，令牌重置；
- 表单校验：普通 POST 返回 HTML 提示页，AJAX 返回 JSON；
- multipart 上传：字段与文件解析齐全，文件落盘 `public/uploads/` 且**逐字节一致**；
- 缓存中文 / emoji 写入读出 roundtrip 一致；框架 Cookie 带 `HttpOnly; SameSite=Lax`。

## 3. 并发压测

```bash
# 默认五档：10 / 20 / 40 / 60 / 80 并发，每档 20 轮
python tests/load_test.py

# 自定义每线程轮次
python tests/load_test.py --rounds 30
```

均匀命中 6 条路由：首页（布局 + 子模板）、文章列表（分页）、文章详情、用户列表（模型降级）、API JSON、验证码（SVG + Session 写盘）。输出 RPS、平均 / p50 / p95 / p99 / 最大延迟、错误率与状态码分布，原始结果写入 `tests/load-result.json`。

**429（限流）单独统计为 `throttled`，不计入硬错误**；硬错误指 5xx / 连接失败 / 超时。

### 最近一次结果（真机 IIS，`http://localhost:81`）

| 并发 | 总请求 | RPS | 平均(ms) | p50(ms) | p95(ms) | p99(ms) | 错误率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 10 | 200 | 312.81 | 28.18 | 29.00 | 50.84 | 64.32 | 0.00% |
| 20 | 400 | 273.04 | 68.72 | 60.38 | 134.78 | 150.10 | 0.00% |
| 40 | 800 | 359.72 | 105.24 | 106.74 | 130.74 | 138.38 | 0.00% |
| 60 | 1200 | 356.43 | 161.43 | 161.30 | 202.43 | 239.54 | 0.00% |
| 80 | 1600 | 356.14 | 215.55 | 215.31 | 277.82 | 299.64 | 0.00% |

- 合计 **4200 请求全部 200**，0 硬错误、0 崩溃、0 限流（示例工程限流默认关闭）；
- RPS 在 40 并发后稳定于 ~356，80 并发 p99 ≈ 300ms，延迟随并发线性放大但无雪崩；
- 压测后复跑冒烟仍 21/21，`public/logs/` 无新增错误日志。

> 数字为本机回环 + 演示页面（含模板编译与文件 IO）的量级参考，不代表生产业务上限；开启限流 / 触库页面请按业务重新压测。

## 4. 真实数据库对比测试（ASPPY 参考引擎）

`tests/db_seed.py` 为三套后端建表并写入演示数据（users 12 行 / articles 12 行）；`tests/db_bench.py` 按「不触库基线 / 列表 / 详情」三组分别压测，结果写入 `tests/db-bench-<backend>.json`。

```bash
# 按后端生成种子（sqlite / access / mysql / all）
python tests/db_seed.py --backend mysql

# 切换应用 Conf/Config.asp 的 database 分组并重启引擎后：
python tests/db_bench.py --backend sqlite
python tests/db_bench.py --backend access
python tests/db_bench.py --backend mysql
```

### 串行（并发 1）平均延迟 ms

| 后端 | 基线（不触库） | 列表 | 详情 |
| --- | --- | --- | --- |
| SQLite | 94.51 | 101.45 | 96.50 |
| Access | 94.64 | 107.05 | 95.52 |
| MySQL | 128.52 | 129.87 | 125.09 |

### 并发 10 平均延迟 / RPS

| 后端 | 基线 RPS / ms | 列表 RPS / ms | 详情 RPS / ms | 错误率 |
| --- | --- | --- | --- | --- |
| SQLite | 12.34 / 798.15 | 11.45 / 866.89 | 11.99 / 825.09 | 0% |
| Access | 12.35 / 801.99 | 11.35 / 867.60 | 11.92 / 830.87 | 0% |
| MySQL | 10.92 / 904.09 | 10.17 / 974.16 | 10.67 / 929.74 | 0% |

**结论**：不触库页面串行已约 95ms，数据库串行增量仅 1–12ms；并发 10 时延迟随引擎排队放大到约 800ms、RPS 封顶 10–12。**慢响应瓶颈在参考引擎（单进程 GIL + 状态锁 + 文件 IO），不在数据库**；三后端在本机回环环境下同量级。详细分析见仓库测试报告 §4。

## 5. 已知边界

1. **MySQL 适配器仅在本地参考引擎 fork**：真机 IIS 走原生 ADO / ODBC；本机对比数字不代表真机性能。
2. **Access 偏移分页**：已用 TOP + 嵌套子查询实现（见 [数据库](./database#方言适配)）；超大偏移量成本升高，大数据量建议键集分页。
3. **上传整包入内存**：boundary 扫描需读入整包，建议 `maxSize` ≤ 2Mb 量级。
4. **原生会话 Cookie**：`session.driver: "native"` 时 IIS 的 `ASPSESSIONID` 不带 HttpOnly / SameSite（宿主限制）；有要求时切 `file` 驱动。
5. **限流计数不跨机**：基于本机缓存，多机部署各机器独立计数。

完整报告见仓库 [`tests/TEST-REPORT.md`](https://github.com/adiljant/FastAsp/blob/main/tests/TEST-REPORT.md)，两轮安全审计与修复记录见 `FRAMEWORK-REVIEW-20261225.md` / `FRAMEWORK-CHECK-20261226.md`。