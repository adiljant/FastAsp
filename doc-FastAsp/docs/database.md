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

数据库连接参数（`type` / `provider` / `path` / `driver` 等）通常各应用一致，统一放在公共配置 `apps/config/common.asp` 的 `database` 分组；各应用如需差异（如表前缀），在 `apps/<app>/Conf/Config.asp` 的 `database` 分组覆盖即可：

```js
/* apps/config/common.asp —— 公共连接参数 */
CommonConfig = {
    database: {
        type: "ACCESS",                 // ACCESS | SQLITE | MSSQL | MYSQL | OTHER
        provider: "Microsoft.ACE.OLEDB.12.0",
        path: "public/data/fastasp.mdb",
        server: "", name: "", user: "", password: "", connstr: "",
        driver: "MySQL ODBC 8.0 Driver",
        pk: "id"                        // 主键名
    }
};

/* apps/<app>/Conf/Config.asp —— 只写差异（如下表前缀） */
AppConfig = {
    database: {
        prefix: "fa_"                   // 表前缀；不写则继承公共配置（默认空 = 无前缀）
    }
};
```

### ACCESS

```js
database: {
    type: "ACCESS",
    provider: "Microsoft.ACE.OLEDB.12.0",   // 64 位推荐 ACE 12.0；32 位系统可改用 Microsoft.Jet.OLEDB.4.0
    path: "public/data/fastasp.mdb"
}
```

### SQLITE

```js
database: {
    type: "SQLITE",
    path: "public/data/app.db"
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

> 真机 IIS 经原生 ADO / ODBC 驱动连接 MySQL；跨平台参考引擎 ASPPY 的本地 fork 另附 pymysql 原生适配器（无需安装 ODBC 驱动），二者方言行为一致。

### 自定义连接串

```js
database: { type: "OTHER", connstr: "Provider=...;Data Source=..." }
```

## 方言适配

| 数据库 | 标识符包裹 | 条数限制 |
| --- | --- | --- |
| ACCESS / MSSQL | 方括号 `[field]` | `TOP n` |
| MYSQL | 反引号 `` `field` `` | `LIMIT offset, n` |
| SQLITE | 双引号 `"field"` | `LIMIT offset, n` |
| OTHER | 自定义连接串 | 由驱动决定 |

> **Access 分页实现**：Jet/ACE SQL 不支持 `LIMIT ... OFFSET ...`，构造器按主键 `NOT IN` 跳过前 offset 行：
> ```sql
> SELECT TOP size * FROM 表 WHERE 条件 AND id NOT IN (
>     SELECT TOP offset id FROM 表 WHERE 条件 ORDER BY 原序
> ) ORDER BY 原序
> ```
> 第 1 页（offset=0）为 `SELECT TOP size ... ORDER BY 原序`；未显式 `order()` 时用主键兜底。offset 大于总行数时子查询返回全部主键，外层自然为空页（不会重复末页行）。带 `GROUP BY / HAVING` 或表别名时无法套用该形式，退化为三层嵌套 TOP，且此时**必须显式 `order()`**。超大偏移量时子查询成本升高，大数据量建议键集分页（`WHERE id > 上一页末位`）。
>
> **自增 ID**：SQLITE 取 `last_insert_rowid()`，MYSQL 取 `LAST_INSERT_ID()`，MSSQL 取 `SCOPE_IDENTITY()`，其他库取 `@@IDENTITY`。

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
- 字符串值由构造器自动转义（无参数化查询）；`whereRaw/order/group/having/join` 只用于受信片段，禁止拼接用户输入；
- 表名、字段名自动包裹，避免关键字冲突；
- 复杂联表 / 子查询可在模型方法内手写 SQL 并走 `db.query`。
