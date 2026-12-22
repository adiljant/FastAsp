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

## 应用配置示例

`apps/home/Conf/Config.asp`：

```js
AppConfig = {
    debug: true,
    charset: "utf-8",

    view: {
        layout: "layout"            // 默认布局；空字符串关闭母版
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
| `layout` | `layout` | 默认布局名；空字符串关闭母版 |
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

## 扁平兼容键

旧版扁平键仍可识别，并自动归入对应分组：

| 旧键 | 归入分组 |
| --- | --- |
| `db` | `database` |
| `layout` | `view.layout` |
| `debug` / `charset` / `app` / `multiApp` / `appPrefix` / `appDir` / `viewDir` | 应用扁平项 |
| `upload` / `security` | 同名分组 |

## 代码中读取配置

全局 `Config` 助手支持点号分组：

```js
Config("database.type");        // 读取
Config("debug", false);         // 写入
this.config("cache.ttl");       // 控制器内等价写法
```

## 入口选项

```js
FastAsp.run({ app: "home", entry: "index", database: { type: "OTHER", connstr: "..." } });
```
