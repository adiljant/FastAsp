# FastAsp 测试报告（冒烟 + 并发压测）

> 测试日期：2026-12-23
> 承载环境：本地 Windows，ASPPY 跨平台 ASP 服务器（纯 Python JScript 解释器），非真机 IIS
> 被测对象：FastAsp（Classic ASP + JScript 5.8 风格 MVC 框架，home / admin / api 三应用）

## 1. 测试环境

| 项 | 值 |
| --- | --- |
| 操作系统 | Windows（DESKTOP-RUJ929K） |
| CPU | Intel 12th Gen（Alder Lake，6P 核） |
| Python | 3.13.16 |
| 承载引擎 | ASPPY 本地副本（fork `adiljant/ASPPY`，合并上游 1.2.5 的提交 `ce2138a`，含 pymysql MySQL 适配器与 FastAsp 兼容补丁） |
| 框架基线 | `f5ef1a7` + 本轮冒烟修复 |
| 监听地址 | `http://127.0.0.1:8199`，docroot = 框架根目录 |
| 测试脚本 | `tests/smoke_check.py`（冒烟）、`tests/load_test.py`（通用压测）、`tests/db_seed.py`（三库种子）、`tests/db_bench.py`（分库对比压测） |
| 原始结果 | `tests/load-result.json`、`tests/db-bench-sqlite.json`、`db-bench-access.json`、`db-bench-mysql.json` |

## 2. 冒烟测试

### 2.1 自动化用例（15 项，全部通过）

运行：`python tests/smoke_check.py`（服务启动后）

| # | 方法 | 路径 | 期望状态 | 实际 | 结果 |
| --- | --- | --- | --- | --- | --- |
| 1 | GET | `/index.asp` | 200，含 FastAsp | 200 | PASS |
| 2 | GET | `/index.asp/home/Index/index.html` | 200，含「首页」 | 200 | PASS |
| 3 | GET | `/default.asp` | 200 | 200 | PASS |
| 4 | GET | `/home/Article/index.html` | 200，含「文章列表」 | 200 | PASS |
| 5 | GET | `/home/User/index.html` | 200 | 200 | PASS |
| 6 | GET | `/home/Index/about.html` | 200 | 200 | PASS |
| 7 | GET | `/home/Article/show/2.html` | 200 | 200 | PASS |
| 8 | GET | `/api.asp` | 200 JSON，含 FastAsp | 200 | PASS |
| 9 | GET | `/api.asp/User/index.html` | 200 | 200 | PASS |
| 10 | GET | `/api.asp/User/show/2.html` | 200 | 200 | PASS |
| 11 | GET | `/api.asp/User/show/99.html` | 404，「用户不存在」 | 404 | PASS |
| 12 | GET | `/admin.asp` | 302（未登录守卫跳转） | 302 | PASS |
| 13 | GET | `/captcha.asp` | 200，SVG `<text>` | 200 | PASS |
| 14 | GET | `/home/NoCtrl/index.html` | 404 | 404 | PASS |
| 15 | GET | `/home/Index/nomethod.html` | 404 | 404 | PASS |

### 2.2 人工闭环验证（真机 HTTP + Cookie 会话）

| 闭环 | 结果 |
| --- | --- |
| 验证码生成 → SVG 4 位随机码 → 同会话回传校验通过；错误码被拒 | 通过 |
| admin 未登录访问后台 302 → 登录页 200；错误密码 AJAX 返回 JSON「用户名或密码错误」；`admin/123456` 登录后 302 → 后台页 200，显示当前登录用户 | 通过 |
| 表单校验：普通 POST 缺字段返回 HTML 提示页；AJAX（`X-Requested-With: XMLHttpRequest`）返回 JSON `{code:0,...}` | 通过 |
| multipart 上传：字段 + 1×1 PNG（70 字节）解析齐全，文件落盘 `public/uploads/时间戳.png`，error 为空 | 通过 |
| 404 兜底：未知控制器、未知动作、详情缺参均返回 404 提示 | 通过 |
| 中文渲染：标题、导航、列表中文无乱码（FSO 读写 UTF-8/BOM 嗅探修复后） | 通过 |

## 3. 并发压测

### 3.1 方法

- 工具：`tests/load_test.py`，`ThreadPoolExecutor` 多线程，GET 均匀命中 6 条路由：
  首页（布局 + 子模板）、文章列表（分页）、文章详情、用户列表（模型降级）、API JSON、验证码（SVG + Session 写盘）。
- 档位：10 / 20 / 40 并发，每线程 20 轮；客户端超时 15s；不跟随跳转。
- 指标：RPS、平均 / p50 / p95 / p99 / 最大延迟（ms）、非 200 错误率、状态码分布。

### 3.2 结果

| 并发 | 轮次 | 总请求 | 耗时(s) | RPS | 平均(ms) | p50(ms) | p95(ms) | p99(ms) | 最大(ms) | 错误率 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 10 | 20 | 200 | 14.17 | 14.11 | 699.20 | 765.96 | 923.46 | 971.51 | 992.15 | 0.00% |
| 20 | 20 | 400 | 28.92 | 13.83 | 1429.89 | 1407.18 | 2440.59 | 3141.77 | 3804.13 | 0.00% |
| 40 | 20 | 800 | 59.84 | 13.37 | 2971.61 | 2187.95 | 8152.62 | 11521.52 | 15020.32 | 0.38% |

### 3.3 结果解读

- 三档位合计 **1400** 个请求，**1397** 个返回 200，框架侧未产生 500 内部错误。
- 40 并发下 3 个失败均为客户端 15s 超时（`TimeoutError`），服务端日志对应连接被中止（WinError 10053），属排队超时断连，不是框架异常。
- RPS 随并发提升基本持平（约 13–14），延迟随并发近似线性放大：**瓶颈在承载引擎**——ASPPY 为纯 Python 解释器，受 GIL 约束，且每请求都要解析/编译 JScript、读写文件型 Session/配置；这一数字**不代表真机 IIS + JScript 5.8 的性能**。
- 框架本身（路由、视图渲染、会话、验证码、上传、守卫）在各档位下行为稳定，无报错、无串会话迹象。

## 4. 真实数据库对比测试（SQLite / Access / MySQL）

### 4.1 环境与数据

- 种子脚本：`tests/db_seed.py`（`--backend sqlite|access|mysql|all`），三套库结构一致：
  - `users` 12 行（其中 1 行 `status=0`，列表过滤后 11 行）；
  - `articles` 12 行（全部 `status=1`）。
- SQLite：`public/data/fastasp.db`（stdlib `sqlite3` 适配器）；
- Access：`public/data/fastasp.mdb`（pyodbc + Microsoft Access ODBC 驱动，从模板复制建表）；
- MySQL：phpStudy MySQL 5.7.26，`127.0.0.1:3306`，库名 `fastasp`，账号 `root`（口令走本地环境变量 `FASTASP_MYSQL_PASSWORD`，不入仓库）；参考引擎经本地 fork 的 pymysql 适配器接通（真机 IIS 走原生 ADO / ODBC）。
- 对比脚本：`tests/db_bench.py`，分三组：
  - `static` 不触库（首页 / 关于页，度量框架 + 视图基线）；
  - `db_list` 触库列表（文章列表、用户列表，含 COUNT 分页）；
  - `db_detail` 触库详情（文章详情、用户详情）。
- 档位：并发 1（预热 5、采样 30）、并发 10（预热 10、采样 60）。原始结果：`tests/db-bench-sqlite.json`、`db-bench-access.json`、`db-bench-mysql.json`。

### 4.2 串行（并发 1）平均延迟 ms

| 后端 | static 基线 | db_list | db_detail | 列表 − 基线 |
| --- | --- | --- | --- | --- |
| SQLite | 94.51 | 101.45 | 96.50 | +6.94 |
| Access | 94.64 | 107.05 | 95.52 | +12.41 |
| MySQL | 128.52 | 129.87 | 125.09 | +1.35 |

### 4.3 并发 10 平均延迟 / RPS

| 后端 | static RPS | static avg(ms) | db_list RPS | db_list avg(ms) | db_detail RPS | db_detail avg(ms) | 错误率 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| SQLite | 12.34 | 798.15 | 11.45 | 866.89 | 11.99 | 825.09 | 0% |
| Access | 12.35 | 801.99 | 11.35 | 867.60 | 11.92 | 830.87 | 0% |
| MySQL | 10.92 | 904.09 | 10.17 | 974.16 | 10.67 | 929.74 | 0% |

### 4.4 结论：慢响应根因不在数据库

1. **不触库的 `static` 页面串行已约 95ms**：框架引导（路由 / 配置 / Session / 模型装配 / 视图渲染）+ 参考引擎 JScript 解释是固定成本；DB 串行增量仅 1–12ms。
2. **并发 10 时延迟从约 95ms 跳到约 800ms（约 8.4 倍），RPS 封顶 10–12**：瓶颈在承载引擎单进程——Python GIL、共享会话/日志状态锁串行化、线程排队；DB 组相对基线的增量约 65–70ms，属并发放大后的叠加，而非库本身慢。
3. 三后端在本机回环环境下**同量级**：SQLite 为本地文件、Access 为 ODBC 文件、MySQL 为回环 TCP；MySQL 串行基线偏高（128ms）为首轮冷编译 / 进程预热偏差，不代表稳态。
4. 三库列表 / 详情 / 计数 / 分页页脚均返回 200，中文正常，stderr 无异常。

### 4.5 方言边界（Access）

- Access（Jet/ACE）SQL **不支持 `LIMIT ... OFFSET ...`**，当前查询构造器对 Access 不发分页子句，列表返回全部匹配行；小数据量可接受，大数据量需改为键集分页（`WHERE id > 上次末位`）或在控制器层切片。
- 自动编号（COUNTER）列与文本字面量比较会报 `-3030 标准表达式中数据类型不匹配`；查询构造器已将整型字面量按数值输出（见 §5.1）。

## 5. 本轮冒烟中发现并修复的问题

### 5.1 框架侧（FastAsp）

| 问题 | 处理 |
| --- | --- |
| URL 生成出现 `undefined` 前缀（`baseUrl` 缺默认值） | Bootstrap defaults 补 `baseUrl: ""` |
| 守卫白名单被实例字段遮蔽，登录页自身被拦截 302 | `FastAuthController` 默认值移至原型，构造函数只调基类 |
| 多应用 URL 重复应用段（`admin.asp/admin/...`） | `buildUrl` 首段已是应用名时去重 |
| `Stream.Read` 漏调用括号，取到函数引用 | 改为 `Read()` 调用（上传、Response 两处） |
| multipart 分隔符被小写化导致匹配不到 boundary | 分隔符从原始大小写 Content-Type 提取，小写仅用于类型判断 |
| 引擎把字节按 latin-1 折成字符串时上传解析失败 | 增加按 `charCodeAt & 255` 还原字节数组的兼容分支 |
| 控制器动作异常缺少兜底 | 恢复动作内层 `try/catch`，统一走 `FastError.report` |
| Access 自动编号列按文本传参报 -3030 类型不匹配 | 查询构造器 `_quote` 将整型字面量按数值输出，不再包单引号 |

### 5.2 引擎侧（ASPPY fork，本地补丁）

| 问题 | 处理 |
| --- | --- |
| FSO 文本按 latin-1 读写，中文二次乱码 | 新增 BOM 嗅探（UTF-8/UTF-16），读写统一 UTF-8 |
| 不识别 `/index.asp/控制器/动作` 入口前缀 + PATH_INFO | 新增入口脚本拆分，回注 PATH_INFO |
| 带后缀的裸美化路径（`/home/Article/index.html`）静态文件 404 | 静态资源缺失时回退到默认入口（default.asp / index.asp） |
| `parseInt("")` 符号位判断越界抛 `IndexError` | 空串守卫后再取首字符 |
| 成员访问使用保留字（如 `obj.in`）解析失败 | 成员名解析允许关键字 |
| `parse_binary` 循环后裸标识符目标丢失 | 补 `return left` |
| 桥接组件抛出的 VBScript 错误无法被 JS `catch` 拦截 | try/catch 捕获 `VBScriptError` 并包装 description/message |
| MySQL 经 ADO 通路不可用（无 ODBC 驱动、原映射为未实现适配器） | `adodb.py` 新增 pymysql 原生适配器（解析 Server/Database/User/Password/Port，复用通用 Recordset 取数链路），mariadb 同路由 |

## 6. 已知边界与未测项

1. **真机 IIS 未验证**：本轮仅经 ASPPY 参考引擎；ES3 语法合规性（无 `let/const/箭头函数/模板串/解构`）尚未在真实 IIS JScript 5.8 上回归。
2. **MySQL 适配器仅存在于本地 fork**：本机无 MySQL ODBC 驱动，参考引擎经 pymysql 直连；真机 IIS 上应走原生 ADO / ODBC 驱动，方言行为需在真机复测。
3. **Access 分页为全量返回**：Jet SQL 无 LIMIT/OFFSET，见 §4.5；大数据量需键集分页或控制器切片。
4. **JSON 请求体**：`application/json` 请求体不被 `Request.Form` 解析（Classic ASP 固有边界），AJAX 目前以 urlencoded / multipart 提交。
5. **无后缀美化路径**：当前依赖入口前缀或 `default.asp` 回退；纯重写规则（IIS URL Rewrite / 404 转发）路径未在本机压测覆盖。
6. **引擎性能数字仅供参考**：RPS / 延迟反映 ASPPY 解释器瓶颈，生产环境应以真机 IIS 压测为准。

## 7. 复现步骤

```bash
# 1. 启动承载引擎（docroot 指向框架根目录）
set PYTHONPATH=<ASPPY 本地副本根目录>
python -m ASPPY.server 127.0.0.1 8199 <FastAsp 框架根目录>

# 2. 冒烟
python tests/smoke_check.py

# 3. 通用并发压测（可选 --rounds 调整轮次）
python tests/load_test.py

# 4. 三库种子（按后端建表并写入演示数据）
python tests/db_seed.py --backend sqlite
python tests/db_seed.py --backend access
python tests/db_seed.py --backend mysql

# 5. 分库对比压测（切换应用 database 配置并重启引擎后运行）
python tests/db_bench.py --backend sqlite
python tests/db_bench.py --backend access
python tests/db_bench.py --backend mysql
```
