# FastAsp 框架完整性与缺陷检查报告

- **检查日期**：2026-12-27
- **源码目录**：`E:\aspcode\FastAsp`
- **部署目录**：`E:\aspweb`（IIS，`http://localhost:81/`）
- **检查方式**：逐文件静态审查（core 30 文件 / apps 3 应用全量 / web.config / 入口）+ 真实 IIS 黑盒探针实测（探针已全部清理）
- **前置报告**：`FRAMEWORK-REVIEW-20261225.md`、`FRAMEWORK-CHECK-20261226.md`

---

## 一、总体结论

框架主体完整、可运行：6 个入口正常、冒烟 21/21 通过、CSRF / 验证码 / 上传 / JSON 接口 / 安全拦截等此前修复项仍有效。本轮**新发现 3 项高危（P1）、11 项中危（P2）、一批低危/建议项**，其中 2 项是"上次报告称已修复、实测仍未修复"的问题（ACCESS 分页、`viewData` 注入）。

| 维度 | 结论 |
|---|---|
| 入口与路由 | 正常（home / api / captcha / admin 登录页 / 列表 / 详情 / 404 / 拦截） |
| 冒烟回归 | **21/21 通过**（探针清理后复跑） |
| P1 高危 | 3 项（路径越界任意文件下载、ACCESS 分页失效、视图 `viewData` 缺失） |
| P2 中危 | 11 项（详见第二节） |
| P3 低危/建议 | 若干（详见第三节） |
| 代码卫生 | 无 VBScript 残留；无语法错误（node 提取语法段通过） |

---

## 二、缺陷清单（按优先级）

### P1（高危）

#### P1-1 路径越界：`F.mapPath` 不规范化 `..`，`Response.download` 前缀校验可被绕过 → 任意文件下载

- **现象**：`res.download("..\\aspcode\\README.md", "x.md")` 返回 **200**，下载到站点外的真实文件（3671 字节，内容为仓库 README）。
- **根因**：
  - `core/Helpers.asp` `mapPath()`（17-26 行）直接 `F.joinPath(root, rel)` 拼字符串，不折叠、不拒绝 `..` 段；
  - `core/Response.asp` `download()`（73-86 行）的"限制在站点根内"校验只是 `physLower.indexOf(rootLower) !== 0` 的**字符串前缀比较**。`E:\aspweb\..\aspcode\README.md` 以 `E:\aspweb` 开头，校验通过，实际指向站点之外。
  - 同一越界也适用于 `FastFile.read/write/del` 等接受相对路径的封装（任何把用户输入拼进相对路径的业务代码都会逃逸）。
- **实测证据**：
  ```
  F.mapPath("..\\aspcode\\README.md") = E:\aspweb\..\aspcode\README.md   (fileExists=true)
  GET /home/probe/dl.html → 200, size=3671, 内容= "# FastAsp ≫ 跑在经典 ASP（JScript）上的..."
  ```
- **修复建议**：
  1. `mapPath` 规范化：拒绝含 `..` 段的相对路径，或用 `FSO.GetAbsolutePathName` 解析后再拼；例如
     ```js
     function mapPath(rel) {
         rel = String(rel || "");
         if (/^[A-Za-z]:[\\\/]/.test(rel)) return rel;
         if (/(^|[\\\/])\.\.([\\\/]|$)/.test(rel)) throw new Error("非法路径");
         ...
     }
     ```
  2. `download()` 改为"规范化后再比对"：先 `var real = F.fso().GetAbsolutePathName(physical)`，再要求 `real.toLowerCase()` 等于 root 或以 `root + "\\"` 开头；**且**在 mapPath 层就拒绝 `..`（双保险）。
  3. 补一条冒烟用例：`/home/probe/dl` 越界必须 403/404。

#### P1-2 ACCESS 驱动分页失效（`page()` / 偏移查询）

- **现象**（实测，直接查模型）：
  ```
  dbType=ACCESS
  page(1,6) → [12,11,10,9,8,7,6,5,4,3,2,1]   // 12 条，limit 完全没生效
  page(2,6) → [12,11,10,9,8,7]               // 与第 1 页前 6 条完全相同，没有跳过
  limit(6)  → [12,11,10,9,8,7]               // 单参 limit 正常
  ```
  对外表现：首页文章列表第 1 页显示全部 12 条，第 2 页仍显示同一批 6 条（`/home/article/index.html?page=1|2` 实测一致）。
- **根因**：`core/Model.asp`
  - `limit(offset, size)`（279-290）两参时 `_top = ""`、`_limit = size`；`_limitSql()`（320-331）在 Access 下 `offset <= 0` 直接 `return ""` → **第 1 页不带 TOP**；
  - `buildSelect`（347-358）偏移分支把 `SELECT TOP limit * FROM (SELECT TOP offset+limit ... ORDER BY ...) AS __fq_sub` 作为最终 SQL，但**外层没有 ORDER BY 也没有倒序跳过**，Access 只会返回子查询的前 `limit` 行，等于没跳过。
  - 注：上次报告"分页双重失效已修复"只修了分页链接走查询串，**ACCESS 偏移分页本身仍未修复**。
- **修复建议**（Access/SQL Server 老驱动通用做法）：
  ```sql
  -- 外层倒序取 TOP size 再正序还原，子查询保持原 ORDER BY
  SELECT * FROM (
      SELECT TOP size * FROM (
          SELECT TOP (offset+size) ... FROM ... WHERE ... ORDER BY <原序>
      ) AS __fq_inner ORDER BY <原序 DESC>
  ) AS __fq_sub ORDER BY <原序>
  ```
  或将 `_limitSql()` 在 Access 且 `offset===0` 时返回 `TOP limit`（用 `_top`），并在偏移分支补外层 `ORDER BY`。
- **验证建议**：`page(1,6)`、`page(2,6)`、`page(0,6)`、`page(999,6)` 结果集应互不相同且分页条数正确。

#### P1-3 视图未注入 `viewData`，且 `$` 不可作函数调用（与文档不符，直接 500）

- **现象**：
  - 模板写 `<%= viewData.title %>` → 500，日志：`'viewData' 未定义`；
  - 模板写 `<%= $("title") %>` → 500（`$` 是数据对象，不是函数）；
  - 只有裸变量 `title` 与 `$.title` 可用。
- **根因**：`core/View.asp` `_capture` 的 `new Function(...)` 参数表只有 `$`（传入 merged 对象），**没有 `viewData`**；而文件头注释与 `doc-FastAsp/docs/view.md` 都写"数据通过 `$` 或 `viewData` 读取：`$("users")` / `viewData.users`"。
- **修复建议**：
  - 参数表新增 `"viewData"`，调用实参传 `merged`；或 `_capture` 内注入 `var viewData = __data;`。
  - 文档统一为 `viewData.title` / `$.title`，删除 `$("users")` 这种"把对象当函数"的写法。
  - 视图文档里"键名非法时只能用 `$.键名`"的说明随之成立。

---

### P2（中危 / 功能失效）

#### P2-1 Ajax 异常响应返回 HTTP 200

- **现象**：`X-Requested-With: XMLHttpRequest` 访问会抛异常的控制器 → **200** + `{"code":0,"msg":"服务器内部错误"}`。
- **根因**：`core/Error.asp` `report()` 的 `isAjax()` 分支只 `write` + `end`，未 `status(500)`。
- **建议**：ajax 分支 `FastAsp.response.status("500 Internal Server Error")`（非 Ajax 分支已有）。脚本调用方才能按状态码区分。

#### P2-2 `FA_Session.keys` 永远不可用（代码不可达） → file 驱动下登出无法清理令牌

- **现象**：`typeof FA_Session.keys === "undefined"`（探针实测）。
- **根因**：`core/Session.asp` 第 146 行 `return function (k, v) { ... };` **之后**第 174 行才 `FA_Session.keys = keys;` —— IIFE 已 return，赋值语句永远不会执行（且 `FA_Session` 此时尚未赋值）。
- **影响**：`core/Access.asp` `logout()` 走 `FA_Session.keys()` 失败后回退 `Enumerator(Session.Contents)`；native 驱动 OK，**file 驱动（api 应用、以及切 file 的 admin）枚举为空 → 按动作令牌不被清理**，登出后旧 `_token` 仍有效。
- **修复建议**：
  ```js
  var api = function (k, v) { ... };
  api.keys = keys;
  return api;
  ```

#### P2-3 客户端可伪造 `X-Rewrite-URL` 头影响路由（绕过入口绑定）

- **现象**（实测）：
  ```
  curl -H "X-Rewrite-URL: /home/Article/index.html" http://localhost:81/        → 200 文章列表
  curl -H "X-Rewrite-URL: /admin/Index/login.html"  http://localhost:81/        → 200 后台登录页
  curl -H "X-Rewrite-URL: /api/User/index.html"     http://localhost:81/        → acp JSON 数据
  ```
- **根因**：`core/Router.asp` `_rawPath()`（24-46）优先读 `this.req.server("HTTP_X_REWRITE_URL")`，它就是客户端请求头 `X-Rewrite-URL`（IIS 不写这个头，写的是 `X-Original-URL` 等）。
- **影响**：可通过 `index.asp` 任意切入其它应用（虽然 `multiApp` 本来允许路径首段切应用，但入口固定的 `admin.asp/api.asp` 的独立配置与 web.config 绑定被绕开；也便于把 `/` 伪装成任意路由）。属加固项，建议：
  - 仅当 `REMOTE_ADDR` 是可信代理、或使用服务端真正写入的重写变量（`UNENCODED_URL` / `HTTP_X_ORIGINAL_URL` / `PATH_INFO`）时才采信；
  - 或者给 `_rawPath` 的 rewrite 分支加一个 `trustRewriteHeader` 开关，默认 false。

#### P2-4 模板编译错误在 `debug:false` 下仍输出带行号/错误号的 HTML 注释

- **根因**：`core/View.asp` `_capture`（207-209）编译失败返回 `<!-- 模板编译错误[hex] line=... col=... : ... -->`，未判断 `this.cfg.debug`。
- **建议**：非 debug 时返回空串并 `Log.error`（或统一走 `FastError.report`）。

#### P2-5 路由路径参数未做 URL 解码，中文参数乱码

- **现象**（实测）：`/home/Probe/cat/%E6%96%B0%E9%97%BB.html` → 控制器收到 `����`；`/home/Probe/cat/a%2Fb.html` → 被切成 `["a","b"]`。
- **根因**：`Router.resolve()` 直接把路径段放进 `r.args`，未 `decodeURIComponent`；`%2F` 也未保护。
- **建议**：对 `args` 与 `controller/action/group` 做 `decodeURIComponent`（`try/catch` 兜底），并说明 `%2F` 不支持（或先按 `%2F` 占位再切分）。至少保证 UTF-8 路径参数正确。

#### P2-6 死配置（写了但不生效）

| 配置项 | 状态 | 说明 |
|---|---|---|
| `security.xss` | **完全未被读取** | `grep -rn "security.xss"` 无结果；只有 `req.clean()` 手动调用 `Security.xssClean`。文档却称其为"XSS 清洗开关" |
| `cookie` 分组（`path/httponly/secure`） | **未被读取** | `FA_Cookie` / `writeCookie` 不读 `Config("cookie")`；admin 配 `cookie.path:"/admin"` 无任何效果 |
| `captcha.expire` | **未校验** | `Captcha.check()` 只比对值，无过期时间判定；配置 600 秒是摆设 |
| `session.expire`（native 驱动） | 未使用 | 只有 file 驱动用；文档如已注明可忽略 |
| `view.layoutDir` | 预留未用 | 头注释已写"预留"，可保留但建议文档注明 |

- **建议**：要么实现（`xss` 在 `Request._collect/param` 层按开关清洗、`cookie` 作为 `FA_Cookie` 默认 opts、`captcha` 存 `{code, expire}` 时间戳），要么在文档里明确标"预留/未生效"，避免使用者误以为有防护。

#### P2-7 日志 `appendFile` 整文件读-改-写（O(n²)）+ 每次写都带 BOM + 历史编码混杂

- **根因**：`core/Helpers.asp` `appendFile()`（370-396）每次 `readFile(整个文件)` 再 `WriteText(existing + text)` 重写；ADODB Stream `Charset="utf-8"` 的 `WriteText` 会写 **UTF-8 BOM**（实测 `20261227.log` 头为 `EF BB BF`，与注释"统一无 BOM UTF-8"不符）；旧文件 `20261225.log` 还是 **UTF-16LE**（`FF FE` 开头）。
- **风险**：日志越大每次追加越慢；并发下读-写竞态丢日志；日志文件编码不统一影响排查工具。
- **建议**：`appendFile` 用 `FSO.OpenTextFile(fp, 8 /*ForAppending*/, true, -1)` 或 ADODB Stream `Position=Size` 后追加；统一编码；`log` 读者侧对 UTF-16 旧文件做兼容即可。

#### P2-8 随机性来源不一致（弱熵）

- `Hash.randomSalt()`（`core/Hash.asp` 168-175）用 `Math.random()`；
- `Captcha.randomCode()` 同样 `Math.random()`；
- `F.randomNum()` 亦为 `Math.random()`；
- 而 `F.randomToken/randomStr` 走的是 `entropyHex`（`Scriptlet.TypeLib` GUID 池 + 拒绝采样）。
- **建议**：安全相关的盐/令牌/验证码统一走 `F.randomToken` / `F.randomFromCharset`；`Captcha` 尤其应避免可预测序列。

#### P2-9 上传/图片细节

- `FastUploader._uniquePath(path, ext)`（`core/Upload.asp` 338-349）第二个参数 `ext` 未使用（死参）；
- `FastImage._readBytes/_writeBytes`（`core/Image.asp` 22-52）用逐字符 `+=` 拼接整文件字节，大图（数 MB）在 JScript 下 O(n) 字符串膨胀、明显卡顿；建议按 64KB 分块或优先 `Stream.CopyTo` 直接搬字节，只在检测头部时读取前 32 字节；
- `FastImage.convert()` 未 `try/catch`，目标目录不存在时 `SaveToFile` 抛异常会冒泡（`upload.save` 已先建目录，单独调用则需调用方注意）。

#### P2-10 CSRF 对 JSON 写请求不可用（home 应用）

- **现象**：`POST /home/probe/jsonb`（`Content-Type: application/json`，无表单）→ **403 CSRF 校验失败**；客户端无法像表单那样塞 `_csrf` 隐藏域（可带 `X-CSRF-Token` 头，但 `Request.param` 不读头，`Security.checkCsrf(req.param("_csrf"))` 只读 body/query）。
- **说明**：api 应用 `csrf:false` 所以 JSON 正常（实测 api JSON body 解析正确：`{"type":"object","name":"fastasp"}`）。
- **建议**：`checkWriteCsrf` 增加"`X-CSRF-Token` / `X-Token` 请求头"作为 token 来源（`Request.header` 读），或在文档明确"home 的 JSON 写接口需在 URL 带 `_csrf` 或改走 api 应用"。

#### P2-11 部署卫生：站点根可下载内部报告；测试目录/杂项混入

- **实测**：`GET /FRAMEWORK-CHECK-20261226.md` → **200**（报告内容可外泄）；`/FRAMEWORK-REVIEW-20261225.md` → 200；`tests/`、`.gitignore` 也在站点根（`tests/` 已被规则拦为 404，但根下 `.md` 没拦）。
- **建议**：
  - 部署清单排除 `FRAMEWORK-*.md`、`tests/`、`*.py` 等；
  - `web.config` 的 `BlockSensitive` 扩展名补充 `md|txt|zip|py|json`，或再写一条 `^/[^/]+\.md$` 规则转发 `deny.asp`；
  - 对 `public/uploads` 关闭脚本执行权限（IIS 上传目录独立配置）。

---

### P3（低危 / 建议）

1. `hashEqual` 长度不同立即返回（轻微时序差），可先比较长度再逐字节异或（对等长 hash 已是恒定时间，风险很低）。
2. `Response.redirect` 连续两次 `replace(/[\r\n]/g,"")` 冗余；`FastController.jump` 对错误页也返回 HTTP 200（`code` 默认 200），可考虑错误提示用 4xx/5xx。
3. `FastThrottle` 固定窗口 `Cache.get → count+1 → Cache.set` 无锁非原子；memory 驱动仅进程内（IIS 多工作进程不共享），大并发下限流偏松。
4. `FastDb` 无参数化查询，全靠 `_quote → sqlSafe`；`whereRaw/order/group/join` 约定"受信"，建议文档加粗警示，或对 `order/group` 做白名单正则。
5. 框架默认 `upload.allowExt: "*"`（`core/Bootstrap.asp` 91 行）过宽；三应用配置已各自收紧，但默认值仍建议改为 `jpg,png,gif` 之类安全集。
6. `web.config` 拦截规则只匹配 `REQUEST_URI` 路径前缀，若站点被反向代理改写过路径，需复核 `REQUEST_URI` 是否仍是原始值。
7. 视图文档 `view.md` 与 `View.asp` 头注释中的 `$("users")` 写法本身有误（`$` 不是函数），一并勘误。
8. `article/index` 的演示回退分页依赖 `this.paginate` 的 `page` 来自 `req.int("page")`，`page=0` 被 `FastPager` 钳到 1，行为正确，仅提示有边界测试覆盖即可。

---

## 三、已确认正常 / 做得好的部分（保留）

| 项 | 验证 |
|---|---|
| 6 个入口 | index/api/admin/default/captcha/deny 均正常响应 |
| 冒烟回归 | **21/21 通过**（含安全拦截、404、JSON、验证码 SVG） |
| 动作黑名单 | 基类方法不可路由（`/Index/session/...` 404） |
| 源码/数据拦截 | `/core/`、`/apps/`、`.mdb`、`logs`、`tests` 均 404（deny.asp） |
| CSRF | 无 token 表单 403、带 token 通过；后台登录页含 `_csrf` 隐藏域 |
| 验证码 | 刷新强制换码、校验后销毁；SVG 文本渲染可用 |
| 上传（含 FastImage） | jpg↔jfif 转换落盘字节正确；`.jfif` 白名单放行 |
| 文件型 Session | SID 白名单校验（`^[A-Za-z0-9]{8,64}$`）；Cookie `HttpOnly; SameSite=Lax`（实测 Set-Cookie 头） |
| API JSON | `/api.asp?c=Probe&a=jsonb` JSON 体解析正确 |
| 开放重定向 / XFF 信任 | 已修复项仍有效（仅 trustedProxies 采信 XFF） |
| 日志 | 新日志 UTF-8，按天分文件，level 过滤生效 |

---

## 四、修复路线图（建议顺序）

1. **P1-1 路径越界**（安全最高优先）：`mapPath` 拒绝 `..` + `download` 规范化比对 + 补冒烟用例。
2. **P1-2 ACCESS 分页**：修 `_limitSql`/`buildSelect` 偏移分支，补 page1/page2/page999/limit 断言。
3. **P1-3 视图 `viewData`**：注入 `viewData` 并统一文档（改完可再跑一遍视图用例）。
4. **P2-1 / P2-2 / P2-3**：Ajax 500、`FA_Session.keys`、`X-Rewrite-URL` 可信化（都是几行代码）。
5. **P2-6 死配置**：实现 `security.xss`/`cookie`/`captcha.expire` 或在文档标注；`P2-10` JSON 请求的 CSRF 头来源。
6. **P2-7 / P2-8 / P2-9 / P2-11**：日志追加、随机源、图片性能、部署拦截清单。
7. **P2-4 / P2-5 与 P3**：错误注释、路径参数解码、杂项。

---

## 五、附：复现与探针

本次探针均临时放置于部署目录，验证后已全部删除并复跑冒烟通过：

- `probe_image.asp`：`FastImage.detect/convert/isJfif/isJpeg`（未发现问题）
- `probe_upload.asp`：multipart + `imageConvert`（未发现问题）
- `probe_check.asp`：`typeof FA_Session.keys` → `undefined`（P2-2）
- `apps/home/Controllers/ProbeController.asp` + `Views/Index/probe*.asp`：`viewData`/`$` 500（P1-3）、`page/limit` 实测（P1-2）、`download ..\`（P1-1）、`X-Rewrite-URL`（P2-3）
- `apps/api/Controllers/ProbeController.asp`：JSON body（正常）
- 清理后 `python tests/smoke_check.py` → PASS=21 FAIL=0
