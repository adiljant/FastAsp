# FastAsp 框架全面审查报告

- 审查日期：2026-12-25
- 源码目录：`E:\aspcode\FastAsp`（与部署版内容一致，仅 `public/logs/20261225.log` 多出运行日志）
- 部署目录：`E:\aspweb`，站点：`http://localhost:81/`（IIS 10 + 经典 ASP / JScript）
- 审查方式：通读 `core/` 全部 28 个文件 + `apps/home|admin|api` 全部控制器/模型/配置/路由/视图 + `tests/`；在真机 IIS 上做黑盒验证（含 2 个临时诊断页，验证后已删除；`public/cache`、`public/uploads` 无残留）。

---

## 0. 结论摘要

框架在 ASPPY 参考引擎上的测试是通过的，但在**真机 IIS** 上存在若干**阻断级/可接管级**问题：基类方法被当作控制器动作暴露（可写 Session 直接绕过后台登录）、应用源码与数据库可直接下载、文件读写编码不一致导致文件缓存与文件 Session 在 IIS 上实际失效、multipart 上传在 IIS 直接 500、CSRF 配置形同虚设、API 响应被入口 HTML 注释污染导致不是合法 JSON。

| 级别 | 数量 | 代表问题 |
| --- | --- | --- |
| P0 致命 | 4 | 基类方法暴露→后台登录绕过/开放重定向；源码与 mdb 直下；UTF-16/UTF-8 读写不一致；multipart 上传 500 |
| P1 高危 | 8 | CSRF 未生效；验证码可脚本读取；API JSON 非法；XFF 可伪造；MySQL 转义缺陷；文件 Session 路径穿越；Json.parse eval；Access/限流死代码 |
| P2 功能/中危 | 20+ | 分页失效、上传错误判断、调试信息泄露、Cookie 无 HttpOnly、无安全响应头、日志/缓存/Session 在 Web 根内等 |

---

## 1. P0 致命问题（已实测复现）

### 1.1 控制器基类方法被当作动作暴露 → 任意写 Session / 后台登录绕过 / 开放重定向

**位置**：`core/Bootstrap.asp:318-327`（`findAction`）、`core/Controller.asp:33-203`（基类原型方法）

`findAction` 用 `typeof ctrl[action] === "function"` + `for..in` 沿原型链查找，只要是函数就执行。`FastController.prototype` 上的 `session / cookie / cache / redirect / display / config / model / validate / jump / checkCaptcha` 等全部变成可访问的 URL 动作。`_cleanName` 只限制 `\w+`，挡不住这些名字。

**实测证据**：

```http
# 1) 通过前台任意控制器写入 ASP 原生 Session（所有应用共用同一 ASPSESSIONID）
GET /Index/session/AdminLogin/1          -> 200
GET /Index/session/AdminUser/admin       -> 200
GET /admin/Index/index                   -> 200，返回后台首页（已登录为 admin）

# 2) 开放重定向
GET /index.asp?c=Index&a=redirect&id=http://evil.example/phish
-> 302 Location: http://evil.example/phish

# 3) 其它被暴露的基类动作（全部 200）
/Index/display/Index/index   # 渲染任意视图模板
/Index/config/<key>/<val>    # 运行时改写配置
/Index/cookie/<name>/<val>   # 写任意响应 Cookie
/Index/cache/<key>/<val>     # 写缓存
/Index/json                  # 输出 null
```

**影响**：无需任何凭据即可冒充任意登录态（`AdminLogin`/`FastAspUser`/`FastAspUid` 等键名都在源码与配置中明文可见）；开放重定向可用于钓鱼；`display`/`config` 等扩大攻击面。

**修复建议**：
- 只允许**控制器自身声明**的公开动作；拒绝 `FastController.prototype` / `FastAuthController.prototype` 上的所有方法名、`Object.prototype` 方法名（`constructor`/`toString` 等）以及 `_` 开头的方法。例如：

```js
function findAction(ctrl, action) {
    if (!/^[A-Za-z][A-Za-z0-9_]*$/.test(action)) return null;
    if (action.charAt(0) === "_") return null;
    if (typeof FastController.prototype[action] === "function") return null;
    if (typeof FastAuthController.prototype[action] === "function") return null;
    if (Object.prototype[action] !== undefined) return null;
    // 再做原有大小写不敏感查找，且只认自有/控制器原型上的函数
}
```
- 建议在控制器上显式声明 `actions: [...]` 白名单（或至少加黑名单）。
- 后台会话键建议改为服务端随机凭证（不要把可预测键的原始值直接当登录标记）。

---

### 1.2 应用源码、数据库、测试结果可直接 HTTP 下载

**位置**：站点根 = 框架根；`web.config` 只配了 rewrite，没有访问控制；`apps/**` 文件不带 `<% %>`，IIS 经典 ASP 会把 `<% %>` 之外的内容当字面量直接输出；`/core/*.asp` 因有 `<%` 被执行成 500（反而暴露不了，但同样应拦截）。

**实测证据（HTTP 200）**：

| URL | 结果 |
| --- | --- |
| `/apps/home/Conf/Config.asp` | 200，原始源码 4687 B |
| `/apps/home/Controllers/IndexController.asp` | 200，原始源码 2342 B |
| `/apps/home/Models/UserModel.asp` | 200，1443 B |
| `/apps/home/Validate/UserValidate.asp`、`route.asp` | 200，源码 |
| `/apps/admin/Conf/Config.asp`、`Controllers/IndexController.asp` | 200，源码 |
| `/extensions/demo.asp` | 200，源码 661 B |
| `/tests/load-result.json` | 200，`application/json` |
| `/public/data/fastasp.mdb` | 200，`application/x-msaccess`，204800 B（可下载整库） |
| `/public/logs/*.log`、`/public/cache/*.cache.json`、`/public/session/*.sess.json` | `.log` 当前因 MIME 未映射 404；`.json` 可被静态直接下载（tests 下已证实）；会话/缓存目录内容在 Web 根内 |

**影响**：真实项目的数据库连接串/账密、控制器与模型业务逻辑、校验规则全部泄露；`.mdb` 内含 users 表可直接离线读取/破解；后续 `tests/*.json`、缓存、文件 Session 都在可下载范围内。

**修复建议（Web 层立即止血）**：在 `web.config` 增加拒绝规则（或把框架目录移出站点根、只把入口脚本和 `public/uploads` 放在 Web 根）。

```xml
<system.webServer>
  <security>
    <requestFiltering>
      <hiddenSegments>
        <add segment="core" />
        <add segment="apps" />
        <add segment="extensions" />
        <add segment="tests" />
        <add segment="public\data" />
        <add segment="public\logs" />
        <add segment="public\cache" />
        <add segment="public\session" />
      </hiddenSegments>
      <fileExtensions allowUnlisted="true">
        <add fileExtension=".mdb" allowed="false" />
        <add fileExtension=".db" allowed="false" />
        <add fileExtension=".log" allowed="false" />
      </fileExtensions>
    </requestFiltering>
  </security>
</system.webServer>
```
> 更彻底：框架目录放到 Web 根之外，入口用 `<!--#include virtual-->` 或虚拟目录挂载；缓存/Session/日志/数据库统一移出站点目录。注意 `apps/*.asp` 即使补上 `<% %>` 也不应被直接执行，必须拦截。

---

### 1.3 `F.writeFile` 写 UTF-16LE，`F.readFile` 按 UTF-8 读 → 文件缓存/文件 Session 在真机 IIS 实际失效

**位置**：`core/Helpers.asp:193-231`
- `writeFile`：`fso().CreateTextFile(fp, true, true)` 第三参 `true` = Unicode（UTF-16LE + BOM）。
- `appendFile`：`OpenTextFile(fp, 8, true, -1)` 同样按 Unicode 写。
- `readFile`：`ADODB.Stream.Charset = "utf-8"` 后 `LoadFromFile` + `ReadText()`。

**实测证据**（临时诊断页写入 `{"data":{"name":"中文测试"}}` 后按框架方式读回）：
- 读出长度 95（原内容远小于此），头部为 `��{` 乱码，`eval("("+t+")")` 解析失败（`缺少 ')'`）。磁盘日志也确认为 UTF-16LE。

**影响**：
- `cache.driver: "file"`（home / admin 默认）的 `Cache.set` 写进 UTF-16、`Cache.get` 读成乱码，`Json.parse` 返回 null → **缓存永远 miss**，还可能被当成旧数据覆盖；`FastThrottle`、模型 `cache()` 一并失效。
- `session.driver: "file"`（api 应用配置）`saveBag` 写 UTF-16、`loadBag` 读乱码 → **文件会话每次请求都变空**，登录态/令牌无法保存。
- 任何使用 `FastFile.write/read` 或 `F.writeFile/readFile` 做持久化的业务都会损坏中文与 JSON。

**修复建议**：统一为 UTF-8。
- 读：`ADODB.Stream` 加载后根据 BOM 自适应（`UTF-16LE`/`UTF-16BE`/`UTF-8`），或统一用 UTF-8。
- 写：不要用 FSO `Unicode=true`；改用 `ADODB.Stream`（`Type=2; Charset="utf-8"`，`SaveToFile(path, 2)`）或用 `CreateTextFile(fp,true,false)` 只支持 ANSI 会丢中文。追加日志同理（日志可保留 UTF-16 但应统一读取约定）。
- 修复后补一条真机 IIS 用例：写中文 JSON → 读回 → `Json.parse` 成功。

---

### 1.4 multipart 上传在真机 IIS 直接 500；且 multipart 字段无法进入验证器 / `Request.Form`

**位置**：`core/Upload.asp:130-146`（`new VBArray(raw).toArray()`）、`core/Bootstrap.asp:361-365`（`uploader.parse()` 未包 try/catch，异常发生在动作 try 之外，无日志）、`core/Request.asp:44-71`（`all/param/post` 仅取 `Request.Form/QueryString`）。

**实测证据**：
- 向 `/home/Index/submit` 发合法 multipart（含 captcha、文件）→ HTTP 500 通用 IIS 错误，`public/logs` 无 FastAsp 记录。
- 临时诊断页读取相同请求：`Request.BinaryRead` 可读 349 字节，但 `new VBArray(raw)` 抛 **`缺少 VBArray`**（该 IIS 的 JScript 环境没有 `VBArray` 对象）；`Request.Form("username")` 在 multipart 下为 `undefined`。
- 另：临时诊断显示先访问 `Request.Form` 后再 `Request.BinaryRead` 会报 ASP 0206——后续修复解析器时必须保证 multipart 解析发生在任何 `Request.Form/req.form()/req.all()` 之前（当前 Bootstrap 流程顺序正确，但需保持）。

**影响**：框架主打的「表单验证 + 上传」演示在 IIS 上完全不可用：要么 500，要么（修掉 VBArray 后）因 `Request.Form` 为空导致校验报「请填写用户名」。另外 `IndexController.submit` 只在 `up.files.length > 0` 时检查 `up.error`，超限/非法类型（`files` 为空但 `error` 有值）会误报「提交成功」。

**修复建议**：
1. 用 VBScript 服务端桥接（`<script language="vbscript" runat="server">`）做二进制 multipart 扫描，或改用不依赖 `VBArray` 的二进制处理方式；不要把 `new VBArray` 作为唯一分支。
2. `uploader.parse` 外层加 try/catch 并写 `Log.error`，异常时给友好错误页而不是 IIS 500。
3. 解析出的普通字段合并进 `FastRequest`：`all()/param()/post()` 在 multipart 时回落 `uploader.fields`（优先级：QueryString/Form → uploader.fields）。
4. `submit` 先判断 `if (up.error) { this.error(up.error); return; }`，再判断文件数量。
5. 补真机 IIS 自动化用例（含中文文件名、多文件、超大文件）。

---

## 2. P1 高危 / 高优先级问题

### 2.1 CSRF 机制实际未生效

- `security.csrf` / `security.xss` 在整个 `core/` 与 `apps/` 中**没有任何引用**（仅配置里写着）。
- `apps/home/Validate/UserValidate.asp` 的 `scene.form` 只包含 `username/email/homepage`，不含 `_csrf`（视图里 `Sec.field()` 输出的隐藏域从未被校验）。`apps/home/Controllers/IndexController.asp:36` 调用 `v.check(this.req.all(), "form")`。
- 实测：不带 `_csrf` 字段的 urlencoded `POST /home/Index/submit`（校验码已从 SVG 解析）→ 302 跳回表单页并显示「提交成功，欢迎 tester」。
- 后台登录 `/admin/Index/login` 无 CSRF、无验证码、无失败次数限制、无锁定；演示账号 `admin/123456` 明文硬编码。`FastThrottle` 全项目零调用。

**修复**：在 `Bootstrap.run` 的动作分发前统一做 CSRF 校验（如 `POST/PUT/DELETE` 且 `security.csrf` 为真 → 校验 `Security.checkCsrf` 或 Access token，失败 403）；后台登录加验证码 + 限流 + 会话轮换；上线前改掉演示账号。

### 2.2 验证码可被脚本直接读取、过期配置无效

- `core/Captcha.asp:93-96` 把每个字符以 `<text ...>W</text>` 明文写入 SVG；脚本 `re.findall(r">([A-Z0-9])</text>", svg)` 即可还原。实测 SEssion 验证码 `HLKP` 一次读对并通过校验。
- `captcha.expire: 600` 从未被读取；`generate()` 若 Session 已有码则原样复用，只有 `check()` 后才清除（无时间过期）；生成/令牌均用 `Math.random`。
- 结论：该验证码可被简单脚本 100% 识别，不能作为人机主防线；只能算 UX 辅助。建议：SVG 字符转 path / 加噪变形、绑定时间戳 TTL、每次刷新换码、配合限流与行为风控。

### 2.3 API 响应被入口 HTML 注释污染 → 非法 JSON

- `api.asp`（以及 `index.asp`/`admin.asp`/`default.asp`/`captcha.asp`）在 `<% %>` 之外有 `<!-- ... -->` 注释，ASP 会原样输出到响应体最前面。
- 实测 `/api.asp` 响应体为：`\r\n<!-- FastAsp API 入口：绑定 api 应用，默认 JSON 响应 -->\r\n{"code":1,...}`；`json.loads` 失败：`Expecting value: line 2 column 1`。`Content-Type: application/json` 却返回非 JSON，所有严格 JSON 客户端都会报错。
- HTML 页面同样以注释开头位于 `<!DOCTYPE html>` 之前，可能触发旧 IE 怪异模式。
- **修复**：把入口注释改到服务端脚本块内（`<% /* ... */ %>`）或删除；为 JSON 响应加单元测试断言可解析。

### 2.4 `Request.ip()` 无条件信任 `X-Forwarded-For` / `Client-IP`

- `core/Request.asp:167-177` 先取 `HTTP_X_FORWARDED_FOR`、再 `HTTP_CLIENT_IP`，最后才 `REMOTE_ADDR`。
- 影响：Access 的 `ipAllow/ipDeny`（虽当前未自动接线）、限流 key、审计日志中的 IP 都可被客户端伪造请求头绕过。
- 修复：增加 `trustedProxies` 配置，仅当 `REMOTE_ADDR` 在代理白名单内时才采信 XFF，否则一律 `REMOTE_ADDR`。

### 2.5 SQL 转义对 MySQL 不安全，且查询构造器存在误用面

- `Security.sqlEscape` 只做 `'` → `''`，不处理反斜杠；MySQL 默认（未开 `NO_BACKSLASH_ESCAPES`）会把 `\'` 当转义引号，值 `\' OR 1=1#` 可逃逸出字符串字面量（`#` 未被 `sqlSafe` 清除）。`sqlSafe` 删除 `--`、`/*`、`*/` 还会破坏合法数据（如含 `--` 的文本），且不处理 `#`、`/*!`。
- `FastDb` 无参数化查询实现（未用 `ADODB.Command` 参数），全链路靠字符串拼接。
- `FastQuery` 的 `whereRaw / order / group / having / field / join(on)` 均为原始 SQL（约定为受信输入，但一旦业务把用户输入传进去即注入）；`update()/del()` 无 where 时会影响全表（`FastModel.update(data, where)` 的 where 可选）。
- `FastQuery._quote` 把「纯数字字符串」当数值字面量输出（`core/Model.asp:260`）：`"01234"` 邮编/工号会变成 `01234`，在数值列/ACCESS 下丢前导零或类型不匹配。
- **修复**：接入 `ADODB.Command` 参数化；按驱动做转义（MySQL 必须处理 `\` 与 `\0` 等）；标识符白名单化；`update/del` 无 where 时默认抛错需显式 `.allowAll()`；`_quote` 仅对真正的 number 类型不加引号。

### 2.6 文件型 Session 的 SID 未校验 → 路径穿越写/删文件

- `core/Session.asp:38-63`：`sid()` 直接取 `Request.Cookies(cookie).Value` 拼进文件名 `path + prefix + sid + ".sess.json"`，未做格式校验；`sid` 由 `F.randomStr(24)` 生成（Math.random）。
- 攻击者设置 `ApiSID=..\..\..\...`（api 应用使用 file 驱动）即可让 `saveBag` 通过 FSO 在会话目录之外创建/覆盖 `*.sess.json` 文件（内容由 `data` 序列化而来，扩展名固定但可覆盖已有 `.sess.json`，也能在其它目录建文件）。
- 另有逻辑缺陷：`sid()` 在首次请求生成的 id 未在请求内缓存，同一次请求多次 `fileOf()` 会生成不同 id（读/写落到不同文件，首请求读写不一致）。
- **修复**：cookie 值必须匹配 `^[A-Za-z0-9_-]{24,64}$`，不合法直接重新生成；请求内缓存 sid；会话目录移出 Web 根并禁止外部访问。

### 2.7 `Json.parse` 基于 `eval`，任何可写文件都可能升级成代码执行

- `core/Json.asp:61-71`：`return eval("(" + s + ")");`，用于 Session（file 驱动）、Cache 文件、Access 用户 JSON 等。
- 一旦攻击者能写入缓存/Session 文件（上传扩展名放开、路径穿越、共享主机等），或缓存数据被注入，`eval` 会执行任意 JScript。同时 `eval` 接受非 JSON 的 JS 表达式，不只是数据。
- **修复**：实现严格递归下降 JSON 解析器（ES3 兼容，几十行），彻底去掉 `eval`；`Json.stringify` 也建议补充对 `Date`/特殊字符（U+2028/2029）处理。

### 2.8 Access 权限 / 令牌 / IP 限制 / 限流未接入主流程

- 全项目检索：`checkIp` 无调用点；`checkToken` 无调用点；`access.enabled` 无判断；`FastThrottle` 无调用点；`security.*` 无引用。
- 即打开 `access.enabled: true`、配置 `ipAllow/ipDeny`、`groups`，框架也不会自动拦截或校验任何请求，除非每个控制器手工调用。
- `FastAccess.logout` 清令牌时遍历的是 ASP 原生 `Session.Contents`（`core/Access.asp:52-59`），在 `session.driver: "file"` 下清不掉文件会话中的 `FastAspAccessToken:*`。
- 另：`FastAccess.deny`（`core/Access.asp:176-187`）先 `redirect(url)`（已结束响应）再 `status()`/`write()`，会触发 ASP 响应已结束错误或状态行异常；页面分支 `write(msg)` 未做 `htmlEncode`。
- 建议：要么在 Bootstrap 装配统一中间件（IP → 登录 → 规则 → CSRF/Token），要么删掉这些配置与入口避免“看起来安全实际没开”；`deny` 先判断跳转则直接返回，非跳转分支对 msg 转义并使用完整状态串（`"403 Forbidden"`）。

---

## 3. 功能缺陷与中危问题

### 3.1 分页双重失效（已实测）

1. `FastRouter.buildUrl`（`core/Router.asp:235-239`）在未命中反向路由且 `segs.length < 4` 时把 `params` 追加为路径段：`this.paginate()` 生成 `buildUrl("User/index", {page:p})` → `/home/User/index/2.html`。Router 把末尾 `2` 解析成动作参数 `args[0]`，而控制器 `this.req.int("page",1)` 读的是查询串 → 永远 page=1。
   - 实测 `/home/User/index/2.html` 与 `/home/User/index.html` 输出完全相同。
   - 建议：除已在 `routeMap` 中声明为 `:param` 的参数外，一律进查询串（`?page=2`），`paginate` 明确使用查询模式。
2. `FastQuery` 对 ACCESS 不发任何分页子句（`core/Model.asp:318-325` 仅 MySQL/SQLite 有 LIMIT；`page()` → `limit(offset,size)` 在 Access 下 `_top=""`）。实测 `User` 列表 `listRows=10` 却返回 11 条（全部匹配行），分页声明「共 11 条 / 2 页」但第二页仍是全量。
   - 建议：Access 用 `TOP n` + 子查询/键集分页（`WHERE id > 上页末位 ORDER BY id`），或在模型层切片并明确告知性能代价；分页组件应与实际切片结果一致。

### 3.2 上传与错误处理细节

- `IndexController.submit`：`up.error` 仅在 `up.files.length > 0` 时判断；超大/类型不符上传（`files` 为空但 `error` 已置）仍走成功 flash。应先判 `up.error`。
- 框架默认 `upload.allowExt: "*"`、`maxSize: -1`（`core/Bootstrap.asp:88-96`），若业务忘记覆写，可上传 `.asp/.asa/.cer` 等脚本到 Web 根 `public/uploads` → RCE。应改为安全默认值并在 `save()` 内强制拒绝可执行扩展名（asp/aspx/asa/cer/cdx/config/php/jsp 等）。
- `Uploader.save` 的 `opts.newName` 未做文件名白名单/路径净化；`filename` 仅取 basename，`..` 等边界值建议正则校验。
- 上传只校验扩展名不校验文件头/MIME（图片马、双扩展名风险）。

### 3.3 调试模式与错误信息泄露

- 三个应用的 `Conf/Config.asp` 均为 `debug: true`（且注释写着上线前改 false）。实测 `/home/Index/validate/NoSuchValidator` 返回 500 页面并展示「位置：动作 home/Index/validate；验证器不存在: NoSuchValidator」。
- `FastView._capture`（`core/View.asp:192-193`）模板编译失败时，无论 debug 与否都把错误号/行列/描述拼进 HTML 注释返回客户端。
- `Bootstrap.run` 的 `new Ctor()`、`ctrl.beforeAction()` 在 try/catch 之外；`uploader.parse` 也在外，导致这些阶段异常只能看到 IIS 通用 500 且无 FastAsp 日志。建议统一包进 try/catch 走 `FastError.report`。

### 3.4 Session / Cookie / 安全响应头

- 实测响应：`Set-Cookie: ASPSESSIONIDSARBSAQR=...; path=/` —— 无 `HttpOnly`、无 `SameSite`、无 `Secure`（HTTP 站点）；IIS 需显式配置 `httpOnlyCookies`。
- 登录成功后未更换 Session ID（`FA_Session("AdminLogin","1")` 直接写入），存在会话固定风险。
- 全站无安全响应头：`X-Content-Type-Options: nosniff`、`X-Frame-Options`/`frame-ancestors`、CSP、`Referrer-Policy` 均缺失；错误页/跳转页/上传文件可被嵌入钓鱼。
- `FA_Cookie.get` 直接 `String(Request.Cookies(name))`；不像 `FastRequest._val` 那样处理“缺失键返回空集合对象”，在 IIS 上可能得到 `"undefined"` 字符串（与框架其它读取逻辑不一致）。建议统一走带空集合保护的读取函数。
- Cookie 删除 `set(name,"",{expires:-1})` 固定 `path:"/"`，删除非根路径 Cookie 可能失败。

### 3.5 Web 根内的运行数据

- `public/cache/*.cache.json`、`public/session/*.sess.json`、`public/logs/*.log`、`public/data/*` 全部在站点根内。`.json` 可被 IIS 静态直接下载（`tests/load-result.json` 已 200 验证）；缓存文件名 = `prefix + F.hashCode(key)`（32 位非加密哈希，可预测/碰撞）；Session 文件名由可猜的 SID 构成（且当前未校验）。
- 日志是 UTF-16LE（FSO Unicode 写入），内容含完整错误描述/路径；`log.level: "debug"` 记录量大，无轮转/大小上限，存在日志注入换行风险。
- 建议：全部移出 Web 根；缓存键加站点盐值/随机化并避免 `hashCode` 碰撞；日志统一 UTF-8、按大小轮转、过滤 CR/LF。

### 3.6 请求/响应封装细节

- `FastRequest.param`（`core/Request.asp:53-57`）：POST 值为空串时回落到 GET，空提交字段会被 URL 查询串覆盖；`_val` 把合法值 `"undefined"` 视为缺省值。建议“存在即返回”，不要用空串判断存在性。
- `FastRequest.method`（`core/Request.asp:128-133`）接受 GET/POST `_method` 与请求头覆盖，允许简单 GET 伪装 DELETE/PUT，与 CSRF 组合风险更大；建议仅接受 POST body + 白名单方法。
- **JSON 请求体完全无法读取**：`application/json` 的 body 没有解析入口，`req.param/all` 读不到任何字段——`api` 应用实际上无法接收 JSON 入参（只能 query/form）。建议在 Request 中增加 `json()` 用 `Request.BinaryRead` + Json.parse 解析缓存。
- `FastResponse.status(code)` 直接 `Response.Status = String(code)`；Classic ASP 需要完整状态串（如 `"403 Forbidden"`），`FastAccess.deny` 传数字 401/403，且 `json(data, code)` 的状态行可能不符合 IIS 预期，建议统一格式化 `code + " " + reason`。
- `FastResponse.download`：`Content-Disposition` 直接拼 `suggestName`，中文名未 RFC 5987 编码，含 `"`/CRLF 可造成头注入/下载文件名错乱；`filePath` 未限制在安全目录内（若业务传用户输入即可任意文件读取）。
- `FastError.report` JSON 分支对 Ajax 只把详情放在 msg 且受 debug 控制，OK；但 `FastError.notFound` 在控制器缺省时返回 404 正常。

### 3.7 校验器缺陷

- `number` 规则用 `isNaN(parseFloat(value))`：`"123abc"` 会通过；应 `/^-?\d+(\.\d+)?$/` 全文匹配。
- `min/max` 对非数字字段直接 `parseFloat` → `NaN` 比较恒 false 而通过；应要求数字或按长度规则处理。
- `in` 用 `F.inArray` 严格相等，配置数字数组而表单为字符串 `"1"` 会误判失败；建议显式 `String()` 比较或文档说明。
- `email`/`url` 正则较粗（合法地址可能被拒）；`csrf` 规则仅在被列入 scene 时执行（见 2.1）。
- 验证失败后的验证码已被销毁属安全设计，但会带来体验问题，可接受。

### 3.8 视图与模板

- `_compile` 中 `with ($) { ... }` 会把注入数据放到标识符解析最前；若模板数据含 `e/U/config/view/session/req/res` 等同名键（如 `part(name, req.all())`），可能遮蔽助手函数/变量，导致异常或转义失效。建议保留字过滤或不用 `with`。
- 模板缺失且 `debug=false` 时 `render` 返回空串并 200，应改为抛错/404。
- 路径定位 `_locate` 仅取 `parts[0]`、`parts[1]`，多余段被静默丢弃；同时未对 `..` 归一化，建议规范化后校验必须位于 `Views` 目录内。
- `loadAppConfig/loadAppRoute/loadController/Models/Validates` 直接 `new Function` 执行磁盘文件且未剥离 UTF-8 BOM（只有模板 `_compile` 剥离了 BOM）；配置/控制器被编辑器保存为 “UTF-8 with BOM” 时可能首字符解析失败。建议统一 `stripBom`。
- `F.dump` 依赖全局 `JSON`，真机 JScript 5.8 无内置 JSON，实际会退化成 `String(obj)`（输出 `[object Object]`），调试助手名不副实。

### 3.9 其它细节/小 bug

- `FastStr.padLeft/padRight`（`core/Str.asp`）：返回 `s.substring(0, Math.max(n, s.length))`，当 pad 长度超过 n 时不会截到 n，结果长度可能大于 n。
- `F.hashCode` 32 位可能碰撞，作缓存文件名时不同 key 可能互相覆盖；`Math.random` 用于 CSRF Token/验证码/会话 ID/随机盐，非密码学安全（Token 与盐建议换取 crypto 随机源，Classic ASP 可用 `CAPICOM`/系统加密 COM，或至少混合时间+多源熵）。
- `Hash.password_hash` 为 MD5 加盐两轮（`$fa$salt$md5(md5(salt+plain)+salt+plain)`），现代口径下强度不足；`password_verify` 还兼容裸 MD5 存储。演示可以，生产建议换 bcrypt/argon2（若必须纯 ASP，至少增加迭代轮数与 HMAC-SHA256 类实现）。
- `FastQuery` 聚合 `count()` 带 `GROUP BY` 时只取第一行 `cnt`；`join`/`field` 未转义；`insert({})` 空数据会拼出非法 SQL；`lastInsertId` 在 Access 上用 `@@IDENTITY` 对触发器场景可能取错。
- 每条请求重复读盘并 `new Function` 编译 Config/route/模型/校验器/视图模板（无模板缓存/编译缓存），`Bootstrap` 还创建两遍 Request/Router 并 resolve 两次；真机并发下开销明显，建议做文件 mtime 版本化内存/文件缓存。
- `Access.can` 中 `rule === "*"` 只要登录即通过（设计如此，注意）；超管组 `admin` 任意权限通过（设计如此）。
- `F.readFile` 在 `ADODB.Stream` 不可用时回退 FSO `Unicode` 读取，会把普通 UTF-8 配置读乱，回退分支需按 BOM 判断。
- `route.asp` 的 `routeMap` 参数匹配遍历顺序依赖对象枚举顺序；`_isApp` 以“目录存在”判断应用，未校验应用名格式（建议 `^\w+$`），`..` 等值在非规范化服务器上可能造成越权读其它目录配置/控制器。
- `Response.Charset` 设置后 IIS 同时输出 `Content-Type: text/html; Charset=utf-8`（已带 charset）再 `setHeader("Content-Type", "application/json; charset=utf-8")` 由 ASP `AddHeader` 覆盖，实测 API Content-Type 正常，但 `Response.Charset` 又追加 `; Charset=utf-8`（在 captcha 响应头里已看到重复 `charset=utf-8; Charset=utf-8`），建议统一用 `Response.ContentType`。

---

## 4. 建议修复顺序（Roadmap）

1. **立即（上线前必做）**
   - 修 `findAction` 白名单/黑名单，消除基类动作暴露（1.1）——可同时消除开放重定向。
   - `web.config` 拦截 `core/apps/extensions/tests/public/data|logs|cache|session` 与 `.mdb/.log/.json`（1.2）；最好迁出 Web 根。
   - 统一文件读写 UTF-8（1.3），恢复缓存与文件 Session。
   - 重写/修复上传解析并合并 multipart 字段（1.4），加异常日志。
   - 删除入口 HTML 注释或包进 `<% %>`，修 API JSON（2.3）。
   - 三个应用 `debug` 改 `false`（3.3）。
2. **一周内**
   - 接入统一 CSRF 校验与后台登录防护（2.1）；验证码升级（2.2）。
   - `Request.ip` 可信代理、SQL 参数化/MySQL 转义、去掉 `eval` JSON 解析、Session SID 校验（2.4-2.7）。
   - Access/限流接线或移除死配置（2.8）。
   - 处理分页与 Access 分页（3.1）、Cookie 安全属性与安全头（3.4）。
3. **持续整改**
   - 3.2-3.9 的其它项；补真机 IIS 自动化回归（上传、编码、分页、CSRF、权限），避免再出现「只在 ASPPY 上通过」的偏差。

---

## 5. 已验证正常/做得好的部分（供保留）

- 输出转义：视图默认 `e()` 使用 `htmlEncode`，首页/文章/用户/表单/布局的输出均做了转义；flash 消息也经 `e()`。
- 路由的控制器/动作名 `_cleanName` 仅允许 `\w+`，`/home/../../web.config` 被 IIS 归一/拒绝（404/403），未见基础路径穿越。
- `.git`、`web.config` 不可直接下载（404）；`public/*` 目录列举关闭（403）。
- 后台 `FastAuthController` 守卫本身生效：未登录 `GET /admin.asp` → 302 到 `/admin/Index/login.html`；正常 `admin/123456` 登录流程可用（但可被 1.1 绕过）。
- 验证码 `Captcha.check` 校验后即销毁，可防同一码重放；模板 `e()` 对 `<script>` 等输出已转义。
- 404 兜底、AJAX/JSON 分支响应、HTML 视图中文编码（配置文件 UTF-8）在真机 IIS 上正常。
- `Hash.md5`/`password_hash` 接口自洽，`password_verify` 常量时间比较思路正确（强度问题见 3.9）。

---

## 6. 附：本次真机探测矩阵（节选）

| 请求 | 实测结果 | 结论 |
| --- | --- | --- |
| `GET /`、`/home/Article/index.html`、`/home/User/index.html`、`/home/form.html`、`/admin/Index/login.html` | 200，中文正常 | 基础渲染 OK |
| `GET /admin.asp` 未登录 | 302 → `/admin/Index/login.html` | 守卫 OK（可绕过） |
| `GET /Index/session/AdminLogin/1` → `GET /admin/Index/index` | 200 后台首页 | 登录绕过（1.1） |
| `GET /index.asp?c=Index&a=redirect&id=http://evil.example/phish` | 302 外部 Location | 开放重定向（1.1） |
| `GET /apps/home/Conf/Config.asp`、`/apps/admin/Controllers/IndexController.asp`、`/extensions/demo.asp` | 200 源码 | 源码泄露（1.2） |
| `GET /public/data/fastasp.mdb` | 200，application/x-msaccess | 数据库泄露（1.2） |
| `GET /tests/load-result.json` | 200 application/json | 测试文件可下（1.2） |
| `GET /api.asp` | 200 但 body 前有 HTML 注释，JSON 解析失败 | API JSON 非法（2.3） |
| `GET /home/Index/validate/NoSuchValidator` | 500 页面含内部错误详情 | debug 泄露（3.3） |
| `POST /home/Index/submit`（urlencoded，无 `_csrf`，验证码由 SVG 解析） | 302 → 成功 flash「提交成功，欢迎 tester」 | CSRF 缺失 + 验证码可读（2.1/2.2） |
| `POST /home/Index/submit`（multipart，小文件） | 500 通用错误、无日志 | 上传 500（1.4） |
| 临时诊断：FSO Unicode 写 + Stream utf-8 读 | 读回乱码、eval 失败 | 编码不一致（1.3） |
| `GET /home/User/index/2.html` | 与 page1 相同 11 条 | 分页失效（3.1） |
| `GET /public/session/` 等 | 403（目录列举关闭） | OK |

> 说明：审查过程中创建的 `_diag_upload.asp`、`_diag_io.asp` 与 `public/cache/_diag_test.txt` 均已删除，未改动业务源码与部署配置。
