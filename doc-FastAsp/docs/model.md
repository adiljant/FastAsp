---
sidebar_position: 10
slug: /model
---

# 数据库与模型

## FastDb 封装

`FastDb` 基于 ADO Connection / Recordset，在 Bootstrap 中按配置自动建立连接，实例挂在 `FastAsp.db`。

| 方法 | 说明 |
| --- | --- |
| `query(sql)` | 执行查询，返回 Recordset |
| `execute(sql)` | 执行增删改 |
| `all(rs)` | 记录集转为对象数组并关闭 |
| `one(rs)` | 取第一条记录 |
| `escape(v)` | SQL 安全转义 |
| `close()` | 关闭连接 |

```js
var db = FastAsp.db;
var rs = db.query("SELECT * FROM [users] WHERE status=1");
var list = db.all(rs);
```

## 模型基类 FastModel

模型文件位于 `apps/<app>/Models/`，框架自动加载并注册到 `FastAsp.models`。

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

### 基类方法

| 方法 | 说明 |
| --- | --- |
| `find(id)` | 按主键取单条 |
| `select(where, order, limit)` | 列表查询；`where` 可省略 `WHERE` 关键字 |
| `insert(data)` | 新增（对象键值对） |
| `update(data, where)` | 更新 |
| `remove(id)` | 按主键删除 |

```js
var model = FastAsp.models.User;

var user = model.find(3);
var list = model.select("status=1", "id DESC", 20);

model.insert({ name: "editor", email: "e@example.com" });
model.update({ name: "new" }, "id=3");
model.remove(5);
```

## 自定义查询

在模型原型上扩展方法：

```js
UserModel.prototype.findByName = function (name) {
    if (!this.db) return null;
    var sql = "SELECT * FROM [" + this.table + "] WHERE name='" + this.db.escape(name) + "'";
    return this.db.one(this.db.query(sql));
};
```

## 安全约定

- 主键 / 数值条件用 `Security.intSafe()` 转换；
- 字符串值通过 `db.escape()` 转义后拼入 SQL；
- 表名、字段名使用方括号包裹，避免与关键字冲突；
- 框架不提供查询构造器，复杂 SQL 可在模型方法内手写。

## 控制器中使用模型

```js
IndexController = FastController.extend({
    index: function () {
        var model = FastAsp.models.User;
        var list = model ? model.select("", "id DESC", 20) : [];
        this.assign("list", list);
        this.display("User/index");
    }
});
```

:::note
未配置数据库或连接失败时 `FastAsp.db` 为 `null`，模型方法需先判空，避免空引用。
:::
