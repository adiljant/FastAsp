---
sidebar_position: 9
slug: /model
---

# 模型

## 定义模型

模型位于 `apps/<app>/Models/`，框架自动加载并注册到 `FastAsp.models`：

```js
function UserModel() {
    FastModel.call(this);
    this.db = FastAsp.db;
    this.table = "users";
    this.pk = "id";
    this.prefix = "";
}
UserModel.prototype = new FastModel();
UserModel.prototype.constructor = UserModel;

FastAsp.models.User = UserModel;
```

### 控制器中获取模型

```js
// 模型工厂（推荐）
var user = this.model("User");

// 直接取注册表
var user = FastAsp.models.User ? new FastAsp.models.User() : null;
```

数据库连接、驱动方言与配置见 [数据库](./database)。

## 查询构造器链式方法

模型上的链式方法委托给内部查询器，可连续调用：

```js
var rows = this.model("User")
    .field("id, name, email")
    .where("status", "=", 1)
    .where("id", ">", 3)
    .order("id DESC")
    .page(1, 10)
    .select();
```

| 方法 | 说明 |
| --- | --- |
| `field(cols)` | 指定查询字段，如 `"id, name"` |
| `where(...)` | 添加 AND 条件（四种写法见下） |
| `whereOr(...)` | 添加 OR 条件 |
| `whereRaw(sql)` | 原始 WHERE 片段（**受信字符串，不转义、不做参数化**，严禁拼接用户输入） |
| `order(expr)` | 排序，如 `"id DESC, name ASC"`（受信表达式，勿拼接用户输入） |
| `group(expr)` | GROUP BY（受信表达式） |
| `having(expr)` | HAVING |
| `join(table, on, type)` | 联表，如 `join("role r", "r.id=user.role_id", "LEFT")` |
| `alias(a)` | 表别名 |
| `limit(n)` / `limit(offset, n)` | 限制条数 / 偏移条数 |
| `page(page, listRows)` | 分页，内部换算 offset 与条数 |
| `cache(ttl)` | 缓存本次查询结果（秒），见 [缓存](./cache) |
| `select()` | 取列表数组 |
| `find(id?)` | 取单条（自动附加 `limit(1)`）；传 id 按主键查 |
| `column(field)` | 取某一列值数组 |
| `count(field?)` | 计数 |
| `sum(field)` / `avg(field)` / `max(field)` / `min(field)` | 聚合 |

## where 条件写法

```js
// 1. 字段 + 值（=）
.where("status", 1)

// 2. 字段 + 操作符 + 值
.where("id", ">", 3)
.where("name", "LIKE", "%tom%")

// 3. 对象多条件（AND）
.where({ name: "tom", status: 1 })

// 4. 数组条件
.where([["a", "=", 1], ["b", "=", 2]])

// IN / NOT IN
.where("id", "IN", [1, 2, 3])

// NULL 判断
.where("deleted_at", null)            // IS NULL
.where("deleted_at", "<>", null)      // IS NOT NULL

// 原始片段（受信）
.whereRaw("age > 18 AND city='喀什'")
```

支持操作符白名单：`= <> != > >= < <= LIKE NOT LIKE IN NOT IN`（非法操作符将被拒绝）。字符串值按当前驱动方言（`this._type()`）经 `Security.sqlSafe` 自动转义，空 `IN []` / `NOT IN []` 安全回退为 `1=0` / `1=1`，非有限数值按 `NULL` 处理。

> **数字字符串的 quoting 规则**：无前导零的整数字符串（如 `"123"`、`"-7"`、`"0"`）按数值输出，避免 Access 自动编号（COUNTER）列与文本比较报 -3030 类型不匹配；`"01234"` 这类邮编 / 工号保留前导零，按字符串转义输出。

## 写入操作

| 方法 | 说明 |
| --- | --- |
| `insert(data)` | 新增 |
| `insertGetId(data)` | 新增并返回自增 ID |
| `update(data)` | 按当前条件更新 |
| `update(data, where)` | 兼容旧版：支持对象或原始 where（空 `data` 或无 `WHERE` 条件时拒绝执行，防止全表误更新） |
| `delete()` | 按当前条件删除（无 `WHERE` 条件时拒绝执行，防止误删全表） |
| `remove(id)` | 按主键删除单条 |
| `destroy(ids)` | 按主键批量删除（id 或数组） |
| `save(data)` | 活动记录：含主键更新，否则新增 |

```js
var model = this.model("User");

// 新增
var id = model.insertGetId({ name: "editor", email: "e@example.com", status: 1 });

// 更新
model.where("id", "=", id).update({ name: "new editor" });

// 活动记录
model.save({ id: id, name: "rename" });   // 有主键 → 更新
model.save({ name: "guest" });             // 无主键 → 新增，返回 ID

// 删除
model.remove(5);
model.destroy([1, 2, 3]);
```

## 事务

基于 ADO 连接的 `BeginTrans / CommitTrans / RollbackTrans` 包装，模型与 DB 实例均提供事务方法：

| 方法 | 说明 |
| --- | --- |
| `beginTrans()` | 开启事务（已在事务中重复开启不报错） |
| `commit()` | 提交事务 |
| `rollback()` | 回滚事务 |
| `inTransaction()` | 是否处于事务中 |

### 模型层示例：转账

```js
var model = this.model("Account");
model.beginTrans();
try {
    model.where("id", "=", fromId).update({ balance: "-100" });
    model.where("id", "=", toId).update({ balance: "+100" });
    model.commit();
    this.success("转账成功");
} catch (ex) {
    model.rollback();
    this.error("转账失败：" + ex.description);
}
```

### DB 层示例

直接拿框架连接使用：

```js
var db = FastAsp.db;
db.beginTrans();
try {
    db.execute("UPDATE users SET status=1 WHERE id=5");
    db.execute("INSERT INTO logs (...) VALUES (...)");
    db.commit();
} catch (ex) {
    db.rollback();
    throw ex;
}
```

> 事务绑定当前 ADO 连接；请求结束关闭连接时若仍在事务中，会自动回滚未提交部分。ACCESS 事务受驱动支持范围限制，复杂写入建议在 MySQL / MSSQL 上验证。

## 关联关系

关联方法基于已取出的记录行查询，经 `FastAsp.model(注册名)` 解析关联模型：

| 方法 | 说明 |
| --- | --- |
| `belongsTo(name, foreignKey, ownerKey, row)` | 当前记录外键指向关联表主键，返回关联单条记录 |
| `hasMany(name, foreignKey, localKey, row)` | 关联表外键指向当前表主键，返回记录列表 |
| `hasOne(name, foreignKey, localKey, row)` | 同 `hasMany`，只取第一条 |
| `belongsToMany(name, pivotTable, localField, relatedField, row)` | 经中间表关联，返回关联记录列表 |

```js
// Article 属于 User：articles.user_id -> users.id
var article = this.model("Article").find(id);
var author = this.model("Article").belongsTo("User", "user_id", "id", article);

// User 拥有多篇文章：articles.user_id -> users.id
var articles = this.model("User").hasMany("Article", "user_id", "id", user);

// 经中间表 user_role 关联角色
var roles = this.model("User").belongsToMany("Role", "user_role", "user_id", "role_id", user);
```

> 关联模型需先在对应应用 `Models/` 中定义并注册到 `FastAsp.models`。

## 数据集 Collection

模型列表可包装为 `FastCollection`，提供链式集合方法（控制器 `this.collection(list)`）：

```js
var users = this.collection(this.model("User").where("status", 1).select());
var names = users.where("city", "喀什").pluck("name");
var active = users.filter(function (u) { return u.status === 1; });
var total = users.sum("score");
```

| 方法 | 说明 |
| --- | --- |
| `all() / toArray()` | 返回原始数组 |
| `count() / isEmpty() / isNotEmpty()` | 数量与判空 |
| `first() / last() / get(i, def?)` | 取首 / 尾 / 指定项 |
| `push(item) / merge(items)` | 追加 / 合并 |
| `map(fn) / filter(fn?) / each(fn)` | 映射 / 过滤 / 遍历 |
| `column(field, key?) / pluck(field, key?)` | 取一列，可指定键 |
| `where(field, value)` | 按字段等值过滤 |
| `sum / avg / max / min(field?)` | 聚合（不传字段按标量计算） |
| `chunk(size, fn)` | 分块回调，`fn` 返回 `false` 中断 |
| `keys() / values()` | 下标 / 值数组 |

## 模型缓存

链式调用末尾加 `cache(ttl)` 即可缓存查询结果（按 SQL 为键）：

```js
var list = this.model("User")
    .where("status", 1)
    .order("id DESC")
    .page(1, 10)
    .cache(600)          // 缓存 600 秒
    .select();
```

> 写入操作不会自动刷新缓存；数据变更后可调用 `Cache.clear()` 清空。详见 [缓存](./cache)。

## 分页

```js
var page = this.req.int("page", 1);
var list = this.model("User")
    .where("status", "=", 1)
    .order("id DESC")
    .page(page, 10)
    .select();

var total = this.model("User").where("status", "=", 1).count();
var pager = this.paginate(total, 10);
this.assign("list", list);
this.assign("pager", pager.render());
```

`page(page, listRows)` 内部换算 offset：MySQL / SQLite 用 `LIMIT offset, n`；Access / MSSQL 第 1 页用 `TOP n`，带偏移时用主键 `NOT IN (SELECT TOP offset id ... ORDER BY 原序)` 跳过前 offset 行（未显式 `order()` 时以主键兜底；offset 越界返回空页），详见 [数据库 · 方言适配](./database#方言适配)。

分页助手 `paginate()` 详见 [控制器](./controller)；分页地址形态（`?page=2` / `/index/page/2.html` / `/index-page-2.html`）由路由配置 `pageMode` 控制，详见 [路由 - 分页路由](./routing#分页路由)。

> **查询器内部属性说明**：`FastQuery` 内部表名字段为 `_table`，不会遮蔽链式方法 `table(name)`；模型子类定义表名仍使用 `this.table = "users"`。RecordSet 在 `finally` 中强制关闭以防句柄泄漏。
