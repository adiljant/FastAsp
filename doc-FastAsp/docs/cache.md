---
sidebar_position: 13
slug: /cache
---

# 缓存

FastAsp 内置双驱动缓存：**file 文件型**（默认，落盘到 `public/cache/`，跨请求复用）与 **memory 内存型**（当前进程内键值，适合限流计数、短时接口缓存），支持 TTL（秒），供模型查询与控制器复用。

## 缓存配置

`cache` 分组：

```js
AppConfig = {
    cache: {
        driver: "file",         // file 文件型（默认）/ memory 内存型
        path: "public/cache",   // 文件型缓存目录
        prefix: "fa_",          // 缓存文件前缀
        ttl: 3600               // 默认有效期（秒）
    }
};
```

> 限流器 `FastThrottle` 的计数也走缓存；多机部署时文件型缓存不共享，限流 / 会话建议按机器独立评估。

## Cache API

全局 `Cache` 对象：

| 方法 | 说明 |
| --- | --- |
| `set(key, data, ttl)` | 写入缓存；`ttl` 省略用默认值，`0` 表示不过期 |
| `get(key, def)` | 读取缓存；不存在或过期返回 `def` |
| `has(key)` | 是否存在有效缓存 |
| `del(key)` | 删除指定缓存 |
| `clear()` | 清空缓存目录下全部缓存文件 |

```js
Cache.set("home:banners", banners, 600);
var banners = Cache.get("home:banners", []);
if (!Cache.has("home:banners")) { /* 重建 */ }
Cache.del("home:banners");
Cache.clear();
```

## 模型缓存

查询构造器链式调用 `cache(ttl)`，按生成的 SQL 为键缓存结果：

```js
var list = this.model("User")
    .where("status", 1)
    .order("id DESC")
    .cache(600)
    .select();
```

支持 `select / find / column / count` 及聚合方法。

## 控制器缓存

控制器提供 `cache(key, value, ttl)` 助手，便于缓存片段数据或动作结果：

```js
index: function () {
    var key = "panel:summary";
    var summary = this.cache(key);
    if (summary === null) {
        summary = this.model("Stat").summary();
        this.cache(key, summary, 1800);
    }
    this.assign("summary", summary);
    this.display("Index/index");
}
```

## 注意事项

- 缓存值支持对象 / 数组 / 字符串 / 数字 / 布尔，经内置 JSON 序列化；
- 写入数据库后缓存不会自动失效，变更后请 `Cache.clear()` 或删除对应键；
- `public/cache/` 需给 IIS 写入权限；目录已随仓库保留 `.gitkeep` 占位。
