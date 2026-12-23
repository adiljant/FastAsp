<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Collection.asp
 * 数据集封装（对齐 FastPHP Collection）：模型列表可包装为集合，
 * 提供链式 map / filter / where / pluck / chunk / 聚合等方法。
 * ES3 兼容，无箭头函数 / let / const / 模板串。
 * ========================================================================== */

function FastCollection(items) {
    if (items instanceof FastCollection) items = items.all();
    var isArr = Object.prototype.toString.call(items) === "[object Array]";
    this.items = isArr ? items.slice() : [];
}

FastCollection.make = function (items) { return new FastCollection(items); };

FastCollection.prototype.all = function () { return this.items.slice(); };

FastCollection.prototype.toArray = function () {
    var out = [], i, item;
    for (i = 0; i < this.items.length; i++) {
        item = this.items[i];
        if (item && typeof item.toArray === "function") out.push(item.toArray());
        else out.push(item);
    }
    return out;
};

FastCollection.prototype.count = function () { return this.items.length; };
FastCollection.prototype.isEmpty = function () { return this.items.length === 0; };
FastCollection.prototype.isNotEmpty = function () { return this.items.length > 0; };

FastCollection.prototype.first = function () { return this.isEmpty() ? null : this.items[0]; };
FastCollection.prototype.last = function () { return this.isEmpty() ? null : this.items[this.items.length - 1]; };
FastCollection.prototype.get = function (index, def) {
    return (index >= 0 && index < this.items.length) ? this.items[index] : (def === undefined ? null : def);
};

FastCollection.prototype.push = function (item) { this.items.push(item); return this; };

FastCollection.prototype.merge = function (items) {
    if (items instanceof FastCollection) items = items.all();
    var isArr = Object.prototype.toString.call(items) === "[object Array]";
    var merged = this.items.concat(isArr ? items : []);
    return new FastCollection(merged);
};

FastCollection.prototype.map = function (fn) {
    var out = [], i;
    for (i = 0; i < this.items.length; i++) out.push(fn(this.items[i], i));
    return new FastCollection(out);
};

FastCollection.prototype.filter = function (fn) {
    var out = [], i;
    if (!fn) {
        for (i = 0; i < this.items.length; i++) if (this.items[i]) out.push(this.items[i]);
    } else {
        for (i = 0; i < this.items.length; i++) if (fn(this.items[i], i)) out.push(this.items[i]);
    }
    return new FastCollection(out);
};

FastCollection.prototype.each = function (fn) {
    var i;
    for (i = 0; i < this.items.length; i++) fn(this.items[i], i);
    return this;
};

FastCollection.prototype.valueOf = function (item, field) {
    var isArr = item && Object.prototype.toString.call(item) === "[object Array]";
    if (isArr) return item[field] === undefined ? null : item[field];
    if (item && typeof item === "object") return item[field] === undefined ? null : item[field];
    return null;
};

/* 取一列；传 key 时以该字段值作为键 */
FastCollection.prototype.column = function (field, key) {
    var out = (key === undefined || key === null) ? [] : {}, i, item, val;
    for (i = 0; i < this.items.length; i++) {
        item = this.items[i];
        val = this.valueOf(item, field);
        if (key === undefined || key === null) { out[out.length] = val; }
        else out[this.valueOf(item, key)] = val;
    }
    return out;
};

FastCollection.prototype.pluck = function (field, key) { return this.column(field, key); };

/* 按字段等值过滤 */
FastCollection.prototype.where = function (field, value) {
    var self = this;
    return this.filter(function (item) { return self.valueOf(item, field) == value; });
};

FastCollection.prototype._columnOrSelf = function (field) {
    var out = [], i, item;
    if (field !== undefined && field !== null) return this.column(field);
    for (i = 0; i < this.items.length; i++) {
        item = this.items[i];
        out.push(typeof item === "number" || (typeof item === "string" && item !== "" && !isNaN(Number(item))) ? Number(item) : 0);
    }
    return out;
};

FastCollection.prototype.sum = function (field) {
    var col = this._columnOrSelf(field), n = 0, i;
    for (i = 0; i < col.length; i++) n += Number(col[i]) || 0;
    return n;
};

FastCollection.prototype.avg = function (field) {
    var col = this._columnOrSelf(field);
    return col.length ? this.sum(field) / col.length : 0;
};

FastCollection.prototype.max = function (field) {
    var col = this._columnOrSelf(field), i, m = 0;
    for (i = 0; i < col.length; i++) m = Math.max(m, Number(col[i]) || 0);
    return m;
};

FastCollection.prototype.min = function (field) {
    var col = this._columnOrSelf(field), i, m = 0, init = false;
    for (i = 0; i < col.length; i++) {
        var v = Number(col[i]) || 0;
        if (!init || v < m) { m = v; init = true; }
    }
    return m;
};

/* 分块回调；回调返回 false 中断 */
FastCollection.prototype.chunk = function (size, fn) {
    var i, j, slice;
    for (i = 0; i < this.items.length; i += size) {
        slice = this.items.slice(i, i + size);
        if (fn(new FastCollection(slice)) === false) break;
    }
    return this;
};

FastCollection.prototype.keys = function () {
    var out = [], i;
    for (i = 0; i < this.items.length; i++) out.push(i);
    return out;
};

FastCollection.prototype.values = function () { return this.all(); };
%>
