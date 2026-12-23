<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Functions.asp
 * 全局常用助手函数（经典 ASP JScript 5.8，ECMAScript 3 兼容）
 * 控制器 / 视图通过注入参数访问；页面全局亦可直接调用
 * ========================================================================== */

/* HTML 转义输出（视图中 e(str)） */
function e(str) { return Security.htmlEncode(str); }

/* URL 生成：url("Article/show", { id: 3 }) */
function url(path, params) {
    return FastAsp.router ? FastAsp.router.buildUrl(path, params) : "#";
}

/* 输入读取：input("name", 默认值)，优先 POST 其次 GET */
function input(name, def) {
    return FastAsp.request ? FastAsp.request.param(name, def) : "";
}

/* Session 读写 */
function session(k, v) { return FA_Session(k, v); }

/* Cookie 读写 */
function cookie(n, v, opts) { return FA_Cookie(n, v, opts); }

/* 配置读写（点号分组） */
function config(k, v) { return Config(k, v); }

/* 调试输出 */
function dump(obj) { return F.dump(obj); }

/* 当前时间字符串 */
function now() { return F.now(); }

/* 验证码校验 */
function captcha_check(code) { return Captcha.check(code); }

/* 密码哈希：返回 $fa$<salt>$<digest> 存储串 */
function password_hash(plain) { return Hash.password_hash(plain); }

/* 校验明文与存储哈希是否匹配 */
function password_verify(plain, stored) { return Hash.password_verify(plain, stored); }

/* MD5 十六进制摘要 */
function md5(str) { return Hash.md5(str); }

/* ---------------- 路由内省 ---------------- */

/* 当前应用名 */
function appName() { return FastAsp.router ? FastAsp.router.route.app : ""; }

/* 当前控制器名 */
function controllerName() { return FastAsp.router ? FastAsp.router.route.controller : ""; }

/* 当前方法（动作）名 */
function actionName() { return FastAsp.router ? FastAsp.router.route.action : ""; }

/* 当前路由信息对象：{ app, controller, action, group, args, segments } */
function routeInfo() { return FastAsp.router ? FastAsp.router.route : {}; }

/* ---------------- 请求类型判断 ---------------- */

function isPost() { return FastAsp.request ? FastAsp.request.isPost() : false; }
function isGet() { return FastAsp.request ? FastAsp.request.isGet() : false; }
function isAjax() { return FastAsp.request ? FastAsp.request.isAjax() : false; }
function isJson() { return FastAsp.request ? FastAsp.request.isJson() : false; }

/* ---------------- 类型与变量判断（PHP 风格） ---------------- */

/* isset：已定义且非 null；支持多参，全部满足才为 true */
function isset(v) {
    for (var i = 0; i < arguments.length; i++) {
        if (arguments[i] === undefined || arguments[i] === null) return false;
    }
    return true;
}

/* empty：等价 PHP empty —— null / undefined / 空串 / false / 0 / "0" / 空数组视为空 */
function empty(v) {
    if (v === undefined || v === null) return true;
    if (v === "" || v === false || v === 0 || v === "0") return true;
    if (typeof v === "number" && v == 0) return true;
    if (F.isArray(v)) return v.length === 0;
    return false;
}

function is_null(v) { return v === null; }
function is_array(v) { return F.isArray(v); }
function is_object(v) { return v !== null && typeof v === "object" && !F.isArray(v); }
function is_string(v) { return typeof v === "string"; }
function is_bool(v) { return typeof v === "boolean"; }
function is_number(v) { return typeof v === "number" && !isNaN(v); }
function is_numeric(v) {
    if (typeof v === "number") return !isNaN(v);
    if (typeof v !== "string") return false;
    return /^-?\d+(\.\d+)?$/.test(F.trim(v));
}
function is_scalar(v) { var t = typeof v; return t === "string" || t === "number" || t === "boolean"; }

/* 数组包含；strict 为真时全等比较，否则宽松比较 */
function in_array(val, arr, strict) {
    if (!F.isArray(arr)) return false;
    for (var i = 0; i < arr.length; i++) {
        if (strict ? arr[i] === val : arr[i] == val) return true;
    }
    return false;
}

/* 计数：数组取 length；普通对象取可枚举自有键数；其余返回 0 */
function count(v) {
    if (F.isArray(v)) return v.length;
    if (v !== null && typeof v === "object") {
        var n = 0, k;
        for (k in v) { if (v.hasOwnProperty(k)) n++; }
        return n;
    }
    return 0;
}

/* 对象是否含自有键 */
function array_key_exists(k, obj) {
    return obj !== null && obj !== undefined && Object.prototype.hasOwnProperty.call(obj, k);
}

/* 安全取值：obj[k] 不存在或为 null 时返回 def */
function value(obj, k, def) {
    if (obj === null || obj === undefined) return def;
    var v = obj[k];
    return (v === undefined || v === null) ? def : v;
}

/* ---------------- 字符串助手（PHP 风格） ---------------- */

function trim(s) { return F.trim(s); }
function ltrim(s) { return String(s === null || s === undefined ? "" : s).replace(/^\s+/, ""); }
function rtrim(s) { return String(s === null || s === undefined ? "" : s).replace(/\s+$/, ""); }
function strtolower(s) { return F.lower(s); }
function strtoupper(s) { return F.upper(s); }
function ucfirst(s) {
    s = String(s === null || s === undefined ? "" : s);
    if (s === "") return "";
    return s.charAt(0).toUpperCase() + s.substring(1).toLowerCase();
}
function strlen(s) { return s === null || s === undefined ? 0 : String(s).length; }

/* 子串截取；start 可为负（从尾部算），len 省略取到末尾，len 为负表示距末尾长度 */
function substr(s, start, len) {
    s = String(s === null || s === undefined ? "" : s);
    var n = s.length;
    if (start < 0) start = Math.max(0, n + start);
    if (len === undefined) return s.substring(start);
    if (len < 0) { var end = n + len; return s.substring(start, end < start ? start : end); }
    return s.substring(start, start + len);
}

/* 全局替换所有出现 */
function str_replace(search, replace, subject) {
    var s = String(subject === null || subject === undefined ? "" : subject);
    if (search === "") return s;
    return s.split(String(search)).join(String(replace === null || replace === undefined ? "" : replace));
}

/* 查找子串位置；找不到返回 -1 */
function strpos(haystack, needle, offset) {
    var h = String(haystack === null || haystack === undefined ? "" : haystack);
    var i = h.indexOf(String(needle), offset || 0);
    return i;
}

/* 按分隔符拆分为数组；limit 同 PHP：正数限制元素数，负数丢弃末尾若干，0 返回整串单元素 */
function explode(sep, str, limit) {
    var s = String(str === null || str === undefined ? "" : str);
    if (sep === "") return [s];
    var parts = s.split(String(sep));
    if (limit === undefined || limit === null) return parts;
    if (limit > 0) {
        if (parts.length <= limit) return parts;
        var head = parts.slice(0, limit - 1);
        head.push(parts.slice(limit - 1).join(String(sep)));
        return head;
    }
    if (limit < 0) return parts.slice(0, Math.max(0, parts.length + limit));
    return [s];
}

/* 数组拼接为字符串 */
function implode(glue, arr) {
    if (!F.isArray(arr)) return "";
    var out = [], i;
    for (i = 0; i < arr.length; i++) out.push(arr[i] === null || arr[i] === undefined ? "" : arr[i]);
    return out.join(String(glue === null || glue === undefined ? "" : glue));
}
function join(glue, arr) { return implode(glue, arr); }

/* ---------------- 数组 / 对象助手 ---------------- */

/* 取对象自有键名数组 */
function array_keys(obj) {
    var out = [], k;
    if (obj === null || obj === undefined) return out;
    for (k in obj) { if (obj.hasOwnProperty(k)) out.push(k); }
    return out;
}

/* 去重（默认宽松比较，strict 为真时全等） */
function array_unique(arr, strict) {
    var out = [], i, j, hit;
    if (!F.isArray(arr)) return out;
    for (i = 0; i < arr.length; i++) {
        hit = false;
        for (j = 0; j < out.length; j++) {
            if (strict ? out[j] === arr[i] : out[j] == arr[i]) { hit = true; break; }
        }
        if (!hit) out.push(arr[i]);
    }
    return out;
}

/* ---------------- 格式校验（与验证器规则同一套正则） ---------------- */

var EMAIL_RE = /^[\w\.\-\+]+@[\w\-]+(\.[\w\-]+)+$/;
var URL_RE = /^https?:\/\/[\w\-\.]+(:\d+)?(\/[\w\-\.\?\=\&\#\/]*)?$/i;
var MOBILE_RE = /^1[3-9]\d{9}$/;
var ALPHA_RE = /^\w+$/;

function is_email(v) { return !empty(v) && EMAIL_RE.test(F.trim(v)); }
function is_url(v) { return !empty(v) && URL_RE.test(F.trim(v)); }
function is_mobile(v) { return !empty(v) && MOBILE_RE.test(F.trim(v)); }
function is_alpha(v) { return !empty(v) && ALPHA_RE.test(String(v)); }

/* ---------------- 日期助手（委托 FastDate） ---------------- */

/* 当前时间格式化；fmt 省略为 yyyy-MM-dd HH:mm:ss */
function date(fmt) { return FastDate.now(fmt); }
function date_format(d, fmt) { return FastDate.format(d, fmt); }
function today() { return FastDate.today(); }
function date_diffDays(a, b) { return FastDate.diffDays(a, b); }
function age(birth) { return FastDate.age(birth); }

/* ---------------- 文件助手（委托 FastFile） ---------------- */

function file_get_contents(p) { return FastFile.read(p); }
function file_put_contents(p, text) { return FastFile.write(p, text); }
function file_exists(p) { return FastFile.exists(p); }
function file_delete(p) { return FastFile.delete(p); }
function mkdir(p) { return FastFile.mkdir(p); }
%>
