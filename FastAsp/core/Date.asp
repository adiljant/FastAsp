<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Date.asp
 * 日期扩展类（静态单例 FastDate）：解析、格式化、偏移、差值、判断
 * ES3 兼容；可传入 Date / 时间戳 / "yyyy-MM-dd HH:mm:ss" 字符串
 * ========================================================================== */

var FastDate = (function () {

    function isValid(d) { return d instanceof Date && !isNaN(d.getTime()); }

    /* 解析为 Date；失败返回 null */
    function parse(v) {
        if (v === null || v === undefined || v === "") return null;
        if (v instanceof Date) return isValid(v) ? v : null;
        if (typeof v === "number") { var dn = new Date(v); return isValid(dn) ? dn : null; }
        var s = F.trim(String(v));
        var m = s.match(/^(\d{4})-(\d{1,2})-(\d{1,2})([ T](\d{1,2}):(\d{1,2})(?::(\d{1,2}))?)?$/);
        if (m) {
            var d = new Date(+m[1], +m[2] - 1, +m[3],
                m[5] ? +m[5] : 0, m[6] ? +m[6] : 0, m[7] ? +m[7] : 0);
            return isValid(d) ? d : null;
        }
        var d2 = new Date(s);
        return isValid(d2) ? d2 : null;
    }

    /* 格式化；fmt 占位 yyyy MM dd HH mm ss */
    function format(d, fmt) {
        var dt = parse(d);
        if (!dt) return "";
        return F.formatDate(dt, fmt);
    }

    function now(fmt) { return format(new Date(), fmt); }
    function today() { return format(new Date(), "yyyy-MM-dd"); }

    function timestamp(d) {
        var dt = parse(d);
        return dt ? dt.getTime() : 0;
    }

    function clone(d) { var dt = parse(d); return dt ? new Date(dt.getTime()) : null; }

    function addDays(d, n) {
        var dt = clone(d); if (!dt) return null;
        dt.setDate(dt.getDate() + Number(n || 0)); return dt;
    }
    function addMonths(d, n) {
        var dt = clone(d); if (!dt) return null;
        dt.setMonth(dt.getMonth() + Number(n || 0)); return dt;
    }
    function addYears(d, n) {
        var dt = clone(d); if (!dt) return null;
        dt.setFullYear(dt.getFullYear() + Number(n || 0)); return dt;
    }
    function addHours(d, n) {
        var dt = clone(d); if (!dt) return null;
        dt.setHours(dt.getHours() + Number(n || 0)); return dt;
    }
    function addMinutes(d, n) {
        var dt = clone(d); if (!dt) return null;
        dt.setMinutes(dt.getMinutes() + Number(n || 0)); return dt;
    }

    /* 相差天数：b - a（忽略时分秒） */
    function diffDays(a, b) {
        var da = parse(a), db = parse(b);
        if (!da || !db) return 0;
        var ua = new Date(da.getFullYear(), da.getMonth(), da.getDate()).getTime();
        var ub = new Date(db.getFullYear(), db.getMonth(), db.getDate()).getTime();
        return Math.round((ub - ua) / 86400000);
    }

    function diffHours(a, b) {
        var da = parse(a), db = parse(b);
        return (!da || !db) ? 0 : Math.round((db.getTime() - da.getTime()) / 3600000);
    }

    function weekDay(d) { var dt = parse(d); return dt ? dt.getDay() : -1; }
    function isWeekend(d) { var w = weekDay(d); return w === 0 || w === 6; }
    function isFuture(d) { var dt = parse(d); return dt ? dt.getTime() > new Date().getTime() : false; }
    function isPast(d) { var dt = parse(d); return dt ? dt.getTime() < new Date().getTime() : false; }

    function between(d, start, end) {
        var dt = parse(d), s = parse(start), e = parse(end);
        if (!dt || !s || !e) return false;
        return dt.getTime() >= s.getTime() && dt.getTime() <= e.getTime();
    }

    /* 周岁（按生日算到今天） */
    function age(birth) {
        var b = parse(birth);
        if (!b) return 0;
        var now = new Date(), a = now.getFullYear() - b.getFullYear();
        var m = now.getMonth() - b.getMonth();
        if (m < 0 || (m === 0 && now.getDate() < b.getDate())) a--;
        return a < 0 ? 0 : a;
    }

    return {
        parse: parse,
        isValid: isValid,
        format: format,
        now: now,
        today: today,
        timestamp: timestamp,
        addDays: addDays,
        addMonths: addMonths,
        addYears: addYears,
        addHours: addHours,
        addMinutes: addMinutes,
        diffDays: diffDays,
        diffHours: diffHours,
        weekDay: weekDay,
        isWeekend: isWeekend,
        isFuture: isFuture,
        isPast: isPast,
        between: between,
        age: age
    };
})();
%>
