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
