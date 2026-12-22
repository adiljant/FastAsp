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
