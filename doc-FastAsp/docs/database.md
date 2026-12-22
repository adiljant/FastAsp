---
sidebar_position: 8
slug: /database
---

# 数据库

## 连接分层

| 层 | 对象 | 职责 |
| --- | --- | --- |
| 数据库连接 | `FastDb` | ADO 连接、记录集转数组、驱动方言适配、自增 ID |
| 查询构造器 | `FastQuery` | ThinkPHP 风格链式 SQL 组装与执行（见 [模型](./model)） |
| 模型基类 | `FastModel` | 表绑定、链式方法委托、活动记录 `save` |

框架在引导阶段按 `database` 配置自动建立连接，实例挂在 `FastAsp.db`；连接失败时 `db` 为 `null`，模型方法需先判空。

## 数据库配置

配置位于应用 `Conf/Config.asp` 的 `database` 分组：

```js
AppConfig = {
    database: {
        type: "ACCESS",                 // ACCESS | MSSQL | MYSQL | OTHER
        provider: "Microsoft.Jet.OLEDB.4.0",
        path: "public/data/app.mdb",
        server: "", name: "", user: "", password: "", connstr: "",
        driver: "MySQL ODBC 8.0 Driver",
        prefix: "",                     // 表前缀
        pk: "id"                        // 主键名
    }
};
```

### ACCESS

```js
database: {
    type: "ACCESS",
    provider: "Microsoft.Jet.OLEDB.4.0",   // 64 位可用 Microsoft.ACE.OLEDB.12.0
    path: "public/data/app.mdb"
}
```

### MSSQL

```js
database: {
    type: "MSSQL",
    server: ".",
    name: "库名",
    user: "sa",
    password: "密码"
}
```

### MYSQL

```js
database: {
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
database: { type: "OTHER", connstr: "Provider=...;Data Source=..." }
```

## 方言适配

| 数据库 | 标识符包裹 | 条数限制 |
| --- | --- | --- |
| ACCESS / MSSQL | 方括号 `[field]` | `TOP n` |
| MYSQL | 反引号 `` `field` `` | `LIMIT offset, n` |
| OTHER | 自定义连接串 | 由驱动决定 |

## FastDb 低层方法

| 方法 | 说明 |
| --- | --- |
| `query(sql)` | 执行查询，返回 Recordset |
| `execute(sql)` | 执行增删改 |
| `all(rs)` / `one(rs)` | 记录集转数组 / 取首条 |
| `escape(v)` | SQL 安全转义（剥离注释片段） |
| `q(name)` | 按数据库类型包裹标识符 |
| `lastInsertId()` | 取最后自增 ID（MYSQL `LAST_INSERT_ID` / MSSQL `SCOPE_IDENTITY` / 其他 `@@IDENTITY`） |
| `close()` | 关闭连接 |

## 安全约定

- 主键 / 数值条件用 `Security.intSafe()` 转换；
- 字符串值由构造器自动转义；`whereRaw` 只用于受信片段；
- 表名、字段名自动包裹，避免关键字冲突；
- 复杂联表 / 子查询可在模型方法内手写 SQL 并走 `db.query`。
