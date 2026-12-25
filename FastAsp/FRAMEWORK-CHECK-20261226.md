# FastAsp 框架完整性与缺陷复查报告

- **复查日期**：2026-12-26
- **源码目录**：`E:\aspcode\FastAsp`
- **部署目录**：`E:\aspweb`（IIS，`http://localhost:81/`）
- **语言约束**：纯 JScript（ECMAScript 3），**非 VBScript**
- **复查方式**：源码静态审查 + 语法校验 + 真实 IIS 黑盒回归（逐项 HTTP 取证）
- **关联报告**：`FRAMEWORK-REVIEW-20261225.md`（首轮审计与修复清单）

---

## 一、总体结论

框架主体功能**完整、可运行**，首轮审计列出的 P0/P1 高危项已在真实 IIS 上逐项验证修复。本次复查**新发现 4 处缺陷并已全部修复**，修复后源码与部署目录**完全一致（0 差异）**，全部入口与关键路由回归通过。

| 维度 | 结论 |
|---|---|
| 入口可用性 | home / api / captcha / admin 登录页 / 列表 / 表单 全部 200 |
| 源码与部署一致性 | **0 差异**（本次已对齐 `web.config`） |
| 语法完整性 | core / 控制器 / 模型 / 验证器 / 配置 全部通过 `node --check` |
| 高危漏洞（P0/P1） | 已验证修复（动作黑名单、开放重定向、源码/库下载、CSRF、上传、编码、JSON 注入等） |
| 本次新发现缺陷 | 4 处，**已修复并回归** |
| 残留不足 | 若干低危/架构限制，见第五节 |

---

## 二、完整性 / 一致性检查

1. **源码 vs 部署**：对 `core/`、`apps/` 全部 `.asp` 及 5 个入口、`web.config` 逐文件 `cmp`，**0 差异**、无部署侧游离文件。
2. **语法校验**：对所有非模板脚本（core + Controllers + Models + Validates + Conf）提取脚本段做 `node --check`，**0 失败**。（Views 为 HTML+`<% %>` 混合模板，不适用纯 JS 校验。）
3. **VBScript 残留扫描**：无 `<%-- --%>`、无 `Call/Sub/Dim/End Function` 等 VBScript 语法。`Helpers.bytesOf` 中保留一处 `new VBArray(...)`，但已包裹 `try/catch` 并有 SAFEARRAY 回退，属**无害防御代码**（本机引擎不支持 VBArray，见下）。
4. **配置一致性**：三应用 `debug:false`、`security.trustedProxies`、`throttle`、`access` 均已就位。

---

## 三、本次新发现并已修复的缺陷（4 处）

### 🔴 缺陷 1（P0）：multipart 上传解析失败，连带 CSRF 误杀
- **现象**：带文件/表单的 `multipart/form-data` POST 一律解析失败（`上传数据读取失败（二进制流无法解析）`），`fields` 为空 → 表单 CSRF 令牌取不到 → 所有 multipart 写操作被 403 拦截；上传功能不可用。
- **根因**：本机 IIS 的 JScript 引擎中 `typeof VBArray === "function"` 但 `new VBArray(raw)` 抛 **“缺少 VBArray”**；`ADODB.Stream.Read()` 返回 `typeof === "unknown"` 的 SAFEARRAY，`.length / .lbound / 索引` 均不可用，`F.bytesOf` 各回退路径全部落空。
- **修复**（`core/Upload.asp`）：改用**纯 JScript 字节保真读取**——把主流二进制 `CopyTo` 到临时流，`Type=2; Charset="iso-8859-1"; ReadText()`（字节 0–255 与 U+0000–U+00FF 一一对应），再按 `charCodeAt(i)&255` 还原字节数组。主流保持二进制，`save()`/`_decodeRange` 的 `CopyTo` 不受影响。
- **验证**：`textLen === TotalBytes`（字节 1:1）；带 token 的 multipart POST 由 403 → 200（进入验证码校验）；真实文件 `parse + save` 成功，落盘内容与原文件**逐字节一致**。

### 🟠 缺陷 2（P1）：后台登录被 CSRF 中间件误杀
- **现象**：启用全局写操作 CSRF 校验后，`admin/Index/login` 的 POST 返回 403，**无法登录**。
- **根因**：`apps/admin/Views/Index/login.asp` 登录表单**缺少 `_csrf` 隐藏域**（前台表单有，后台遗漏）。
- **修复**：登录表单补 `<%= Sec.field() %>`。
- **验证**：GET 登录页取 token → POST `admin/123456` → **302** 跳转 `Index/index` → 携带会话访问后台首页 **200**（标题“后台首页”）。同时排查全部 POST 表单，均含 CSRF。

### 🟡 缺陷 3（P2）：后台引用不存在的 `fa_usergroup` 表，刷 ERROR 日志
- **现象**：开启 `access.enabled` 后，每次后台权限读取都记录 `Access 权限读取失败: 找不到输入表或查询 fa_usergroup`。
- **根因**：`apps/admin/Conf/Config.asp` 配 `access.db:"usergroup"`，但演示库（`db_seed.py`）只建 `users`/`articles`，**无 `fa_usergroup` 表**；查询失败虽回落配置 `groups`，但持续产生 ERROR 噪音。
- **修复**：`access.db:""`（`_dbTable()` 返回空即跳过查库，直接走配置 `groups`，`admin:["*"]`）。
- **验证**：修复后再次登录 + 访问后台首页，**无新增** `fa_usergroup` 错误。

### 🟡 缺陷 4（完整性）：源码与部署 `web.config` 分叉，源码版会击穿站点
- **现象**：源码 `web.config` 用 `<requestFiltering>`，而本机 IIS **未安装 Request Filtering 模块**，任何 `<requestFiltering>` 配置都触发 **500.19**；部署侧已被改成 URL Rewrite 拦截版。两者分叉，若按源码重新部署会整站 500。
- **修复**：将源码 `web.config` 对齐为**已验证可用的 URL Rewrite 版**——用 `AbortRequest` 规则拦截源码目录 / 运行时数据目录 / 敏感扩展名，保留美化 URL 转发与安全响应头。
- **验证**：对齐后源码/部署 0 差异；入口全 200；`/core/*.asp`、`/public/data/*.mdb`、`/public/logs/*.log` 均被拦截。

---

## 四、已验证修复的历史高危项（真实 IIS 取证）

| 级别 | 项目 | 验证结果 |
|---|---|---|
| P0 | 基类方法暴露为动作（`session` 写会话绕过登录） | `/Index/session/AdminLogin/1`、`?a=session`、`/Index/cookie/..` 均 **404** |
| P0 | 开放重定向 | `?c=Index&a=redirect&id=http://evil.com` **404** |
| P0 | 源码 / 数据库 / 日志可下载 | `/core/*.asp`、`apps/**`、`fastasp.mdb`、`logs/*.log` 连接被**中止**（AbortRequest） |
| P0 | 文件缓存/会话 UTF-16↔UTF-8 错配 | 中文+特殊字符+emoji 缓存写读 **roundtripOK:true** |
| P1 | CSRF 死配置 | 无 token 写操作 **403**；带 token 通过 |
| P1 | 验证码 SVG 明文可读 | `<text>` 标签 **0**，骨架线段 25 处，码值不落标记 |
| P1 | API JSON 被 HTML 注释污染 | `/api.asp` 为**合法 JSON**（`JSON.parse` 通过） |
| P1 | `Json.parse` 用 `eval` | 已替换为严格递归下降解析器 |
| P1 | 文件会话 SID 路径穿越 | `sid()` 校验 `/^[A-Za-z0-9]{8,64}$/` |
| P1 | XFF 无条件信任 | 仅 `trustedProxies` 内的 `REMOTE_ADDR` 才采信转发头 |
| P2 | 分页双重失效 | 分页链接为 `?page=N` 查询串，page1/page2 数据不同 |
| P2 | 上传错误误判成功 | `submit` 先查 `up.error` 再判文件 |
| P2 | 调试信息泄露 | `debug:false` 下坏控制器返回**干净 404**，无堆栈/路径 |
| P2 | 安全响应头 | `X-Content-Type-Options / X-Frame-Options / Referrer-Policy` 均存在 |
| P2 | Cookie HttpOnly | Session/Cookie 默认 `HttpOnly=true` |

---

## 五、仍存在的不足与限制（如实说明，未构成本次阻断）

1. **Cookie `SameSite` 缺失、`Secure` 非默认**：Classic ASP `Response.Cookies` 原生不支持 `SameSite`；`Secure` 为可选开启。建议 HTTPS 部署时显式开 `Secure`，并经自定义 `Set-Cookie` 头补 `SameSite=Lax/Strict`。
2. **上传整包读入内存**：解析先把整个请求体读为字节数组，受 `upload.maxSize=2Mb` 约束；超大上传的内存开销是 Classic ASP 的固有限制。
3. **`Helpers.bytesOf` 残留 VBArray 分支**：已 `try/catch` 兜底、本机走不到，属无害死代码，可后续清理以纯化 JScript。
4. **拦截用 `AbortRequest` 直接断连（客户端见 000）**：安全有效，但不如返回 404 优雅；如需友好状态码可改为 Rewrite 到一个输出 404 的入口。
5. **演示后台口令硬编码**（`admin/123456`）：代码已注明为演示，生产必须改为模型校验 + 密码哈希。
6. **home/admin 默认 native 会话**：进程内会话，不适用于 Web Garden/多机 farm；如需共享可切换 `session.driver:"file"`。
7. **本机未装 Request Filtering 模块**：敏感路径拦截依赖 URL Rewrite；若迁移到启用该模块的 IIS，可再叠加 `requestFiltering` 双保险。
8. **home 限流默认关闭**（admin/api 已开）：公网暴露前台时建议开启 `throttle.enabled`。

---

## 六、回归验证证据（节选）

```
入口:        home:200  api:200  captcha:200  admin登录页:200
列表/表单:   Article:200  User:200  Index/form:200
安全拦截:    session绕过:404  源码下载:000(中止)  mdb:000  logs:000
CSRF:        无token:403  带token(multipart):200
后台登录:    POST:302 → 鉴权后首页:200
上传:        parse+save 成功，落盘内容逐字节一致
缓存编码:    roundtripOK:true（中文/特殊字符/emoji）
API:         合法 JSON code=1 name=FastAsp version=1.3.0
分页:        ?page=N 查询串，page1/page2 内容不同
源码/部署:   0 差异
```

---

## 七、建议（按优先级）

1. **生产上线前**：替换演示口令为哈希校验；HTTPS 下开 `Secure` 并补 `SameSite`；前台开启限流。
2. **部署规范**：以源码 `web.config`（URL Rewrite 版）为准；若目标 IIS 启用 Request Filtering，可叠加 `requestFiltering`。
3. **可选优化**：清理 `bytesOf` 的 VBArray 死分支；拦截改返回 404；大上传场景评估分块/落盘策略。
4. **会话扩展**：多机部署时切换文件/集中式会话驱动。

> 本次复查共**新修复 4 处缺陷**（1×P0、1×P1、2×P2/完整性），历史 P0/P1 项全部回归通过，源码与部署一致，框架处于**可运行、可交付**状态。

---

## 八、第二轮：按报告修复 + 冒烟/压力测试（2026-12-26 追加）

针对第五节所列不足逐项修复（纯 JScript，全部经 `node --check` 语法校验），随后做冒烟与压力测试。

### 8.1 本轮修复项

| # | 修复 | 涉及文件 | 验证 |
|---|---|---|---|
| 1 | **Cookie 补 SameSite/Secure**：新增 `F.writeCookie` 以 `Set-Cookie` 头写入（`Response.Cookies` 对象模型不支持 SameSite）；默认 `SameSite=Lax`、`HttpOnly`，HTTPS 自动 `Secure`，`SameSite=None` 强制 `Secure`；头已发送时回退对象模型 | `Helpers.asp`、`Cookie.asp`、`Session.asp` | 文件会话 `ApiSID` 与 `FA_Cookie` 均输出 `…; HttpOnly; SameSite=Lax` |
| 2 | **清理 `bytesOf` 的 VBArray 死分支**，纯 JScript（字符串折叠 / 类数组 / SAFEARRAY lbound-ubound） | `Helpers.asp` | 缓存中文+emoji roundtrip 仍通过 |
| 3 | **后台口令改加盐哈希校验**：`Hash.password_verify` 恒定时间比对，杜绝明文；登录成功 `Security.resetToken()` 防会话固定 | `admin/Controllers/IndexController.asp`、`admin/Conf/Config.asp` | 正确口令 302→鉴权首页 200；错误口令提示错误 |
| 4 | **`mergeConfig` 白名单缺陷**：原白名单漏 `throttle`/`adminAuth`，导致应用级 `throttle` 为死配置、`adminAuth` 被丢弃。补入白名单 | `Bootstrap.asp` | `adminAuth` 生效；admin/api 限流配置真正生效 |
| 5 | **拦截改干净 404**：`AbortRequest`（断连 000）改为 Rewrite 到 `deny.asp` 统一返回 404 | `web.config`、新增 `deny.asp` | 源码/mdb/logs/tests 均 404，正常路由不受影响 |

### 8.2 冒烟测试（`tests/smoke_check.py`，指向 IIS 81）

- 适配 IIS：入口改 `http://localhost:81`；验证码标记由 `<text ` 改为 `<svg`（骨架渲染后无明文）；ASPPY 专属的 path-info 风格 URL（`/index.asp/…`）改为 IIS 规范的 Rewrite 风格（`/home/…`、`/api/…`）；新增安全回归用例（动作黑名单/开放重定向/源码与数据拦截）。
- **结果：21 PASS / 0 FAIL**（含入口、列表、详情、API JSON、404、验证码、后台跳转、安全拦截）。

### 8.3 压力测试（`tests/load_test.py`，5 档并发，共 4200 请求）

| 并发 | 请求数 | RPS | 平均 | p95 | p99 | 硬错误率 | 限流 |
|---|---|---|---|---|---|---|---|
| 10 | 200 | 312.8 | 28.2ms | 50.8 | 64.3 | 0% | 0 |
| 20 | 400 | 273.0 | 68.7ms | 134.8 | 150.1 | 0% | 0 |
| 40 | 800 | 359.7 | 105.2ms | 130.7 | 138.4 | 0% | 0 |
| 60 | 1200 | 356.4 | 161.4ms | 202.4 | 239.5 | 0% | 0 |
| 80 | 1600 | 356.1 | 215.6ms | 277.8 | 299.6 | 0% | 0 |

- **4200 请求全部 200，0 硬错误、0 崩溃、0 断连**；RPS 在 ~356 达到 IIS/ASP 吞吐上限，延迟随并发平稳上升（80 并发 p99≈300ms）。
- 压测后复跑冒烟仍 **21/21 通过**，日志无新增服务端错误，源码/部署 **0 差异**。
- 结果落盘：`tests/load-result.json`。

### 8.4 本轮后仍保留的限制（如实）

1. **原生 `ASPSESSIONID` Cookie**（home/admin 用 native 会话，由 IIS 下发）仍无 HttpOnly/SameSite——框架自有 Cookie（`FA_Cookie`/文件会话 `FA_SID`）已加固；如需彻底，可将 home/admin 切 `session.driver:"file"` 或在 IIS 层加固 ASP 会话 Cookie。
2. **上传整包入内存**（受 `maxSize=2Mb` 约束）：Classic ASP 固有限制。
3. **home/admin native 会话**：多机部署建议切文件/集中式会话。
4. **home 限流默认关**（admin/api 已真正生效）：公网上线按需开启并调阈值。
5. **本机未装 Request Filtering 模块**：拦截依赖 URL Rewrite（已返回 404）。

> 第二轮按报告完成 5 项修复，冒烟 **21/21**、压力 **4200 请求 0 硬错误**，框架稳定性与安全性进一步收敛，源码与部署一致。