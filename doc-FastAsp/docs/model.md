---
sidebar_position: 10
slug: /model
---

# 数据库与模型

## 分层结构

| 层 | 对象 | 职责 |
| --- | --- | --- |
| 数据库连接 | `FastDb` | ADO 连接、记录集转数组、驱动适配、自增 ID |
| 查询构造器 | `FastQuery` | ThinkPHP 风格链式 SQL 组装与执行 |
| 模型基类 | `FastModel` | 表绑定、链式方法委托、活动记录 `save` |

框架在 Bootstrap 中按配置自动建立连接，实例挂在 `FastAsp.db`。

## 定义模型

模型位于 `apps/<app>/Models/`，框架自动加载并注册到 `FastAsp.models`：

```js
function UserModel() {
    FastModel.call(this);
    this.db = FastAsp.db;
    this.table = "users";
    this.pk = "id";
}
UserModel.prototype = new FastModel();
UserModel.prototype.constructor = UserModel;

FastAsp.models.User = UserModel;
```

### 控制器中获取模型

```js
// 方式一：模型工厂（推荐）
var user = this.model("User");

// 方式二：直接取注册表
var user = FastAsp.models.User ? new FastAsp.models.User() : null;
```

:::note
未配置数据库或连接失败时 `FastAsp.db` 为 `null`，模型方法需先判空，避免空引用。
:::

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
| `whereRaw(sql)` | 原始 WHERE 片段（受信字符串，不转义） |
| `order(expr)` | 排序，如 `"id DESC, name ASC"` |
| `group(expr)` | GROUP BY |
| `having(expr)` | HAVING |
| `join(table, on, type)` | 联表，如 `join("role r", "r.id=user.role_id", "LEFT")` |
| `alias(a)` | 表别名 |
| `limit(n)` / `limit(offset, n)` | 限制条数 / 偏移条数 |
| `page(page, listRows)` | 分页，内部换算 offset 与条数 |
| `select()` | 取列表数组 |
| `find(id?)` | 取单条；传 id 按主键查 |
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

支持操作符：`= <> != > >= < <= LIKE IN NOT IN`。字符串值自动转义，数值 / 布尔按原样拼接。

## 写入操作

| 方法 | 说明 |
| --- | --- |
| `insert(data)` | 新增 |
| `insertGetId(data)` | 新增并返回自增 ID |
| `update(data)` | 按当前条件更新 |
| `update(data, where)` | 兼容旧版：指定原始 where |
| `delete()` | 按当前条件删除 |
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

## 分页

```js
var page = this.req.int("page", 1);
var list = this.model("User")
    .where("status", "=", 1)
    .order("id DESC")
    .page(page, 10)
    .select();

var total = this.model("User").where("status", "=", 1).count();
var pager = this.paginate(total, 10);   // 控制器分页助手
this.assign("list", list);
this.assign("pager", pager.render());
```

分页助手详见 [控制器](./controller) 的 `paginate()` 方法。

## FastDb 底层方法

| 方法 | 说明 |
| --- | --- |
| `query(sql)` | 执行查询，返回 Recordset |
| `execute(sql)` | 执行增删改 |
| `all(rs)` / `one(rs)` | 记录集转数组 / 取首条 |
| `escape(v)` | SQL 安全转义 |
| `q(name)` | 按数据库类型包裹标识符（`[]` 或反引号） |
| `lastInsertId()` | 取最后自增 ID |
| `close()` | 关闭连接 |

## 支持的数据库

| 类型 | 说明 |
| --- | --- |
| `ACCESS` | Jet / ACE OLEDB，配置 `path` |
| `MSSQL` | SQLOLEDB，配置 `server / name / user / password` |
| `MYSQL` | ODBC 驱动，配置 `driver / server / name / user / password` |
| `OTHER` | 自定义连接串 `connstr` |

方言适配：ACCESS / MSSQL 用 `TOP n` 与方括号，MYSQL 用 `LIMIT` 与反引号。

## 安全约定

- 主键 / 数值条件用 `Security.intSafe()` 转换；
- 字符串值由构造器自动转义；`whereRaw` 只用于受信片段；
- 表名、字段名自动包裹，避免关键字冲突；
- 复杂联表 / 子查询可在模型方法内手写 SQL 并走 `db.query`。
