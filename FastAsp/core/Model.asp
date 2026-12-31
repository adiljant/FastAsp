<%
/* ==========================================================================
 * FastAsp / Model.asp
 * 数据库层：
 *   FastDb    ADO 连接 + 记录集转数组 + 驱动适配
 *   FastQuery ThinkPHP 风格链式查询构造器
 *   FastModel 模型基类（活动记录 + 链式查询委托）
 * 支持 ACCESS / MSSQL / MYSQL / 自定义连接串；参数值统一安全转义
 * ========================================================================== */

/* ------------------------------ FastDb ------------------------------ */

function FastDb(cfg) {
    this.cfg = cfg || {};
    this.conn = null;
    this._trans = false;   /* 是否处于事务中 */
    /* 字段包裹符：ACCESS/MSSQL 用方括号，MYSQL 反引号，SQLITE 双引号 */
    var t = this._type();
    this.quoteChar = (t === "MYSQL") ? "`" : (t === "SQLITE" ? '"' : "[");
    this.connect();
}

FastDb.prototype._type = function () {
    return String(this.cfg.type || "ACCESS").toUpperCase();
};

FastDb.prototype._isMysql = function () { return this._type() === "MYSQL"; };
FastDb.prototype._isSqlite = function () { return this._type() === "SQLITE"; };

FastDb.prototype._connString = function () {
    var c = this.cfg;
    var type = this._type();
    if (type === "OTHER" && c.connstr) return c.connstr;

    if (type === "ACCESS") {
        var provider = c.provider || "Microsoft.ACE.OLEDB.12.0";
        return "Provider=" + provider + ";Data Source=" + F.mapPath(c.path) + ";";
    }
    if (type === "SQLITE") {
        return "Provider=SQLite;Data Source=" + F.mapPath(c.path) + ";";
    }
    if (type === "MSSQL") {
        return "Provider=SQLOLEDB;Server=" + (c.server || ".") +
            ";Database=" + (c.name || "") +
            ";Uid=" + (c.user || "") + ";Pwd=" + (c.password || "") + ";";
    }
    if (type === "MYSQL") {
        var driver = c.driver || "MySQL ODBC 8.0 Driver";
        return "Driver={" + driver + "};Server=" + (c.server || "127.0.0.1") +
            ";Database=" + (c.name || "") +
            ";User=" + (c.user || "") + ";Password=" + (c.password || "") + ";";
    }
    return c.connstr || "";
};

FastDb.prototype.connect = function () {
    this.conn = Server.CreateObject("ADODB.Connection");
    this.conn.Open(this._connString());
    return this.conn;
};

FastDb.prototype.query = function (sql) {
    var rs = Server.CreateObject("ADODB.Recordset");
    rs.Open(sql, this.conn, 1, 1);
    return rs;
};

FastDb.prototype.execute = function (sql) {
    return this.conn.Execute(sql);
};

/* 记录集 -> 普通对象数组 */
FastDb.prototype.all = function (rs) {
    var arr = [];
    if (rs === null) return arr;
    try {
        while (!rs.EOF) {
            var row = {};
            for (var i = 0; i < rs.Fields.Count; i++) {
                var f = rs.Fields(i);
                row[f.Name] = f.Value;
            }
            arr.push(row);
            rs.MoveNext();
        }
    } finally {
        try { rs.Close(); } catch (eClose) { }
    }
    return arr;
};

FastDb.prototype.one = function (rs) {
    var arr = this.all(rs);
    return arr.length ? arr[0] : null;
};

FastDb.prototype.escape = function (v) {
    return Security.sqlSafe(v, this._type());
};

/* 包裹标识符（表名 / 字段名） */
FastDb.prototype.q = function (name) {
    var c = this.quoteChar;
    if (c === "[") return "[" + String(name).replace(/[\[\]]/g, "") + "]";
    if (c === '"') return '"' + String(name).replace(/"/g, "") + '"';
    return "`" + String(name).replace(/`/g, "") + "`";
};

/* 取最后插入自增 ID */
FastDb.prototype.lastInsertId = function () {
    var sql;
    if (this._type() === "MYSQL") sql = "SELECT LAST_INSERT_ID() AS id";
    else if (this._type() === "SQLITE") sql = "SELECT last_insert_rowid() AS id";
    else if (this._type() === "MSSQL") sql = "SELECT SCOPE_IDENTITY() AS id";
    else sql = "SELECT @@IDENTITY AS id";
    var row = this.one(this.query(sql));
    return row && row.id !== null && row.id !== undefined ? Security.intSafe(row.id) : 0;
};

/* ------------------------------ 事务 ------------------------------ */

/* 开启事务（ADO BeginTrans）；已在事务中则重复开启不报错 */
FastDb.prototype.beginTrans = function () {
    try {
        if (this.conn && !this._trans) { this.conn.BeginTrans(); this._trans = true; }
    } catch (e) { Log.error("BeginTrans 失败: " + e.description); }
    return this;
};

/* 提交事务 */
FastDb.prototype.commit = function () {
    try {
        if (this.conn && this._trans) { this.conn.CommitTrans(); this._trans = false; }
    } catch (e) { Log.error("CommitTrans 失败: " + e.description); }
    return this;
};

/* 回滚事务 */
FastDb.prototype.rollback = function () {
    try {
        if (this.conn && this._trans) { this.conn.RollbackTrans(); this._trans = false; }
    } catch (e) { Log.error("RollbackTrans 失败: " + e.description); }
    return this;
};

/* 是否处于事务中 */
FastDb.prototype.inTransaction = function () { return !!this._trans; };

FastDb.prototype.close = function () {
    try { if (this.conn) { if (this._trans) this.conn.RollbackTrans(); this.conn.Close(); } } catch (e) { }
    this.conn = null;
    this._trans = false;
};

/* ----------------------------- FastQuery ----------------------------- */

function FastQuery(db, table, prefix, pk) {
    this.db = db;
    this.prefix = prefix || "";
    this._table = this.prefix + table;
    this.pk = pk || "id";
    this._alias = "";
    this._fields = "*";
    this._where = [];
    this._whereOr = [];
    this._order = "";
    this._group = "";
    this._having = "";
    this._joins = [];
    this._limit = "";
    this._offset = 0;
    this._top = "";
    this._cacheTtl = undefined;
}

/* 标识符包裹 */
FastQuery.prototype._q = function (name) { return this.db.q(name); };

/* 字段 / 表 / 别名 */
FastQuery.prototype.table = function (t) { this._table = this.prefix + t; return this; };
FastQuery.prototype.alias = function (a) { this._alias = a; return this; };
FastQuery.prototype.field = function (cols) { this._fields = cols || "*"; return this; };

/* ---- where 条件 ----
 * where("status=1 AND id>2")            原始条件（受信）
 * where("status", 1)                    status='1'
 * where("id", ">", 5)
 * where({ name: "a", status: 1 })       对象多条件 AND
 * where([["a","=",1],["b","=",2]])      数组条件
 */
FastQuery.prototype.where = function (a, b, c) {
    var frag = this._buildCond(a, b, c);
    if (frag) this._where.push(frag);
    return this;
};

FastQuery.prototype.whereOr = function (a, b, c) {
    var frag = this._buildCond(a, b, c);
    if (frag) this._whereOr.push(frag);
    return this;
};

/* 原始 WHERE 片段（受信字符串，不做转义） */
FastQuery.prototype.whereRaw = function (sql) {
    if (sql) this._where.push(String(sql));
    return this;
};

FastQuery.prototype._buildCond = function (a, b, c) {
    if (a === null || a === undefined || a === "") return "";

    /* 对象：{ k: v } */
    if (typeof a === "object" && !(a instanceof Array)) {
        var parts = [], k;
        for (k in a) {
            if (!a.hasOwnProperty(k)) continue;
            parts.push(this._q(k) + "=" + this._quote(a[k]));
        }
        return parts.length ? "(" + parts.join(" AND ") + ")" : "";
    }
    /* 数组：[[k, op, v], ...] */
    if (a && typeof a.length === "number" && typeof a !== "string") {
        var aparts = [], ai;
        for (ai = 0; ai < a.length; ai++) {
            var row = a[ai];
            aparts.push(this._condFragment(row[0], row[1], row[2]));
        }
        return aparts.length ? "(" + aparts.join(" AND ") + ")" : "";
    }
    /* 单字段形式 */
    if (b === undefined) {
        /* 原始字符串 */
        if (typeof a === "string" && !/^[\w\.]+$/.test(a)) return a;
        return a;
    }
    var op = (c === undefined) ? "=" : b;
    var val = (c === undefined) ? b : c;
    return this._condFragment(a, op, val);
};

var _FA_ALLOWED_OPS = {
    "=": 1, "!=": 1, "<>": 1, ">": 1, "<": 1, ">=": 1, "<=": 1,
    "LIKE": 1, "NOT LIKE": 1, "IN": 1, "NOT IN": 1, "IS": 1, "IS NOT": 1
};

FastQuery.prototype._condFragment = function (field, op, val) {
    op = F.trim(String(op || "=").toUpperCase());
    if (!_FA_ALLOWED_OPS[op]) throw new Error("不支持的查询操作符: " + op);
    var f = this._q(field);
    if (val === null) {
        if (op === "=" || op === "IS") return f + " IS NULL";
        if (op === "<>" || op === "!=" || op === "IS NOT") return f + " IS NOT NULL";
    }
    if (op === "IN" || op === "NOT IN") {
        var list = (val && typeof val.length === "number" && !(typeof val === "string")) ? val : [val];
        if (!list.length) return (op === "IN") ? "1=0" : "1=1";
        var quoted = [];
        for (var i = 0; i < list.length; i++) quoted.push(this._quote(list[i]));
        return f + " " + op + " (" + quoted.join(",") + ")";
    }
    return f + " " + op + " " + this._quote(val);
};

/* 字符串值转义包裹 */
FastQuery.prototype._quote = function (v) {
    if (v === null || v === undefined) return "NULL";
    if (typeof v === "number") return isFinite(v) ? String(v) : "NULL";
    if (typeof v === "boolean") return v ? "1" : "0";
    /* 整型字面量按数值输出：避免 Access 自动编号(COUNTER)列与文本比较报 -3030 类型不匹配。
       仅当字符串为无前导零的整数（或恰为 "0"）时才按数值输出；
       "01234" 邮编/工号等需保留前导零，按字符串输出 */
    if (typeof v === "string" && /^-?\d+$/.test(v) && !/^-?0\d/.test(v)) return v;
    return "'" + this.db.escape(v) + "'";
};

/* ---- 排序 / 分组 / 连接 ---- */
FastQuery.prototype.order = function (expr) { this._order = expr || ""; return this; };
FastQuery.prototype.group = function (expr) { this._group = expr || ""; return this; };
FastQuery.prototype.having = function (expr) { this._having = expr || ""; return this; };

/* join("role r", "r.id=a.role_id", "LEFT")；表别名写在 table 参数里 */
FastQuery.prototype.join = function (table, on, type) {
    var t = this.prefix + table;
    this._joins.push((type || "LEFT") + " JOIN " + t + " ON " + on);
    return this;
};

/* ---- 分页 / 限制 ---- */
FastQuery.prototype.limit = function (offset, size) {
    if (size === undefined) {
        this._top = Security.intSafe(offset);
        this._offset = 0;
        this._limit = Security.intSafe(offset);
    } else {
        this._offset = Security.intSafe(offset);
        this._limit = Security.intSafe(size);
        this._top = "";
    }
    return this;
};

FastQuery.prototype.page = function (page, listRows) {
    listRows = Security.intSafe(listRows || 20);
    page = Security.intSafe(page || 1);
    if (page < 1) page = 1;
    return this.limit((page - 1) * listRows, listRows);
};

/* ---- SQL 组装 ---- */
FastQuery.prototype._whereSql = function () {
    var ands = this._where, ors = this._whereOr;
    if (!ands.length && !ors.length) return "";
    var sql = " WHERE ";
    if (ands.length && ors.length) {
        sql += "(" + ands.join(" AND ") + ") OR (" + ors.join(" OR ") + ")";
    } else if (ands.length) {
        sql += ands.join(" AND ");
    } else {
        sql += ors.join(" OR ");
    }
    return sql;
};

FastQuery.prototype._from = function () {
    var sql = this._q(this._table);
    if (this._alias) sql += " " + this._alias;
    return sql;
};

FastQuery.prototype._limitSql = function () {
    if (this.db._isMysql() || this.db._isSqlite()) {
        if (this._limit === "") return "";
        if (this._offset > 0) return " LIMIT " + this._offset + "," + this._limit;
        return " LIMIT " + this._limit;
    }
    /* Access / SQL Server 老式驱动：最多返回 limit 行；偏移（跳过前 offset 行）
       由 buildSelect 的嵌套子查询处理。offset<=0（第 1 页）用 TOP 直接截断。 */
    if (this._limit === "" || this._limit <= 0) return "";
    if (this._offset <= 0) return "";
    return ""; /* 偏移在 buildSelect 的子查询中处理 */
};

FastQuery.prototype.buildSelect = function (aggregate) {
    var isMySqlite = this.db._isMysql() || this.db._isSqlite();
    /* Access / 老式 SQL Server 的第 1 页（offset<=0）也要按 limit 截断：TOP limit */
    var topNum = "";
    if (!isMySqlite) {
        if (this._top) topNum = this._top;
        else if (this._limit !== "" && this._limit > 0 && this._offset <= 0) topNum = this._limit;
    }
    var top = topNum ? "TOP " + topNum + " " : "";
    var select = aggregate || ("SELECT " + top + this._fields);
    var sql = select + " FROM " + this._from();
    var i;
    for (i = 0; i < this._joins.length; i++) sql += " " + this._joins[i];
    sql += this._whereSql();
    if (this._group) sql += " GROUP BY " + this._group;
    if (this._having) sql += " HAVING " + this._having;
    if (aggregate === undefined && this._order) sql += " ORDER BY " + this._order;

    /* Access / 非 MySQL 系且带偏移（LIMIT offset,size 模拟）。Access 无 OFFSET 语法，
       三层嵌套 TOP 在 offset 超过总行数时会重复末尾行，不可靠；改用主键 NOT IN 跳过：
          SELECT TOP size * FROM ... WHERE ... AND pk NOT IN (
              SELECT TOP offset pk FROM ... WHERE ... ORDER BY 原序 ) ORDER BY 原序
       NOT IN 子查询返回全部主键（offset >= 总数）时外层为空，分页越界自然得到空页。
       条件：无 GROUP BY / HAVING / 表别名（子查询与外表同源，无法区分分组列）；
       不满足时回退三层嵌套 TOP（要求显式 order()）。 */
    if (!isMySqlite && this._limit !== "" && this._limit > 0 && this._offset > 0) {
        /* 未显式 order() 时用主键兜底，保证偏移分页确定可重复 */
        var orderExpr = this._order || (this.pk + " ASC");
        var baseFrom = " FROM " + this._from();
        for (i = 0; i < this._joins.length; i++) baseFrom += " " + this._joins[i];
        var baseWhere = this._whereSql();

        if (!this._group && !this._having && !this._alias && this.pk) {
            var extraAnd = baseWhere ? (baseWhere + " AND ") : " WHERE ";
            var sub = "SELECT TOP " + this._offset + " " + this.pk + baseFrom + baseWhere +
                " ORDER BY " + orderExpr;
            sql = "SELECT TOP " + this._limit + " " + this._fields + baseFrom + extraAnd +
                this.pk + " NOT IN (" + sub + ") ORDER BY " + orderExpr;
            return sql;
        }

        var innerLimit = this._offset + this._limit;
        var baseFromG = baseFrom + baseWhere;
        if (this._group) baseFromG += " GROUP BY " + this._group;
        if (this._having) baseFromG += " HAVING " + this._having;
        var innerSelect = "SELECT TOP " + innerLimit + " " + this._fields + baseFromG +
            " ORDER BY " + orderExpr;
        var descOrder = reverseOrderExpr(orderExpr);
        var midSelect = "SELECT TOP " + this._limit + " * FROM (" + innerSelect +
            ") AS __fq_inner ORDER BY " + descOrder;
        sql = "SELECT * FROM (" + midSelect + ") AS __fq_sub ORDER BY " + orderExpr;
        return sql;
    }
    sql += this._limitSql();
    return sql;
};

/* 把 "a ASC, b DESC" 反转为 "a DESC, b ASC"（逐项翻转方向，去空格保持原字段表达式） */
function reverseOrderExpr(expr) {
    var parts = String(expr).split(","), out = [], i;
    for (i = 0; i < parts.length; i++) {
        var p = F.trim(parts[i]);
        if (!p) continue;
        if (/\s+desc$/i.test(p)) out.push(p.replace(/\s+desc$/i, " ASC"));
        else if (/\s+asc$/i.test(p)) out.push(p.replace(/\s+asc$/i, " DESC"));
        else out.push(p + " DESC");
    }
    return out.join(", ");
}

/* 缓存：cache(ttl 秒)；写入后如需刷新请自行 Cache.clear() */
FastQuery.prototype.cache = function (ttl) {
    this._cacheTtl = (ttl === undefined || ttl === null) ? 3600 : Security.intSafe(ttl);
    return this;
};

FastQuery.prototype._cacheKey = function (suffix) {
    return "model:" + this._table + ":" + suffix + ":" + this.buildSelect();
};

/* ---- 查询执行 ---- */
FastQuery.prototype.select = function () {
    if (!this.db) return [];
    if (this._cacheTtl !== undefined) {
        var k = this._cacheKey("select");
        var hit = Cache.get(k, "__miss__");
        if (hit !== "__miss__") return hit;
        var rows = this.db.all(this.db.query(this.buildSelect()));
        Cache.set(k, rows, this._cacheTtl);
        return rows;
    }
    return this.db.all(this.db.query(this.buildSelect()));
};

FastQuery.prototype.find = function (id) {
    if (!this.db) return null;
    if (id !== undefined) {
        this.where(this.pk, "=", id);
    }
    if (this._limit === "" && !this._top) {
        this.limit(1);
    }
    var k = (this._cacheTtl !== undefined) ? this._cacheKey("find") : "";
    if (k) {
        var hit = Cache.get(k, "__miss__");
        if (hit !== "__miss__") return hit;
    }
    var rows = this.db.all(this.db.query(this.buildSelect()));
    var row = rows.length ? rows[0] : null;
    if (k) Cache.set(k, row, this._cacheTtl);
    return row;
};

/* 取某一列的值数组 */
FastQuery.prototype.column = function (field) {
    this._fields = field;
    var rows = this.select();
    var out = [];
    for (var i = 0; i < rows.length; i++) out.push(rows[i][field]);
    return out;
};

/* 聚合前清除分页 / 条数限制 */
FastQuery.prototype._clearLimit = function () {
    this._limit = ""; this._offset = 0; this._top = "";
    return this;
};

FastQuery.prototype.count = function (field) {
    if (!this.db) return 0;
    this._clearLimit();
    var sql = this.buildSelect("SELECT COUNT(" + (field || "*") + ") AS cnt");
    var k = (this._cacheTtl !== undefined) ? "model:" + this._table + ":count:" + sql : "";
    if (k) {
        var hit = Cache.get(k, "__miss__");
        if (hit !== "__miss__") return hit;
    }
    var row = this.db.one(this.db.query(sql));
    var n = row ? Security.intSafe(row.cnt) : 0;
    if (k) Cache.set(k, n, this._cacheTtl);
    return n;
};

FastQuery.prototype.sum = function (field) { return this._aggregate("SUM", field); };
FastQuery.prototype.avg = function (field) { return this._aggregate("AVG", field); };
FastQuery.prototype.max = function (field) { return this._aggregate("MAX", field); };
FastQuery.prototype.min = function (field) { return this._aggregate("MIN", field); };

FastQuery.prototype._aggregate = function (fn, field) {
    if (!this.db) return 0;
    this._clearLimit();
    var sql = this.buildSelect("SELECT " + fn + "(" + field + ") AS val");
    var row = this.db.one(this.db.query(sql));
    return row && row.val !== null && row.val !== undefined ? Number(row.val) : 0;
};

/* ---- 写入 ---- */
FastQuery.prototype.insert = function (data) {
    if (!this.db) return false;
    var cols = [], vals = [], k;
    for (k in data) {
        if (!data.hasOwnProperty(k)) continue;
        cols.push(this._q(k));
        vals.push(this._quote(data[k]));
    }
    if (!cols.length) throw new Error("insert 数据不能为空");
    var sql = "INSERT INTO " + this._q(this._table) + " (" + cols.join(",") + ") VALUES (" + vals.join(",") + ")";
    this.db.execute(sql);
    return true;
};

FastQuery.prototype.insertGetId = function (data) {
    if (!this.db) return 0;
    this.insert(data);
    return this.db.lastInsertId();
};

FastQuery.prototype.update = function (data) {
    if (!this.db) return false;
    var whereSql = this._whereSql();
    if (!whereSql) throw new Error("update 必须指定 WHERE 条件");
    var sets = [], k;
    for (k in data) {
        if (!data.hasOwnProperty(k)) continue;
        sets.push(this._q(k) + "=" + this._quote(data[k]));
    }
    if (!sets.length) throw new Error("update 数据不能为空");
    var sql = "UPDATE " + this._q(this._table) + " SET " + sets.join(",") + whereSql;
    this.db.execute(sql);
    return true;
};

FastQuery.prototype.del = function () {
    if (!this.db) return false;
    var whereSql = this._whereSql();
    if (!whereSql) throw new Error("delete 必须指定 WHERE 条件");
    var sql = "DELETE FROM " + this._q(this._table) + whereSql;
    this.db.execute(sql);
    return true;
};

/* ----------------------------- FastModel ----------------------------- */

function FastModel() {
    this.db = null;          /* Bootstrap 注入 FastDb 实例 */
    this.table = "";
    this.pk = "id";
    this.prefix = "";
    this._query = null;      /* 链式查询器（惰性创建，终态方法后重置） */
}

/* 构造一个绑定当前表的全新查询器 */
FastModel.prototype.query = function () {
    return new FastQuery(this.db, this.table, this.prefix, this.pk);
};

/* 链式复用的内部查询器 */
FastModel.prototype._q = function () {
    if (!this._query) this._query = new FastQuery(this.db, this.table, this.prefix, this.pk);
    return this._query;
};

FastModel.prototype._done = function (result) {
    this._query = null;
    return result;
};

/* 链式方法委托到内部查询器 */
FastModel.prototype.where = function (a, b, c) { this._q().where(a, b, c); return this; };
FastModel.prototype.whereOr = function (a, b, c) { this._q().whereOr(a, b, c); return this; };
FastModel.prototype.whereRaw = function (sql) { this._q().whereRaw(sql); return this; };
FastModel.prototype.field = function (cols) { this._q().field(cols); return this; };
FastModel.prototype.order = function (expr) { this._q().order(expr); return this; };
FastModel.prototype.group = function (expr) { this._q().group(expr); return this; };
FastModel.prototype.having = function (expr) { this._q().having(expr); return this; };
FastModel.prototype.join = function (t, on, type) { this._q().join(t, on, type); return this; };
FastModel.prototype.limit = function (o, s) { this._q().limit(o, s); return this; };
FastModel.prototype.page = function (p, n) { this._q().page(p, n); return this; };
FastModel.prototype.cache = function (ttl) { this._q().cache(ttl); return this; };

/* 单条 / 列表 */
FastModel.prototype.find = function (id) { return this._done(this._q().find(id)); };
FastModel.prototype.select = function () { return this._done(this._q().select()); };
FastModel.prototype.column = function (field) { return this._done(this._q().column(field)); };

/* 聚合 */
FastModel.prototype.count = function (f) { return this._done(this._q().count(f)); };
FastModel.prototype.sum = function (f) { return this._done(this._q().sum(f)); };
FastModel.prototype.avg = function (f) { return this._done(this._q().avg(f)); };
FastModel.prototype.max = function (f) { return this._done(this._q().max(f)); };
FastModel.prototype.min = function (f) { return this._done(this._q().min(f)); };

/* 写入 */
FastModel.prototype.insert = function (data) { return this._done(this._q().insert(data)); };
FastModel.prototype.insertGetId = function (data) { return this._done(this._q().insertGetId(data)); };
FastModel.prototype.update = function (data, where) {
    var q = this._q();
    if (where) {
        if (typeof where === "object") q.where(where);
        else q.whereRaw(where);
    }
    return this._done(q.update(data));
};
FastModel.prototype.remove = function (id) {
    return this._done(this._q().where(this.pk, "=", id).del());
};
FastModel.prototype.destroy = function (ids) {
    var list = (ids && typeof ids.length === "number" && !(typeof ids === "string")) ? ids : [ids];
    return this._done(this._q().where(this.pk, "IN", list).del());
};

/* 活动记录：有主键则更新，否则新增 */
FastModel.prototype.save = function (data) {
    if (data[this.pk] !== undefined && data[this.pk] !== null) {
        var id = data[this.pk];
        var copy = {};
        for (var k in data) { if (data.hasOwnProperty(k) && k !== this.pk) copy[k] = data[k]; }
        return this.query().where(this.pk, "=", id).update(copy);
    }
    return this.insertGetId(data);
};

/* ------------------------------ 事务 ------------------------------ */

FastModel.prototype.beginTrans = function () { if (this.db) this.db.beginTrans(); return this; };
FastModel.prototype.commit = function () { if (this.db) this.db.commit(); return this; };
FastModel.prototype.rollback = function () { if (this.db) this.db.rollback(); return this; };
FastModel.prototype.inTransaction = function () { return this.db ? this.db.inTransaction() : false; };

/* 兼容旧版：select(where, order, limit) */
FastModel.prototype.selectWhere = function (where, order, limit) {
    var q = this.query();
    if (where) q.whereRaw(where);
    if (order) q.order(order);
    if (limit) q.limit(limit);
    return q.select();
};

/* ----------------------------- 关联关系 ----------------------------- */

/* 取关联模型实例（按注册名，经 FastAsp.model 解析） */
FastModel.prototype._related = function (name) {
    return FastAsp.model(name);
};

/* belongsTo：当前记录外键 foreignKey 指向关联表主键 ownerKey；返回关联单条记录 */
FastModel.prototype.belongsTo = function (name, foreignKey, ownerKey, row) {
    var rel = this._related(name);
    if (!rel || !row) return null;
    var ok = ownerKey || rel.pk;
    var val = row[foreignKey];
    if (val === null || val === undefined) return null;
    return rel.query().where(ok, "=", val).find();
};

/* hasMany：关联表外键 foreignKey 指向当前表主键 localKey；返回记录列表 */
FastModel.prototype.hasMany = function (name, foreignKey, localKey, row) {
    var rel = this._related(name);
    if (!rel || !row) return [];
    var lk = localKey || this.pk;
    return rel.query().where(foreignKey, "=", row[lk]).select();
};

/* hasOne：同 hasMany，但只取第一条 */
FastModel.prototype.hasOne = function (name, foreignKey, localKey, row) {
    var list = this.hasMany(name, foreignKey, localKey, row);
    return list.length ? list[0] : null;
};

/* belongsToMany：经中间表 pivotTable 关联；localField 为中间表存当前键的字段，
 * relatedField 为中间表存关联键的字段；返回关联记录列表 */
FastModel.prototype.belongsToMany = function (name, pivotTable, localField, relatedField, row) {
    var rel = this._related(name);
    if (!rel || !row) return [];
    var pq = new FastQuery(this.db, pivotTable, this.prefix, "");
    var rows = pq.where(localField, "=", row[this.pk]).select();
    var ids = [], i;
    for (i = 0; i < rows.length; i++) ids.push(rows[i][relatedField]);
    if (!ids.length) return [];
    return rel.query().where(rel.pk, "IN", ids).select();
};
%>
