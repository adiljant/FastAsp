/* ==========================================================================
 * FastAsp / Model.asp
 * 数据库层：FastDb（ADO 连接 + 记录集转数组）与 FastModel（模型基类）
 * 支持 ACCESS / MSSQL / MYSQL / 自定义连接串；参数值统一走安全转义
 * ========================================================================== */

function FastDb(cfg) {
    this.cfg = cfg || {};
    this.conn = null;
    this.connect();
}

FastDb.prototype._connString = function () {
    var c = this.cfg;
    var type = (c.type || "ACCESS").toUpperCase();
    if (type === "OTHER" && c.connstr) return c.connstr;

    if (type === "ACCESS") {
        var provider = c.provider || "Microsoft.Jet.OLEDB.4.0";
        return "Provider=" + provider + ";Data Source=" + F.mapPath(c.path) + ";";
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
    while (!rs.EOF) {
        var row = {};
        for (var i = 0; i < rs.Fields.Count; i++) {
            var f = rs.Fields(i);
            row[f.Name] = f.Value;
        }
        arr.push(row);
        rs.MoveNext();
    }
    rs.Close();
    return arr;
};

FastDb.prototype.one = function (rs) {
    var arr = this.all(rs);
    return arr.length ? arr[0] : null;
};

FastDb.prototype.escape = function (v) {
    return Security.sqlSafe(v);
};

FastDb.prototype.close = function () {
    try { if (this.conn) this.conn.Close(); } catch (e) { }
    this.conn = null;
};

/* ---------------- 模型基类 ---------------- */

function FastModel() {
    this.db = null;          /* Bootstrap 注入 FastDb 实例 */
    this.table = "";
    this.pk = "id";
    this.prefix = "";
}

FastModel.prototype._table = function () {
    return this.prefix + this.table;
};

FastModel.prototype._where = function (where) {
    if (where === undefined || where === null || where === "") return "";
    if (/^\s*where\s+/i.test(where)) return " " + where;
    return " WHERE " + where;
};

FastModel.prototype.find = function (id) {
    var sql = "SELECT * FROM [" + this._table() + "] WHERE [" + this.pk + "]=" + Security.intSafe(id);
    return this.db.one(this.db.query(sql));
};

FastModel.prototype.select = function (where, order, limit) {
    var top = limit ? " TOP " + Security.intSafe(limit) : "";
    var sql = "SELECT " + top + " * FROM [" + this._table() + "]" + this._where(where);
    if (order) sql += " ORDER BY " + order;
    return this.db.all(this.db.query(sql));
};

FastModel.prototype.insert = function (data) {
    var cols = [], vals = [], k;
    for (k in data) {
        if (!data.hasOwnProperty(k)) continue;
        cols.push("[" + k + "]");
        vals.push("'" + this.db.escape(data[k]) + "'");
    }
    var sql = "INSERT INTO [" + this._table() + "] (" + cols.join(",") + ") VALUES (" + vals.join(",") + ")";
    this.db.execute(sql);
    return true;
};

FastModel.prototype.update = function (data, where) {
    var sets = [], k;
    for (k in data) {
        if (!data.hasOwnProperty(k)) continue;
        sets.push("[" + k + "]='" + this.db.escape(data[k]) + "'");
    }
    var sql = "UPDATE [" + this._table() + "] SET " + sets.join(",") + this._where(where);
    this.db.execute(sql);
    return true;
};

FastModel.prototype.remove = function (id) {
    var sql = "DELETE FROM [" + this._table() + "] WHERE [" + this.pk + "]=" + Security.intSafe(id);
    this.db.execute(sql);
    return true;
};
