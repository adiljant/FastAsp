---
sidebar_position: 3
slug: /configuration
---

# 配置

配置分四级，优先级由低到高依次为：

1. `core/Bootstrap.asp` 内的**默认配置**（出厂值）
2. `apps/config/common.asp` 的**公共配置**（跨应用共享的分组，如数据库连接、验证码、日志基础项）
3. `apps/<app>/Conf/Config.asp` 的**应用配置**（覆盖公共配置，只写差异项）
4. 入口 `FastAsp.run(options)` 传入的**临时选项**

配置按 ThinkPHP 风格分组，同时保留常用扁平键兼容旧写法。应用与公共配置中未写出的分组 / 键，自动继承上一级。

## 配置分组一览

| 分组 | 说明 |
| --- | --- |
| `database` | 数据库连接、驱动、表前缀、主键（见 [数据库](./database)） |
| `route` | 路由键名、静态映射、URL 后缀 |
| `view` | 布局、布局目录、内容占位名 |
| `upload` | 上传保存目录、扩展名、大小限制、命名策略 |
| `cache` | 缓存驱动（file/memory）、目录、前缀、默认有效期 |
| `session` | 会话驱动（native/file）、落盘目录、SID Cookie、有效期 |
| `cookie` | Cookie 配置 |
| `captcha` | 验证码位数、尺寸、字符集、Session 键 |
| `security` | XSS、CSRF 开关、可信代理名单 |
| `throttle` | 全局 / 按 IP 限流（固定窗口） |
| `log` | 日志开关、驱动、目录、级别阈值、文件命名 |
| `access` | 登录态、用户组、权限规则、CSRF 令牌、IP 黑白名单（见 [权限控制](./access)） |
| `adminAuth` | 后台演示账号（用户名 + 口令加盐哈希，仅 admin 应用使用） |

## 公共配置

多个应用共用的分组统一放在 `apps/config/common.asp`，避免在每个应用的 `Config.asp` 里重复书写。框架启动时自动加载，作为「默认配置」与「应用配置」之间的中间层：

```js
/* apps/config/common.asp */
CommonConfig = {
    database: {                 /* 各应用共用同一连接 */
        type: "ACCESS",
        provider: "Microsoft.ACE.OLEDB.12.0",
        path: "public/data/fastasp.mdb",
        driver: "MySQL ODBC 8.0 Driver",
        pk: "id"
    },
    captcha: { length: 4, width: 120, height: 40 },
    log: { enabled: true, driver: "file", path: "public/logs" }
};
```

合并规则：

- **分组深度覆盖**：应用配置中的同名分组会与公共配置逐键合并，只写需要差异的键即可，其余继承。例如 `database` 连接参数写在公共配置，各应用只需在 `database.prefix` 覆盖表前缀。
- **可缺省**：`apps/config/common.asp` 不存在时不加载，行为与无公共配置一致（仅默认 + 应用配置）。
- **优先级**：默认配置 < 公共配置 < 应用配置 < 入口 options。

## 应用配置示例

`apps/home/Conf/Config.asp`：

```js
AppConfig = {
    debug: true,
    charset: "utf-8",

    view: {
        layout: null                // 默认关闭布局；传布局名开启，"" / false 关闭
    },

    /* 路由规则建议维护在独立文件 apps/<app>/route.asp（见「路由」文档）；
       此处的 route 段仅作为回落兼容，route.asp 会覆盖本段。 */
    route: {
        controllerKey: "c",
        actionKey: "a",
        groupKey: "g",
        routeMap: {
            "about": "Index/about"
        },
        urlSuffix: "html,htm",
        urlSuffixOut: ".html"
    },

    /* 数据库连接参数（type / provider / path / driver 等）统一放在公共配置
       apps/config/common.asp；此处只写本应用的差异项，如表前缀。 */
    database: {
        prefix: ""                     // 表前缀；留空则无前缀，写 "fa_" 则统一加前缀
    },

    upload: {
        savePath: "public/uploads",
        allowExt: "jpg,png,gif,bmp,webp",
        maxSize: "2Mb",
        maxFileSize: "2Mb",
        charset: "utf-8",
        overwrite: false,
        randomName: true
    },

    cache: {
        path: "public/cache",
        prefix: "fa_home_",
        ttl: 3600
    },

    captcha: {
        length: 4,
        width: 120,
        height: 40
    },

    security: { xss: true, csrf: true },

    log: {
        enabled: true,
        driver: "file",
        path: "public/logs",
        level: "debug",
        dateFormat: "yyyyMMdd",
        fileFormat: "{date}.log"
    }
};
```

## 各应用预置配置

示例工程按应用角色各带一份 `Conf/Config.asp`，只写各应用的差异项；数据库连接、验证码、日志基础项等公共分组统一在 `apps/config/common.asp`，未写出的键继承公共配置与核心默认值：

| 应用 | 定位 | 视图布局 | 缓存前缀 | 关键差异 |
| --- | --- | --- | --- | --- |
| `home` | 前台门户 | 开启 `layout` | `fa_home_` | 图片上传、表单 CSRF 开启、Access 默认关闭、限流默认关闭、日志 `debug`、表无前缀 |
| `admin` | 后台管理 | 开启 `layout` | `fa_admin_` | 短 TTL、上传收紧到图片/文档、Access 开启（配置 groups，`db: ""`）、`adminAuth` 演示账号（口令加盐哈希）、日志 `warn`、表前缀 `fa_` |
| `api` | 接口 JSON | 关闭（`layout: ""`） | `fa_api_` | 纯 JSON、关闭表单 CSRF、令牌可复用、短 TTL 数据缓存、日志 `info`、表前缀 `fa_` |

三份应用配置均只覆盖差异分组（`route / view / upload / cache / session / cookie / security / access` 及 `database.prefix`、`log.level`），公共分组由 `apps/config/common.asp` 统一提供，可直接对照修改。

> **应用配置可覆盖的分组白名单**：`database / view / upload / cache / session / cookie / captcha / security / log / access / throttle / adminAuth`。白名单外的分组键会被忽略（防止应用配置意外覆盖核心行为）；新增自定义分组时需同步维护 `core/Bootstrap.asp` 的 `mergeConfig` 白名单。

## 路由配置项

路由规则按应用写在 `apps/<app>/route.asp`（扁平写法或包在 `route: {}` 内均可）；下表为通用路由键，写法与示例见 [路由 - 路由配置文件](./routing#路由配置文件)。

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `controllerKey` | `c` | 查询参数中的控制器键名 |
| `actionKey` | `a` | 查询参数中的动作键名 |
| `groupKey` | `g` | 查询参数中的分组键名 |
| `routeMap` | `{}` | 静态路由映射 `{ "路径": "控制器/动作" }` |
| `urlSuffix` | `html,htm,shtml,json,xml` | 允许剥离的后缀，逗号分隔 |
| `urlSuffixOut` | `""` | 生成 URL 时追加的后缀，如 `.html` |
| `hideEntry` | `false` | 是否隐藏入口脚本名：`true` 生成 URL 不带 `.asp`，依赖服务器重写分发 |
| `pageMode` | `query` | 分页地址形态：`query`（`?page=2`）/ `path`（`/index/page/2.html`）/ `dash`（`/index-page-2.html`），详见 [路由 - 分页路由](./routing#分页路由) |
| `pageKey` | `page` | 路径分页段名（`path` 模式独立段 / `dash` 模式连接符），仅允许字母数字下划线 |

## 视图配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `layout` | `null` | 默认布局名；`null / "" / false` 均关闭母版 |
| `layoutDir` | `""` | 布局目录预留 |
| `contentName` | `__content` | 布局中子模板内容占位名 |

## 缓存配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `driver` | `file` | 缓存驱动：`file` 文件型（落盘 JSON）/ `memory` 内存型（进程内） |
| `path` | `public/cache` | 文件型缓存目录 |
| `prefix` | `fa_` | 缓存文件前缀 |
| `ttl` | `3600` | 默认有效期（秒） |

```js
cache: { driver: "file", path: "public/cache", prefix: "fa_", ttl: 3600 }
```

内存型适合限流计数、短时接口缓存；文件型适合模型查询、页面片段等可跨请求复用的数据。

## 日志配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `enabled` | `true` | 日志总开关；`false` 时全部不落盘 |
| `driver` | `file` | 日志驱动：`file` 文件型（当前唯一驱动，预留扩展） |
| `path` | `public/logs` | 日志目录（相对站点根） |
| `level` | `debug` | 写入阈值：`debug < info < warn < error`，低于阈值的级别不记录 |
| `dateFormat` | `yyyyMMdd` | 文件名中的日期格式 |
| `fileFormat` | `{date}.log` | 文件名占位 `{date}`；可按通道拆分，如 `{date}.error.log` |

```js
log: {
    enabled: true,
    driver: "file",
    path: "public/logs",
    level: "warn",              // 上线只记告警及以上
    dateFormat: "yyyyMMdd",
    fileFormat: "{date}.log"
}
```

级别从低到高为 `debug` → `info` → `warn` → `error`；配置 `level: "warn"` 时只写 `warn`、`error` 两类。日志目录需给 IIS 写入权限，写日志失败不会中断业务。

## 验证码配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `length` | `4` | 字符位数 |
| `width` / `height` | `120 / 40` | 图片尺寸 |
| `charset` | `ABC...23456789` | 可选字符集 |
| `sessionKey` | `FastAspCaptcha` | 存码 Session 键 |
| `expire` | `600` | 有效期（秒）：Session 中存 `{code, at}`，超期后 `Captcha.check()` 返回 false；`0` 不判过期 |

## 应用扁平项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `debug` | `false` | 调试模式：错误页显示位置与详情，上线前关闭 |
| `charset` | `utf-8` | 响应编码 |
| `app` / `defaultApp` | `home` | 默认应用名 |
| `defaultController` | `Index` | 默认控制器 |
| `defaultAction` | `index` | 默认动作 |
| `multiApp` | `true` | 是否开启单入口多应用识别 |
| `appPrefix` | `true` | 生成 URL 时是否带上应用段 |
| `appDir` | `apps` | 应用目录 |
| `viewDir` | `Views` | 视图目录 |
| `baseUrl` | `""` | URL 生成前缀，子目录部署填 `"/subdir"`，根站留空 |
| `fixedApp` | `false` | 入口固定绑定应用（`run({app})` 自动置位），生成 URL 不重复应用段 |
| `hideEntry` | `false` | 生成 URL 隐藏入口脚本名，依赖服务器重写分发 |

## 数据库配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `type` | `ACCESS` | `ACCESS / MSSQL / MYSQL / OTHER` |
| `provider` | `Microsoft.ACE.OLEDB.12.0` | ACCESS 提供程序（64 位推荐 ACE 12.0；32 位可用 Jet 4.0） |
| `path` | `public/data/fastasp.mdb` | ACCESS 数据库文件路径 |
| `server` / `name` / `user` / `password` | `""` | MSSQL / MYSQL 连接参数 |
| `connstr` | `""` | `OTHER` 类型自定义连接串 |
| `driver` | `MySQL ODBC 8.0 Driver` | MYSQL ODBC 驱动名 |
| `prefix` | `""` | 表前缀 |
| `pk` | `id` | 主键名 |

详见 [数据库](./database)。

## 上传配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `savePath` | `public/uploads` | 保存目录（自动创建） |
| `allowExt` | `jpg,png,gif,bmp,webp` | 允许扩展名，逗号分隔；`*` 不限（默认已收紧为图片集，需要更多类型请在应用配置显式放开） |
| `maxSize` | `-1` | 上传总大小限制，字节或 `"2Mb"` |
| `maxFileSize` | `-1` | 单文件大小限制 |
| `charset` | `utf-8` | 表单文本解码字符集 |
| `overwrite` | `false` | 是否覆盖同名文件 |
| `randomName` | `true` | 是否随机命名 |

## 安全与其他分组

| 分组 | 键 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `security` | `xss` | `true` | 控制 `req.clean()` 是否做 `xssClean`（`false` 时原样返回）；框架不自动清洗全部入参，反射型 XSS 防线是视图 `e()` 转义 |
| `security` | `csrf` | `true` | 写操作（POST/PUT/PATCH/DELETE）CSRF 中间件开关；失败返回 403 JSON |
| `security` | `trustedProxies` | `[]` | 可信代理 IP 名单（精确 / 通配 / CIDR）；命中才信任 `X-Forwarded-For` 等转发头，见 [Request.ip()](./request#ip-与可信代理) |
| `cookie` | `path / domain / secure / httponly / samesite` | `{}` | Cookie 默认选项：`FA_Cookie` / `writeCookie` 未显式传这些键时取此分组（如 admin 配 `cookie.path: "/admin"` 生效）；显式传参优先；默认 `HttpOnly + SameSite=Lax`，HTTPS 自动 `Secure` |

## 限流 throttle 分组

固定窗口限流，基于缓存计数（`FastThrottle`），启用后由框架中间件自动执行，超限返回 **429 JSON**：

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `enabled` | `false` | 限流总开关 |
| `globalMax` | `120` | 全站每窗口最大请求数（所有请求合计） |
| `window` | `60` | 窗口长度（秒） |
| `ipMax` | `600` | 单 IP 每窗口最大请求数 |

```js
throttle: { enabled: true, globalMax: 120, window: 60, ipMax: 600 }
```

执行顺序：全局限流 → Access IP 黑白名单 → 写操作 CSRF → 按 IP 限流 → 控制器动作。登录、提交等敏感接口还可在控制器内用 `FastThrottle.check(key, max, windowSec)` 做更细粒度限流（见 [控制器](./controller#限流throttle)）。

> 示例工程默认关闭限流（`enabled: false`）；公网部署建议开启，并按业务调整阈值。计数存缓存，多机部署时各机器独立计数。

## 后台演示账号 adminAuth

仅 admin 应用使用的内置演示账号配置，口令以**加盐哈希**存储（`Hash.password_hash` 产出），登录时 `Hash.password_verify` 恒定时间比对：

```js
/* apps/admin/Conf/Config.asp */
adminAuth: {
    user: "admin",
    passHash: "$fa$<盐>$<摘要>"    // 由 Hash.password_hash("口令") 生成
}
```

> 演示账号为 `admin / 123456`，仅供本地体验；生产环境务必改为用户模型 + 哈希校验，并更换口令。登录成功后框架会 `Security.resetToken()` 重置 CSRF 令牌，防会话固定。

## Session 配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `driver` | `native` | 会话驱动：`native` 经典 ASP 内建 Session（内存型）/ `file` 文件型 |
| `path` | `public/session` | 文件型会话落盘目录 |
| `prefix` | `""` | 会话文件名前缀 |
| `cookie` | `FA_SID` | 文件型保存会话 ID 的 Cookie 名 |
| `expire` | `1440` | 文件型会话有效期（分钟） |

```js
session: { driver: "file", path: "public/session", prefix: "", cookie: "FA_SID", expire: 1440 }
```

文件型按 SID Cookie 定位会话文件（JSON：`{ expire, data }`），跨请求保持；过期文件在下次读取时清理。SID 仅接受 8–64 位字母数字（防路径穿越），Cookie 经 `F.writeCookie` 写入（HttpOnly + SameSite=Lax）。选择 `file` 驱动时，会话目录不应被 Web 直接执行脚本；条件允许时建议放到网站根目录之外。

```js
FA_Session("uid", 12);        // 写
FA_Session("uid");            // 读
FA_Session("uid", null);      // 删
FA_Session.keys();            // 列出当前会话袋全部键
```

> `native` 驱动使用经典 ASP 内建 Session，IIS 下发的 `ASPSESSIONID` Cookie 不带 HttpOnly / SameSite（宿主限制）；对 Cookie 安全属性有要求或多机部署时，建议切换 `driver: "file"`。

## 权限 access 分组

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `enabled` | `false` | 是否装配 Access 权限组件 |
| `session` | `FastAspUser` | 登录用户存放的会话键 |
| `uid` / `group` | `uid` / `group` | 用户对象中的主键、用户组字段名 |
| `guest` / `superAdmin` | `guest` / `admin` | 未登录组、超级组名 |
| `db` | `""` | 用户组表名（拼表前缀）；配了则按组名查库取 `rights`，查不到回落 `groups` |
| `groups` | `{}` | 组名 → 权限列表（`*` 全放行，`post.*` 前缀通配）；数据库查不到时回落 |
| `loginUrl` / `denyUrl` | `""` | 未登录 / 无权限页面跳转地址 |
| `token` | `false` | 是否启用按动作隔离的 CSRF 令牌 |
| `tokenKey` | `_token` | 令牌表单字段名 |
| `tokenTtl` | `7200` | 令牌有效期（秒） |
| `tokenOnce` | `true` | 令牌是否一次性消费 |
| `ipAllow` / `ipDeny` | `[]` | IP 白名单 / 黑名单（精确 / 通配 / CIDR） |

完整用法见 [权限控制 Access](./access)。

## 扁平兼容键

旧版扁平键仍可识别，并自动归入对应分组：

| 旧键 | 归入分组 |
| --- | --- |
| `db` | `database` |
| `layout` | `view.layout` |
| `debug` / `charset` / `app` / `multiApp` / `appPrefix` / `appDir` / `viewDir` | 应用扁平项 |
| `upload` / `security` | 同名分组 |

## 代码中读写配置

全局 `Config`（控制器内 `this.config` 等价）支持点号分组、整段深度合并与批量写入：

```js
/* 读取 */
Config();                       // 全量配置
Config("database");            // 整段
Config("database.type");       // 单项

/* 写标量 */
Config("debug", false);
Config("database.port", 3307);

/* 整段对象深度合并（只覆盖写出的键，其余继承） */
Config("database", { port: 3307, name: "demo" });

/* 批量写入（对象，键可带点号） */
Config({ "debug": false, "cache.ttl": 1800 });

this.config("cache.ttl", 1800);   // 控制器内等价写法
```

> 对象值按深度合并，不会整体替换整段；数组值直接覆盖。写入只影响当前请求内存，不落文件。

## 入口选项

```js
FastAsp.run({ app: "home", entry: "index", database: { type: "OTHER", connstr: "..." } });
```
