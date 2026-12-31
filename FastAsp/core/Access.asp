<%
/* ==========================================================================
 * FastAsp / Access.asp
 * 权限控制组件（参考 FastPHP Access 设计，经典 ASP + JScript 5.8 实现）
 *   - 登录态 / 用户组 / 权限规则（精确 / 前缀通配 / * / | / & / 数组）
 *   - 按动作隔离的 CSRF Token（Session 存储，可一次性消费、有效期）
 *   - IP 黑白名单（精确 / 通配 / CIDR）
 *   - 资源归属判断 checkOwner
 *   - 控制器 authRules 自动鉴权
 *
 * 配置（access 分组，应用 Conf/Config.asp 中 enabled: true 打开）：
 *   access: {
 *     enabled: false, session: "FastAspUser", uid: "uid", group: "group",
 *     guest: "guest", superAdmin: "admin",
 *     groups: { guest: [], user: [], editor: [], admin: ["*"] },
 *     loginUrl: "", denyUrl: "",
 *     token: false, tokenKey: "_token", tokenTtl: 7200, tokenOnce: true,
 *     ipAllow: [], ipDeny: []
 *   }
 * ========================================================================== */

function FastAccess(cfg, request, response, router, db) {
    this.cfg = cfg || {};
    this.req = request;
    this.res = response;
    this.router = router;
    this.db = db || null;            /* FastDb 实例，由 Bootstrap 装配（可空） */
    this._rightsCache = null;        /* 当前请求内按组缓存权限 */
    this._dbAllowIp = [];           /* 数据库组附带的 IP 白名单 */
}

/* ------------------------------ 登录态 ------------------------------ */

FastAccess.prototype._userKey = function () { return this.cfg.session || "FastAspUser"; };

FastAccess.prototype._user = function () {
    var raw = FA_Session(this._userKey());
    if (F.isEmpty(raw)) return null;
    try { return Json.parse(raw); } catch (e) { return null; }
};

/* 登录：写入用户对象（uid / name / group 等）到 Session */
FastAccess.prototype.login = function (user) {
    FA_Session(this._userKey(), Json.stringify(user || {}));
};

/* 退出：清空用户与全部访问令牌 */
FastAccess.prototype.logout = function () {
    this._rightsCache = null;
    this._dbAllowIp = [];
    FA_Session(this._userKey(), null);
    /* 清理所有访问令牌：优先用 Session.keys()（兼容 native / file 两种驱动），
       Enumerator 遍历 Session.Contents 在 file 驱动下无法清掉文件袋中的 token */
    var keys = [];
    try { keys = (typeof FA_Session.keys === "function") ? FA_Session.keys() : []; } catch (e0) { }
    for (var i = 0; i < keys.length; i++) {
        if (String(keys[i]).indexOf("FastAspAccessToken:") === 0) FA_Session(keys[i], null);
    }
    if (!keys.length) {
        try {
            var ks = Session.Contents;
            var e = new Enumerator(ks);
            for (; !e.atEnd(); e.moveNext()) {
                var k = e.item();
                if (String(k).indexOf("FastAspAccessToken:") === 0) FA_Session(k, null);
            }
        } catch (e2) { }
    }
};

FastAccess.prototype.isLogin = function () { return this._user() !== null; };
FastAccess.prototype.user = function () { return this._user() || {}; };
FastAccess.prototype.uid = function () {
    var u = this._user();
    return u && u[this.cfg.uid || "uid"] !== undefined ? u[this.cfg.uid || "uid"] : 0;
};
FastAccess.prototype.group = function () {
    var u = this._user();
    if (!u) return this.cfg.guest || "guest";
    return u[this.cfg.group || "group"] || (this.cfg.guest || "guest");
};
FastAccess.prototype.isSuper = function () { return this.group() === (this.cfg.superAdmin || "admin"); };

/* 权限 / IP 串拆分：逗号或竖线分隔，去空白 */
FastAccess.prototype._parseRights = function (str) {
    var out = [], parts = String(str || "").split(/[,|]/), i;
    for (i = 0; i < parts.length; i++) {
        var p = F.trim(parts[i]);
        if (p) out.push(p);
    }
    return out;
};

/* 数据库用户组表名（含表前缀）；未配 db 返回空串 */
FastAccess.prototype._dbTable = function () {
    var t = this.cfg.db;
    if (!t) return "";
    var prefix = (this.db && this.db.cfg && this.db.cfg.prefix) || "";
    return prefix + t;
};

/* 当前用户组的权限数组：先查数据库用户组表，查不到回落配置 groups */
FastAccess.prototype.rights = function () {
    var g = this.group();
    if (this._rightsCache && this._rightsCache.group === g) return this._rightsCache.rights;

    var rights = [], table = this._dbTable();
    if (table && this.db) {
        try {
            var gName = Security.sqlSafe(g, this.db._type());
            var rs = this.db.query("SELECT rights, allow_ip FROM " + this.db.q(table) + " WHERE name='" + gName + "'");
            var row = this.db.one(rs);
            if (row) {
                rights = this._parseRights(row.rights);
                this._dbAllowIp = this._parseRights(row.allow_ip);
            }
        } catch (e) { Log.error("Access 权限读取失败: " + e.description); }
    }
    if (!rights.length) {
        var groups = this.cfg.groups || {};
        rights = groups[g] || [];
    }
    this._rightsCache = { group: g, rights: rights };
    return rights;
};

/* ------------------------------ 权限判断 ------------------------------ */

/* 单个权限是否被 rights 覆盖：精确 / 前缀通配 / * */
FastAccess.prototype._matchPerm = function (perm, rights) {
    if (!rights || !rights.length) return false;
    var i, r;
    for (i = 0; i < rights.length; i++) {
        r = String(rights[i]);
        if (r === "*") return true;
        if (r === perm) return true;
        if (r.length > 1 && r.charAt(r.length - 1) === "*") {
            var pfx = r.substring(0, r.length - 1);
            if (perm.indexOf(pfx) === 0) return true;
        }
    }
    return false;
};

/* 规则是否满足：a|b 任一；a&b 全部；数组任一；其余精确/通配 */
FastAccess.prototype.can = function (rule) {
    if (rule === null || rule === undefined || rule === "") return true;
    if (!this.isLogin()) return false;
    if (rule === "*") return true;
    if (this.isSuper()) return true;

    var rights = this.rights();

    /* 数组：任一满足 */
    if (F.isArray(rule)) {
        var ai;
        for (ai = 0; ai < rule.length; ai++) {
            if (this._matchPerm(rule[ai], rights)) return true;
        }
        return false;
    }

    var expr = String(rule);
    if (expr.indexOf("&") >= 0) {
        var ands = expr.split("&"), i;
        for (i = 0; i < ands.length; i++) {
            if (!this._matchPerm(F.trim(ands[i]), rights)) return false;
        }
        return true;
    }
    if (expr.indexOf("|") >= 0) {
        var ors = expr.split("|"), oi;
        for (oi = 0; oi < ors.length; oi++) {
            if (this._matchPerm(F.trim(ors[oi]), rights)) return true;
        }
        return false;
    }
    return this._matchPerm(expr, rights);
};

/* 只返回布尔，不终止请求（模板 / 菜单里用） */
FastAccess.prototype.auth = function (rule) { return this.can(rule); };

/* 拒绝：Ajax / JSON 返回 401/403 JSON；页面跳 loginUrl / denyUrl，否则结束响应 */
FastAccess.prototype.deny = function (status, msg) {
    if (this.req.isAjax() || this.req.isJson()) {
        this.res.json({ code: status, msg: msg, data: null }, status);
        return false;
    }
    var url = status === 401 ? this.cfg.loginUrl : this.cfg.denyUrl;
    if (url) {
        this.res.redirect(url);
        return false;   /* redirect 后立即终止，避免再写响应体导致重复输出 */
    }
    this.res.status(status === 401 ? "401 Unauthorized" : "403 Forbidden");
    this.res.write(Security.htmlEncode(msg || "无权限访问"));
    this.res.end();
    return false;
};

/* 校验权限，不通过则终止请求 */
FastAccess.prototype.check = function (rule, msg) {
    if (this.can(rule)) return true;
    if (!this.isLogin()) return this.deny(401, msg || "请先登录");
    return this.deny(403, msg || "您没有操作权限");
};

/* 资源归属：超级组放行；本人放行；拥有 allPerm（如 post.edit.all）放行；否则拒绝 */
FastAccess.prototype.checkOwner = function (ownerId, msg, allPerm) {
    if (this.isSuper()) return true;
    if (String(this.uid()) === String(ownerId)) return true;
    if (allPerm && this._matchPerm(allPerm, this.rights())) return true;
    return this.deny(403, msg || "不能操作他人的资源");
};

/* ------------------------------ 控制器规则 ------------------------------ */

/* 按控制器声明的 authRules 守卫当前动作：
 * rules 可为 "*"（简写，等价 { "*": "*" }）、false（整体放行）、
 * { action: 规则 / false / "*" }；匹配顺序：动作名 -> "*" -> 放行 */
FastAccess.prototype.guardRules = function (rules, action) {
    if (rules === null || rules === undefined) return true;
    if (rules === false) return true;
    if (typeof rules === "string" || rules === true) rules = { "*": "*" };

    var target = String(action || "").toLowerCase();
    var rule, k;
    for (k in rules) {
        if (!rules.hasOwnProperty(k)) continue;
        if (String(k).toLowerCase() === target) { rule = rules[k]; break; }
    }
    if (rule === undefined && rules["*"] !== undefined) rule = rules["*"];
    if (rule === undefined || rule === null) return true;
    if (rule === false) return true;
    if (rule === "*") return this.check("*", "请先登录");
    return this.check(rule, "您没有操作权限");
};

/* ------------------------------ CSRF Token ------------------------------ */

FastAccess.prototype._tokenKey = function (action) {
    return "FastAspAccessToken:" + (action || "default");
};

FastAccess.prototype._tokenStore = function (action) {
    var raw = FA_Session(this._tokenKey(action));
    if (F.isEmpty(raw)) return null;
    try { return Json.parse(raw); } catch (e) { return null; }
};

/* 取（或生成）某动作的令牌 */
FastAccess.prototype.token = function (action) {
    action = action || "default";
    var now = new Date().getTime();
    var store = this._tokenStore(action);
    if (store && store.token && store.expire > now) return store.token;
    var t = F.randomStr(16) + F.randomNum(6);
    var ttl = (this.cfg.tokenTtl || 7200) * 1000;
    FA_Session(this._tokenKey(action), Json.stringify({ token: t, expire: now + ttl }));
    return t;
};

/* 表单隐藏域 */
FastAccess.prototype.tokenField = function (action) {
    var key = this.cfg.tokenKey || "_token";
    return '<input type="hidden" name="' + key + '" value="' +
        Security.htmlEncode(this.token(action)) + '" />';
};

/* 校验令牌：取表单 tokenKey 或 X-CSRF-Token / X-Token 请求头；一次性则消费 */
FastAccess.prototype.checkToken = function (action) {
    action = action || "default";
    var sent = this.req.param(this.cfg.tokenKey || "_token") ||
        this.req.header("X-CSRF-Token") || this.req.header("X-Token");
    var store = this._tokenStore(action);
    var now = new Date().getTime();
    if (!store || !store.token || F.isEmpty(sent)) return false;
    if (store.expire < now) return false;
    var ok = (typeof Hash !== "undefined" && Hash.hashEqual) ? Hash.hashEqual(store.token, sent) : (String(store.token) === String(sent));
    if (ok && this.cfg.tokenOnce !== false) FA_Session(this._tokenKey(action), null);
    return ok;
};

/* ------------------------------ IP 限制 ------------------------------ */

FastAccess.prototype._ipMatch = function (ip, pattern) {
    if (!pattern) return false;
    ip = String(ip);
    pattern = String(pattern);

    /* CIDR：10.0.0.0/8 */
    if (pattern.indexOf("/") > 0) {
        var parts = pattern.split("/");
        var base = parts[0], bits = parseInt(parts[1], 10);
        if (isNaN(bits)) return false;
        var a = ip.split("."), b = base.split(".");
        if (a.length !== 4 || b.length !== 4) return false;
        var mask = Math.floor(bits / 8), i;
        for (i = 0; i < mask; i++) { if (a[i] !== b[i]) return false; }
        if (bits % 8 !== 0) {
            var shift = 8 - (bits % 8);
            if ((Number(a[mask]) >> shift) !== (Number(b[mask]) >> shift)) return false;
        }
        return true;
    }

    /* 通配：192.168.*（* 匹配其后任意网段字符） */
    if (pattern.indexOf("*") >= 0) {
        var rx = "^" + pattern.replace(/\./g, "\\.").replace(/\*/g, ".*") + "$";
        return new RegExp(rx).test(ip);
    }
    return ip === pattern;
};

/* 检查 IP：先黑名单，后白名单（白名单非空即只允许名单内） */
FastAccess.prototype.checkIp = function () {
    var ip = this.req.ip();
    var deny = this.cfg.ipDeny || [], i;
    var allow = (this.cfg.ipAllow || []).concat(this._dbAllowIp);
    this.rights();   /* 触发组权限与数据库 allow_ip 读取 */
    for (i = 0; i < deny.length; i++) {
        if (this._ipMatch(ip, deny[i])) return this.deny(403, "IP 已被禁止访问");
    }
    if (allow.length) {
        for (i = 0; i < allow.length; i++) {
            if (this._ipMatch(ip, allow[i])) return true;
        }
        return this.deny(403, "IP 不在允许范围内");
    }
    return true;
};
%>
