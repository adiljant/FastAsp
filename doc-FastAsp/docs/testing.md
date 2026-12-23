---
sidebar_position: 12
slug: /testing
---

# 测试与压测

框架自带两套脚本，配合 [ASPPY](https://github.com/PieterCooreman/ASPPY) 跨平台 ASP 服务器在本机完成**冒烟测试**与**并发压测**。脚本位于仓库 `tests/` 目录。

## 1. 启动承载引擎

```bash
# 指向 ASPPY 本地副本根目录
set PYTHONPATH=<ASPPY 根目录>

# host port docroot（docroot 指向 FastAsp 框架根目录）
python -m ASPPY.server 127.0.0.1 8199 E:\aspcode\FastAsp
```

> 说明：ASPPY 是纯 Python 实现的参考引擎，用于在没有 IIS 的机器上验证框架行为；压测数字反映该引擎的瓶颈，**不代表真机 IIS + JScript 5.8 的性能**。

## 2. 冒烟测试

```bash
python tests/smoke_check.py
```

脚本不跟随 302 跳转，逐条校验关键路由的状态码与内容标记：

| 分组 | 覆盖路由 |
| --- | --- |
| home 页面 | `/index.asp`、`/home/Article/index.html`、`/home/Article/show/2.html`、`/home/User/index.html`、`/home/Index/about.html` |
| api JSON | `/api.asp`、`/api.asp/User/index.html`、`/api.asp/User/show/2.html`、`/api.asp/User/show/99.html`（404） |
| 守卫 | `/admin.asp` 未登录 302 |
| 验证码 | `/captcha.asp` 返回 SVG |
| 404 兜底 | 未知控制器、未知动作 |

除自动化用例外，以下闭环需带 Cookie 会话手工/脚本验证：

- 验证码生成 → 回传校验通过；错误码被拒；
- admin 登录：错误密码 AJAX 返回 JSON，正确密码登录后进入后台；
- 表单校验：普通 POST 返回 HTML 提示页，AJAX 返回 JSON；
- multipart 上传：字段与文件解析齐全，文件落盘 `public/uploads/`。

## 3. 并发压测

```bash
# 默认三档：10 / 20 / 40 并发，每线程 20 轮
python tests/load_test.py

# 自定义每线程轮次
python tests/load_test.py --rounds 30
```

均匀命中 6 条路由：首页（布局 + 子模板）、文章列表（分页）、文章详情、用户列表（模型降级）、API JSON、验证码（SVG + Session 写盘）。输出 RPS、平均 / p50 / p95 / p99 / 最大延迟、错误率与状态码分布，原始结果写入 `tests/load-result.json`。

### 最近一次结果（ASPPY 参考引擎，本机）

| 并发 | 总请求 | RPS | 平均(ms) | p50(ms) | p95(ms) | p99(ms) | 错误率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 10 | 200 | 14.11 | 699.20 | 765.96 | 923.46 | 971.51 | 0.00% |
| 20 | 400 | 13.83 | 1429.89 | 1407.18 | 2440.59 | 3141.77 | 0.00% |
| 40 | 800 | 13.37 | 2971.61 | 2187.95 | 8152.62 | 11521.52 | 0.38% |

- 合计 1400 请求，1397 个返回 200，框架侧无 500 内部错误；
- 40 并发下 3 个失败为客户端 15s 超时后断连（排队超时，非框架异常）；
- RPS 随并发基本持平、延迟线性放大，瓶颈在参考引擎（GIL + 每请求 JScript 编译 + 文件 IO）。

## 4. 真实数据库对比测试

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

## 5. 已知边界与未测项

1. **真机 IIS 未验证**：ES3 语法合规性尚未在真实 IIS JScript 5.8 上回归。
2. **MySQL 适配器仅在本地参考引擎 fork**：真机 IIS 走原生 ADO / ODBC；本机对比数字不代表真机性能。
3. **Access 分页为全量返回**：Jet SQL 无 LIMIT/OFFSET，见 [数据库](./database) 方言边界；大数据量需键集分页或控制器切片。
4. **JSON 请求体**：`application/json` 请求体不被 `Request.Form` 解析（Classic ASP 固有边界），表单目前以 urlencoded / multipart 提交。
5. **无后缀美化路径**：依赖入口前缀或 `default.asp` 回退；IIS URL Rewrite / 404 转发规则未在本机覆盖。

完整报告见仓库 [`tests/TEST-REPORT.md`](https://github.com/adiljant/FastAsp/blob/main/tests/TEST-REPORT.md)。
