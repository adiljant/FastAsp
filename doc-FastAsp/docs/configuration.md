---
sidebar_position: 4
slug: /configuration
---

# 配置

配置分两级：`core/Bootstrap.asp` 内的**默认配置**，被 `apps/<app>/Conf/Config.asp` 的**应用配置**覆盖；入口 `FastAsp.run(options)` 还可传入临时选项。

## 配置项一览

| 键 | 默认值 | 说明 |
| --- | --- | --- |
| `debug` | `false` | 调试模式：错误页显示详细信息 |
| `charset` | `utf-8` | 响应编码 |
| `app` | `home` | 当前应用名 |
| `entry` | `index` | 入口标识 |
| `entryScript` | 自动探测 | 当前入口脚本名（自动取 `SCRIPT_NAME`  basename） |
| `baseUrl` | `/` | URL 生成前缀 |
| `multiApp` | `true` | 是否从路径首段识别应用 |
| `appDir` | `apps` | 应用目录 |
| `viewDir` | `Views` | 视图目录 |
| `layout` | `layout` | 默认母版名；空字符串表示不使用母版 |
| `defaultController` | `Index` | 默认控制器 |
| `defaultAction` | `index` | 默认动作 |
| `defaultApp` | `home` | 默认应用（路径未带应用段时） |
| `appPrefix` | `true` | 生成 URL 时是否带上应用段 |
| `routeMap` | `{}` | 静态路由映射 `{ "路径": "控制器/动作" }` |
| `controllerKey` | `c` | 查询参数中的控制器键名 |
| `actionKey` | `a` | 查询参数中的动作键名 |
| `groupKey` | `g` | 查询参数中的分组键名 |

## 应用配置示例

`apps/home/Conf/Config.asp`：

```js
AppConfig = {
    debug: true,
    charset: "utf-8",
    layout: "layout",

    /* 静态路由映射 */
    routeMap: {
        "about": "Index/about"
    },

    db: {
        type: "ACCESS",                 // ACCESS | MSSQL | MYSQL | OTHER
        provider: "Microsoft.Jet.OLEDB.4.0",
        path: "public/data/app.mdb",
        server: "", name: "", user: "", password: "", connstr: ""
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

    security: { xss: true, csrf: true }
};
```

## 数据库配置

### ACCESS

```js
db: {
    type: "ACCESS",
    provider: "Microsoft.Jet.OLEDB.4.0",   // 64 位可用 Microsoft.ACE.OLEDB.12.0
    path: "public/data/app.mdb"
}
```

### MSSQL

```js
db: {
    type: "MSSQL",
    server: ".",
    name: "库名",
    user: "sa",
    password: "密码"
}
```

### MYSQL

```js
db: {
    type: "MYSQL",
    driver: "MySQL ODBC 8.0 Driver",
    server: "127.0.0.1",
    name: "库名",
    user: "root",
    password: "密码"
}
```

### 自定义连接串

```js
db: { type: "OTHER", connstr: "Provider=...;Data Source=..." }
```

## 上传默认策略

| 键 | 说明 |
| --- | --- |
| `savePath` | 保存目录（相对应用根目录） |
| `allowExt` | 允许扩展名，逗号分隔；`*` 表示不限 |
| `maxSize` | 上传总大小限制，字节或 `"2Mb"` / `"512kb"` |
| `maxFileSize` | 单文件大小限制 |
| `charset` | 表单文本解码字符集 |
| `overwrite` | 是否覆盖同名文件 |
| `randomName` | 是否随机命名（时间戳 + 随机数） |

## 入口选项

```js
FastAsp.run({ app: "home", entry: "index", db: { type: "OTHER", connstr: "..." } });
```
