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

全局 `Log` 按天写入 `public/logs/yyyyMMdd.log`，写日志失败不会中断业务：

```js
Log.info("用户登录：" + name);
Log.warn("参数缺失：" + field);
Log.error("DB 连接失败: " + ex.description);
Log.debug("调试信息：" + Json.stringify(data));
```

| 方法 | 级别 |
| --- | --- |
| `Log.info(msg)` | INFO |
| `Log.warn(msg)` | WARN |
| `Log.error(msg)` | ERROR |
| `Log.debug(msg)` | DEBUG |

日志行格式：`[yyyy-MM-dd HH:mm:ss] [级别] 消息`。

## 错误页与配置

- `debug: true`：错误页显示详细位置与错误号；上线前关闭；
- 日志目录 `public/logs/` 需给 IIS 写入权限；
- 数据库连接失败会写入 `Log.error`，同时 `FastAsp.db` 置空。
