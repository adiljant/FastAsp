<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Arr.asp
 * 数组扩展类（静态单例 FastArr）：键名、去重、包含、合并、切片、取值、
 * 取列、过滤、扁平化；纯 ES3 兼容，不依赖数组原型扩展
 * ========================================================================== */

var FastArr = (function () {

    function arr(v) { return F.isArray(v) ? v : []; }

    function keys(obj) {
        var out = [], k;
        if (obj === null || obj === undefined) return out;
        for (k in obj) { if (obj.hasOwnProperty(k)) out.push(k); }
        return out;
    }

    function values(a) { return arr(a).slice(); }

    function count(a) { return arr(a).length; }
    function isEmpty(a) { return arr(a).length === 0; }

    function includes(a, val, strict) {
        var list = arr(a), i;
        for (i = 0; i < list.length; i++) {
            if (strict ? list[i] === val : list[i] == val) return true;
        }
        return false;
    }

    function unique(a, strict) {
        var list = arr(a), out = [], i, j, hit;
        for (i = 0; i < list.length; i++) {
            hit = false;
            for (j = 0; j < out.length; j++) {
                if (strict ? out[j] === list[i] : out[j] == list[i]) { hit = true; break; }
            }
            if (!hit) out.push(list[i]);
        }
        return out;
    }

    function merge(a, b) { return arr(a).concat(arr(b)); }

    function slice(a, start, end) { return arr(a).slice(start, end); }

    function first(a, def) {
        var list = arr(a);
        return list.length ? list[0] : (def === undefined ? null : def);
    }

    function last(a, def) {
        var list = arr(a);
        return list.length ? list[list.length - 1] : (def === undefined ? null : def);
    }

    function push(a, item) { var list = arr(a); list.push(item); return list; }
    function pop(a) { return arr(a).pop(); }
    function shift(a) { return arr(a).shift(); }

    /* 去掉等于 val 的元素（宽松比较），返回新数组 */
    function remove(a, val) {
        var list = arr(a), out = [], i;
        for (i = 0; i < list.length; i++) if (list[i] != val) out.push(list[i]);
        return out;
    }

    function valueOf(item, field) {
        if (item && typeof item === "object") return item[field] === undefined ? null : item[field];
        return null;
    }

    function pluck(a, field) {
        var list = arr(a), out = [], i;
        for (i = 0; i < list.length; i++) out.push(valueOf(list[i], field));
        return out;
    }

    function where(a, field, val) {
        var list = arr(a), out = [], i;
        for (i = 0; i < list.length; i++) if (valueOf(list[i], field) == val) out.push(list[i]);
        return out;
    }

    /* 一维扁平化（仅一层） */
    function flatten(a) {
        var list = arr(a), out = [], i, j;
        for (i = 0; i < list.length; i++) {
            if (F.isArray(list[i])) {
                for (j = 0; j < list[i].length; j++) out.push(list[i][j]);
            } else {
                out.push(list[i]);
            }
        }
        return out;
    }

    return {
        keys: keys,
        values: values,
        count: count,
        isEmpty: isEmpty,
        includes: includes,
        unique: unique,
        merge: merge,
        slice: slice,
        first: first,
        last: last,
        push: push,
        pop: pop,
        shift: shift,
        remove: remove,
        pluck: pluck,
        where: where,
        flatten: flatten
    };
})();
%>
