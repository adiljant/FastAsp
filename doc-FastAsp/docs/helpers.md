---
sidebar_position: 14
slug: /helpers
---

# 助手函数

控制器、视图与应用公共函数中可直接调用两类助手：**全局函数**（`Functions.asp` 注入）与 **工具集 `F`**（`Helpers.asp`，内部模块与业务代码均可使用）。

## 全局助手函数

| 助手 | 签名 | 说明 |
| --- | --- | --- |
| `e(str)` | `e(str)` | HTML 转义，等价 `Security.htmlEncode`；视图输出用户内容时优先使用 |
| `url(path, params)` | `url(path, params)` | 生成 URL，等价 `this.router.buildUrl` |
| `input(name, def)` | `input(name, def)` | 混合读取参数，优先 POST 其次 GET |
| `session(k, v?)` | `session(k, v)` | Session 读写；`v` 省略读取，`null` 删除；`session({k:v})` 批量写 |
| `cookie(n, v?, opts?)` | `cookie(n, v, opts)` | Cookie 读写；`v` 省略读取，`null` 删除；`cookie({n:v}, opts)` 批量写；`opts` 见下 |
| `config(k, v?)` | `config(k, v)` | 配置读写；点号分组、整段对象深度合并、`config({...})` 批量写 |
| `dump(obj)` | `dump(obj)` | 对象转字符串，便于调试输出 |
| `now()` | `now()` | 当前时间字符串 `yyyy-MM-dd HH:mm:ss` |
| `captcha_check(code)` | `captcha_check(code)` | 验证码校验，等价 `Captcha.check` |
| `md5(str)` | `md5(str)` | MD5 十六进制摘要，等价 `Hash.md5` |
| `password_hash(plain)` | `password_hash(plain)` | 加盐口令哈希，等价 `Hash.password_hash` |
| `password_verify(plain, stored)` | `password_verify(plain, stored)` | 口令校验，等价 `Hash.password_verify` |

### 路由内省

| 助手 | 说明 |
| --- | --- |
| `appName()` | 当前应用名（如 `home` / `admin` / `api`） |
| `controllerName()` | 当前控制器名（如 `Article`） |
| `actionName()` | 当前动作（方法）名（如 `show`） |
| `routeInfo()` | 当前路由对象 `{ app, controller, action, group, args, segments }` |

### 请求类型判断

| 助手 | 说明 |
| --- | --- |
| `isPost()` | 是否 POST 请求 |
| `isGet()` | 是否 GET 请求 |
| `isAjax()` | 是否 AJAX 请求（`X-Requested-With: XMLHttpRequest`） |
| `isJson()` | 是否 JSON 请求（`Content-Type: application/json`） |

### 类型与变量判断

控制器、模型、公共函数可直接调用；视图模板内置类型判断与常用字符串助手（`isset / empty / trim / strlen / substr / explode / implode / is_email / is_mobile` 等，见下表标注）。

| 助手 | 说明 |
| --- | --- |
| `isset(...vals)` | 全部已定义且非 `null` 才为真；支持多参依次判断 |
| `empty(v)` | 等价 PHP `empty`：`null / undefined / "" / false / 0 / "0" / 空数组` 视为空 |
| `is_null(v)` | 是否为 `null` |
| `is_array(v)` | 是否数组 / 类数组 |
| `is_object(v)` | 是否普通对象（数组不算对象） |
| `is_string(v)` | 是否字符串 |
| `is_bool(v)` | 是否布尔值 |
| `is_number(v)` | 是否数值类型（且非 `NaN`） |
| `is_numeric(v)` | 是否数字或数字字符串（如 `"12.5"`、`-7`） |
| `is_scalar(v)` | 是否标量（字符串 / 数字 / 布尔） |
| `in_array(val, arr, strict?)` | 是否包含在数组中；`strict=true` 全等比较 |
| `count(v)` | 数组取长度；普通对象取可枚举自有键数；其余为 `0` |
| `array_key_exists(k, obj)` | 对象是否含自有键 |
| `value(obj, k, def)` | 安全取值，`obj[k]` 缺失或为 `null` 时回落 `def` |

```js
if (!isset(name)) { this.error("缺少参数"); return; }
if (empty(list))  { this.assign("list", []); }
if (in_array(role, ["admin", "editor"], true)) { /* 有权限 */ }
var uid = value(this.req.all(), "uid", 0);
```

### 字符串助手

| 助手 | 说明 |
| --- | --- |
| `trim(s)` | 去首尾空白 |
| `ltrim(s)` / `rtrim(s)` | 去左 / 右空白 |
| `strtolower(s)` / `strtoupper(s)` | 大小写转换 |
| `ucfirst(s)` | 首字母大写，其余转小写 |
| `strlen(s)` | 字符长度；`null / undefined` 为 `0` |
| `substr(s, start, len?)` | 子串；`start` 可为负（从尾部算），`len` 省略取到末尾，`len` 为负表示距末尾长度 |
| `str_replace(search, replace, subject)` | 全局替换所有出现 |
| `strpos(haystack, needle, offset?)` | 查找子串位置，找不到返回 `-1` |
| `explode(sep, str, limit?)` | 按分隔符拆分为数组；`limit` 同 PHP（正数限元素数，负数丢末尾若干，`0` 返回整串单元素） |
| `implode(glue, arr)` / `join(glue, arr)` | 数组拼接为字符串 |

### 数组助手

| 助手 | 说明 |
| --- | --- |
| `array_keys(obj)` | 取对象自有键名数组 |
| `array_unique(arr, strict?)` | 去重；`strict=true` 全等比较 |

### 格式校验

| 助手 | 说明 |
| --- | --- |
| `is_email(v)` | 邮箱格式（与验证器 `email` 规则同一套正则） |
| `is_url(v)` | `http / https` URL |
| `is_mobile(v)` | 中国大陆手机号 `1[3-9]` 开头 11 位 |
| `is_alpha(v)` | 仅字母、数字、下划线 |

```js
var parts = explode(",", trim(input("tags")));
if (is_email(email)) { this.assign("email", email); }
```

```js
var name = input("username");
this.assign("home", url("Index/index"));
Log.debug(dump(this.req.all()));
this.config("cache.ttl", 1800);
```

### 扩展类（FastDate / FastFile / FastStr / FastArr）

控制器、模型、公共函数可直接使用四个静态单例；视图模板内置 `FastDate / FastStr / FastArr`。

**FastDate 日期**

| 方法 | 说明 |
| --- | --- |
| `parse(v)` | 解析 Date / 时间戳 / `"yyyy-MM-dd HH:mm:ss"` 字符串，失败返回 `null` |
| `format(d, fmt?)` | 格式化，占位 `yyyy MM dd HH mm ss` |
| `now(fmt?)` / `today()` | 当前时间 / 今天日期 |
| `addDays(d, n)` / `addMonths(d, n)` / `addYears(d, n)` / `addHours(d, n)` / `addMinutes(d, n)` | 偏移，返回新 `Date` |
| `diffDays(a, b)` / `diffHours(a, b)` | 相差天数 / 小时 |
| `weekDay(d)` / `isWeekend(d)` / `isFuture(d)` / `isPast(d)` | 星期几与时间判断 |
| `between(d, start, end)` / `age(birth)` | 区间判断 / 周岁 |

**FastFile 文件**

| 方法 | 说明 |
| --- | --- |
| `exists(p)` / `isFile(p)` / `isDir(p)` | 存在 / 文件 / 目录判断 |
| `read(p)` / `write(p, text)` / `append(p, text)` | 读 / 写 / 追加 |
| `mkdir(p)` / `list(dir, ext?)` | 递归建目录 / 列举文件 |
| `size(p)` / `name(p)` / `ext(p)` / `basename(p)` / `dirname(p)` | 大小与路径信息 |
| `delete(p)` | 删除文件 |

**FastStr 字符串**

| 方法 | 说明 |
| --- | --- |
| `len(s)` / `trim` / `ltrim` / `rtrim` / `lower` / `upper` | 长度与裁剪大小写 |
| `ucfirst(s)` / `ucwords(s)` | 首字母 / 每个单词首字母大写 |
| `substr` / `replace` / `pos` / `contains` / `startsWith` / `endsWith` | 截取与查找 |
| `explode` / `implode` / `limit` / `repeat` / `padLeft` / `padRight` / `random` | 拆分、拼接、截断、填充、随机串 |

**FastArr 数组**

| 方法 | 说明 |
| --- | --- |
| `keys(obj)` / `values(a)` / `count(a)` / `isEmpty(a)` | 键名、取值、长度、空判断 |
| `includes` / `unique` / `merge` / `slice` | 包含、去重、合并、切片 |
| `first` / `last` / `push` / `pop` / `shift` / `remove` | 首尾取值与出入栈 |
| `pluck(arr, field)` / `where(arr, field, val)` / `flatten(a)` | 取列、过滤、一层扁平化 |

对应的全局日期 / 文件助手：

| 助手 | 说明 |
| --- | --- |
| `date(fmt?)` | 当前时间格式化 |
| `date_format(d, fmt)` | 格式化指定日期 |
| `today()` | 今天 `yyyy-MM-dd` |
| `date_diffDays(a, b)` | 相差天数 |
| `age(birth)` | 周岁 |
| `file_get_contents(p)` | 读文件内容 |
| `file_put_contents(p, text)` | 写文件 |
| `file_exists(p)` | 是否存在 |
| `file_delete(p)` | 删除文件 |
| `mkdir(p)` | 递归建目录 |

```js
var next = FastDate.format(FastDate.addDays("2026-12-23", 7), "yyyy-MM-dd");
var names = FastArr.pluck(list, "username");
FastFile.write("public/data/flag.txt", "ok");
```

### Session / Cookie 写法

```js
/* Session */
session("uid", 12);                 // 写
var uid = session("uid");           // 读
session({ uid: 12, name: "阿地江" }); // 批量写
session("uid", null);               // 删

/* Cookie：opts = { expires, expire, path, domain, secure, httponly, samesite }
   默认 HttpOnly + SameSite=Lax，HTTPS 自动 Secure */
cookie("visit", "1", { expires: 60, path: "/" });
cookie({ n1: "v1", n2: "v2" }, { expires: 120 });
var visit = cookie("visit");
cookie("visit", null);
```

### 配置写法

```js
config();                            // 全量
config("database");                  // 整段
config("database.host");             // 单项
config("debug", false);              // 写标量
config("database", { port: 3307 });  // 整段深度合并
config("database.port", 3307);        // 点号写
config({ "debug": false, "cache.ttl": 1800 });  // 批量写
```

## 工具集 F（常用方法）

`F` 在控制器、模型、公共函数中可直接使用；视图默认不注入 `F`。

### 类型与字符串

| 方法 | 说明 |
| --- | --- |
| `F.isEmpty(v)` | 是否为空串 / `null` / `undefined` |
| `F.trim(s)` | 去首尾空白 |
| `F.toStr(v)` | 转字符串 |
| `F.toInt(v, def)` | 安全转整型，失败返回 `def` |
| `F.toBool(v)` | 转布尔（`1/true/on/yes` 为真） |
| `F.inArray(arr, val)` | 值是否在数组中 |
| `F.isArray(v)` | 鸭式判断数组 / 类数组 |
| `F.upper(s)` / `F.lower(s)` | 大小写转换 |
| `F.now()` | 当前时间字符串 |
| `F.getExt(name)` | 取小写扩展名（不含点） |
| `F.format(tpl, ...args)` | 模板填充，`"你好 {0}"` 形式 |
| `F.extend(dest, src)` | 对象合并，`src` 覆盖 `dest` |

### 随机与换算

| 方法 | 说明 |
| --- | --- |
| `F.randomStr(len)` | 随机数字字母串 |
| `F.randomNum(len)` | 随机数字串（走 GUID 熵池 + 拒绝采样，非 `Math.random`） |
| `F.sizeToBytes(v)` | `"2Mb"` / `"512kb"` 换算为字节 |
| `F.formatDate(d, fmt?)` | 日期格式化，默认 `yyyy-MM-dd HH:mm:ss` |

### 文件系统（FSO）

| 方法 | 说明 |
| --- | --- |
| `F.mapPath(rel)` | 相对路径转物理路径；拒绝含 `..` 段的相对路径（抛错，防越界） |
| `F.normalizePath(p)` | 规范化物理路径（折叠 `..`/`.`、统一斜杠、转小写），用于根目录边界比对 |
| `F.joinPath(...)` | 拼接路径段 |
| `F.fileExists(p)` / `F.dirExists(p)` | 文件 / 目录是否存在 |
| `F.readFile(p)` / `F.writeFile(p, text)` | 读 / 写文本（UTF-8；读取自适应 BOM，写入为无 BOM） |
| `F.appendFile(p, text)` | 追加写入（真追加，UTF-8 无 BOM，不整文件重写；日志用） |
| `F.stripBom(s)` | 去除字符串首部 BOM |
| `F.createDirRecursive(dir)` | 递归创建目录 |
| `F.listFiles(dir, ext?)` | 列出目录文件（可按后缀过滤） |
| `F.parentDir(p)` | 取父目录 |
| `F.jsStringLiteral(s)` | 转 JS 字符串字面量（模板编译用） |

### 随机、标识与安全工具

| 方法 | 说明 |
| --- | --- |
| `F.guid()` | 生成 GUID 风格标识串 |
| `F.entropyHex(len)` | 随机十六进制串（时间熵 + 随机数） |
| `F.randomToken(len)` | 随机令牌串（字母数字） |
| `F.hashCode(s)` | 双 32 位字符串哈希（缓存文件名等） |
| `F.ipMatch(ip, pattern)` | IP 匹配：精确 / 通配 `192.168.*` / CIDR `10.0.0.0/8` |
| `F.ipInList(ip, list)` | IP 是否命中名单（任一项匹配） |
| `F.bytesOf(v)` | 字符串按 UTF-8 转字节数组（不依赖 VBArray） |
| `F.writeCookie(name, value, opts)` | 经 Set-Cookie 头写 Cookie：默认 HttpOnly + SameSite=Lax，HTTPS 自动 Secure，`None` 强制 Secure；头已发送时回退对象模型 |

### 校验与安全对照

安全类方法在 `Security` 上，不在 `F`：

| 方法 | 说明 |
| --- | --- |
| `Security.htmlEncode(str)` | HTML 转义 |
| `Security.xssClean(str)` | XSS 清洗 |
| `Security.sqlEscape(v)` / `Security.sqlSafe(v)` | SQL 转义 / 转义并剥离注释 |
| `Security.intSafe(v)` | 强制整型转换 |
| `Security.token()` / `Security.field()` / `Security.checkCsrf(v)` | CSRF Token |
| `Hash.md5(s)` / `Hash.password_hash(p)` / `Hash.password_verify(p, h)` | 摘要与口令哈希，见 [安全组件](./security#密码哈希hash) |

## 控制器内等价助手

| 全局函数 | 控制器方法 | 说明 |
| --- | --- | --- |
| `session(k, v?)` | `this.session(k, v?)` | Session 读写 |
| `cookie(n, v?, opts?)` | `this.cookie(n, v?, opts?)` | Cookie 读写 |
| `config(k, v?)` | `this.config(k, v?)` | 配置读写 |
| — | `this.cache(k, v?, ttl?)` | 文件缓存读写，见 [缓存](./cache) |
| `captcha_check(code)` | `this.checkCaptcha(code)` | 验证码校验 |
