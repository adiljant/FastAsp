<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Pager.asp
 * 分页助手：计算页码 / 上下页 / 页码区间，输出分页 HTML
 * ========================================================================== */

function FastPager(total, page, listRows, urlBuilder) {
    this.total = Security.intSafe(total);
    this.listRows = Security.intSafe(listRows || 20);
    this.page = Security.intSafe(page || 1);
    if (this.page < 1) this.page = 1;
    this.totalPages = Math.max(1, Math.ceil(this.total / this.listRows));
    if (this.page > this.totalPages) this.page = this.totalPages;
    this.urlBuilder = urlBuilder || function () { return "#"; };
}

FastPager.prototype.prev = function () { return this.page > 1 ? this.page - 1 : 0; };
FastPager.prototype.next = function () { return this.page < this.totalPages ? this.page + 1 : 0; };

/* 数据库 LIMIT 偏移与条数 */
FastPager.prototype.offset = function () { return (this.page - 1) * this.listRows; };

FastPager.prototype.data = function () {
    return {
        total: this.total,
        page: this.page,
        listRows: this.listRows,
        totalPages: this.totalPages,
        prev: this.prev(),
        next: this.next(),
        offset: this.offset()
    };
};

/* 页码窗口（前后各 2 页） */
FastPager.prototype.range = function (window) {
    window = window || 2;
    var start = Math.max(1, this.page - window);
    var end = Math.min(this.totalPages, this.page + window);
    var out = [];
    for (var i = start; i <= end; i++) out.push(i);
    return out;
};

/* 生成分页 HTML */
FastPager.prototype.render = function () {
    if (this.totalPages <= 1) return "";
    var html = '<nav class="pagination">';
    var self = this;

    function link(p, label, active) {
        if (p <= 0) return '<span class="disabled">' + label + "</span>";
        var cls = active ? ' class="active"' : "";
        return '<a href="' + self.urlBuilder(p) + '"' + cls + ">" + label + "</a>";
    }

    html += link(this.prev(), "上一页");
    var pages = this.range(2);
    for (var i = 0; i < pages.length; i++) {
        html += link(pages[i], String(pages[i]), pages[i] === this.page);
    }
    html += link(this.next(), "下一页");
    html += '<span class="info"> 共 ' + this.total + " 条 / " + this.totalPages + " 页</span>";
    html += "</nav>";
    return html;
};
%>
