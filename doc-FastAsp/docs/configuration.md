---
sidebar_position: 3
slug: /configuration
---

# 配置

配置分三级：`core/Bootstrap.asp` 内的**默认配置**，被 `apps/<app>/Conf/Config.asp` 的**应用配置**覆盖；入口 `FastAsp.run(options)` 还可传入临时选项。配置按 ThinkPHP 风格分组，同时保留常用扁平键兼容旧写法。

## 配置分组一览

| 分组 | 说明 |
| --- | --- |
| `database` | 数据库连接、驱动、表前缀、主键（见 [数据库](./database)） |
| `route` | 路由键名、静态映射、URL 后缀 |
| `view` | 布局、布局目录、内容占位名 |
| `upload` | 上传保存目录、扩展名、大小限制、命名策略 |
| `cache` | 文件缓存目录、前缀、默认有效期 |
| `session` | Session 配置（预留前缀） |
| `cookie` | Cookie 配置 |
| `captcha` | 验证码位数、尺寸、字符集、Session 键 |
| `security` | XSS、CSRF 开关 |
| `access` | 登录态、用户组、权限规则、CSRF 令牌、IP 黑白名单（见 [权限控制](./access)） |

## 应用配置示例

`apps/home/Conf/Config.asp`：

```js
AppConfig = {
    debug: true,
    charset: "utf-8",

    view: {
        layout: null                // 默认关闭布局；传布局名开启，"" / false 关闭
    },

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

    database: {
        type: "ACCESS",
        provider: "Microsoft.Jet.OLEDB.4.0",
        path: "public/data/app.mdb"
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

    security: { xss: true, csrf: true }
};
```

## 各应用预置配置

示例工程按应用角色各带一份 `Conf/Config.asp`，未写出的键继承核心默认值：

| 应用 | 定位 | 视图布局 | 缓存前缀 | 关键差异 |
| --- | --- | --- | --- | --- |
| `home` | 前台门户 | 开启 `layout` | `fa_home_` | 图片上传、表单 CSRF 开启、Access 默认关闭 |
| `admin` | 后台管理 | 开启 `layout` | `fa_admin_` | 短 TTL、上传收紧到图片/文档、令牌与内网 IP 白名单预留、Access 按需打开 |
| `api` | 接口 JSON | 关闭（`layout: ""`） | `fa_api_` | 纯 JSON、关闭表单 CSRF、令牌可复用、短 TTL 数据缓存 |

三份配置均覆盖 `route / database / view / upload / cache / session / cookie / captcha / security / access` 全分组，可直接对照修改。

## 路由配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `controllerKey` | `c` | 查询参数中的控制器键名 |
| `actionKey` | `a` | 查询参数中的动作键名 |
| `groupKey` | `g` | 查询参数中的分组键名 |
| `routeMap` | `{}` | 静态路由映射 `{ "路径": "控制器/动作" }` |
| `urlSuffix` | `html,htm,shtml,json,xml` | 允许剥离的后缀，逗号分隔 |
| `urlSuffixOut` | `""` | 生成 URL 时追加的后缀，如 `.html` |

## 视图配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `layout` | `null` | 默认布局名；`null / "" / false` 均关闭母版 |
| `layoutDir` | `""` | 布局目录预留 |
| `contentName` | `__content` | 布局中子模板内容占位名 |

## 缓存配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `path` | `public/cache` | 缓存目录 |
| `prefix` | `fa_` | 缓存文件前缀 |
| `ttl` | `3600` | 默认有效期（秒） |

## 验证码配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `length` | `4` | 字符位数 |
| `width` / `height` | `120 / 40` | 图片尺寸 |
| `charset` | `ABC...23456789` | 可选字符集 |
| `sessionKey` | `FastAspCaptcha` | 存码 Session 键 |
| `expire` | `600` | 预留有效期（秒） |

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

## 数据库配置项

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `type` | `ACCESS` | `ACCESS / MSSQL / MYSQL / OTHER` |
| `provider` | `Microsoft.Jet.OLEDB.4.0` | ACCESS 提供程序（64 位可用 ACE 12.0） |
| `path` | `public/data/app.mdb` | ACCESS 数据库文件路径 |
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
| `allowExt` | `*` | 允许扩展名，逗号分隔；`*` 不限 |
| `maxSize` | `-1` | 上传总大小限制，字节或 `"2Mb"` |
| `maxFileSize` | `-1` | 单文件大小限制 |
| `charset` | `utf-8` | 表单文本解码字符集 |
| `overwrite` | `false` | 是否覆盖同名文件 |
| `randomName` | `true` | 是否随机命名 |

## 安全与其他分组

| 分组 | 键 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `security` | `xss` | `true` | XSS 清洗开关 |
| `security` | `csrf` | `true` | CSRF 校验开关 |
| `session` | `prefix` | `""` | Session 键前缀（预留） |
| `cookie` | — | `{}` | Cookie 默认选项预留 |

## 权限 access 分组

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `enabled` | `false` | 是否装配 Access 权限组件 |
| `session` | `FastAspUser` | 登录用户存放的会话键 |
| `uid` / `group` | `uid` / `group` | 用户对象中的主键、用户组字段名 |
| `guest` / `super` | `guest` / `admin` | 未登录组、超级组名 |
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
