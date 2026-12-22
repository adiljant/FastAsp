---
sidebar_position: 10
slug: /error-log
---

# 错误和日志

## 异常处理

`FastError` 统一接管控制器动作抛出的异常：

- **Ajax / JSON 请求**：返回 JSON `{ code: 0, msg, data: null }`；
- **普通请求**：输出友好错误页；`debug: true` 时展示错误位置、错误号与详情。

```js
try {
    action.apply(ctrl, route.args);
} catch (ex) {
    FastError.report(ex, "控制器 " + route.controller + " / " + route.action);
}
```

## 404 处理

控制器找不到动作或模板时调用：

```js
if (!item) { FastError.notFound(); return; }
```

Ajax 请求返回 404 JSON，否则输出 404 提示页。

## 日志助手

全局 `Log` 按天写入 `public/logs/yyyyMMdd.log`，目录、级别阈值与文件命名由 `log` 分组配置（见 [配置 · 日志配置项](./configuration#日志配置项)），写日志失败不会中断业务：

```js
Log.info("用户登录：" + name);
Log.warn("参数缺失：" + field);
Log.error("DB 连接失败: " + ex.description);
Log.debug("调试信息：" + Json.stringify(data));
Log.log("error", "也可直接传级别"); // 通用写法：debug / info / warn / error
```

| 方法 | 级别 |
| --- | --- |
| `Log.debug(msg)` | DEBUG |
| `Log.info(msg)` | INFO |
| `Log.warn(msg)` | WARN |
| `Log.error(msg)` | ERROR |
| `Log.log(level, msg)` | 通用级别 |

日志行格式：`[yyyy-MM-dd HH:mm:ss] [级别] 消息`。配置 `level` 为阈值后，低于阈值的级别不会落盘，例如 `level: "warn"` 只写 WARN、ERROR。

## 异常自动入日志

`FastError.report()` 捕获到控制器异常时，除了返回错误页 / JSON，还会自动把「位置、错误描述、错误号」写入 `Log.error`；数据库连接失败同样会记一条 `Log.error` 并把 `FastAsp.db` 置空。

## 错误页与配置

- `debug: true`：错误页显示详细位置与错误号；上线前关闭；
- 日志目录 `public/logs/` 需给 IIS 写入权限；
- `log.enabled: false` 可整体关闭落盘；`log.level` 控制记录级别；`log.fileFormat` 可按通道拆分文件（如 `{date}.error.log`）。
