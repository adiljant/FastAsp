<!--#include file="Helpers.asp"-->
<!--#include file="Session.asp"-->
<!--#include file="Cookie.asp"-->
<!--#include file="Security.asp"-->
<!--#include file="Hash.asp"-->
<!--#include file="Json.asp"-->
<!--#include file="Pager.asp"-->
<!--#include file="Log.asp"-->
<!--#include file="Cache.asp"-->
<!--#include file="Date.asp"-->
<!--#include file="File.asp"-->
<!--#include file="Image.asp"-->
<!--#include file="Str.asp"-->
<!--#include file="Arr.asp"-->
<!--#include file="Throttle.asp"-->
<!--#include file="Captcha.asp"-->
<!--#include file="Request.asp"-->
<!--#include file="Response.asp"-->
<!--#include file="Upload.asp"-->
<!--#include file="Validate.asp"-->
<!--#include file="Access.asp"-->
<!--#include file="Model.asp"-->
<!--#include file="Collection.asp"-->
<!--#include file="Router.asp"-->
<!--#include file="View.asp"-->
<!--#include file="Controller.asp"-->
<!--#include file="Functions.asp"-->
<!--#include file="Error.asp"-->
<%
/* ==========================================================================
 * FastAsp / Bootstrap.asp
 * 框架引导：按依赖顺序加载核心库，装配 Request / Response / Router / View /
 * Uploader / Cache / Captcha / Db / Controller，解析路由并分发到对应控制器动作
 * 配置参考 ThinkPHP：database / route / view / upload / cache / session /
 * cookie / captcha / security / log / access 分组，另保留常用扁平键兼容旧写法
 * ========================================================================== */


var FastAsp = (function () {

    var self = {
        version: "1.3.0",
        config: {},
        request: null,
        response: null,
        router: null,
        view: null,
        uploader: null,
        db: null,
        access: null,
        models: {},
        validators: {},
        modules: {}
    };

    /* ThinkPHP 风格默认配置（分组 + 常用扁平键） */
    var defaults = {
        /* 应用 / 路由扁平项 */
        debug: false,
        charset: "utf-8",
        app: "home",
        defaultApp: "home",
        defaultController: "Index",
        defaultAction: "index",
        multiApp: true,
        appPrefix: true,
        fixedApp: false,        /* 入口固定绑定了应用（run({app})）；生成 URL 不再重复应用段 */
        hideEntry: false,       /* 隐藏入口脚本名：生成 URL 不带 .asp 入口，依赖服务器重写分发 */
        baseUrl: "",            /* URL 生成前缀（子目录部署时填 "/subdir"），根站留空 */
        appDir: "apps",
        viewDir: "Views",
        defaultLayout: null,
        controllerKey: "c",
        actionKey: "a",
        groupKey: "g",
        routeMap: {},
        urlSuffix: "",        /* 允许剥离的后缀，逗号分隔；空为 html/htm/shtml/json/xml */
        urlSuffixOut: "",     /* 生成 URL 时追加的后缀，如 ".html" */
        pageMode: "query",    /* 分页地址形态：query（?page=2）/ path（/index/page/2.html）/ dash（/index-page-2.html） */
        pageKey: "page",      /* 路径分页段名：path 模式为独立段，dash 模式为 -page- 连接符 */
        trustRewriteHeader: false, /* 是否采信客户端 X-Rewrite-URL 头（默认 false，防伪造路由） */

        database: {
            type: "ACCESS",
            provider: "Microsoft.ACE.OLEDB.12.0",
            path: "public/data/fastasp.mdb",
            server: "", name: "", user: "", password: "", connstr: "",
            driver: "MySQL ODBC 8.0 Driver",
            prefix: "", pk: "id"
        },
        view: { layout: null, layoutDir: "", contentName: "__content" },
        upload: {
            savePath: "public/uploads",
            allowExt: "jpg,png,gif,bmp,webp",  /* 默认收紧为图片；需要更多类型请在应用配置显式放开 */
            maxSize: -1,
            maxFileSize: -1,
            charset: "utf-8",
            overwrite: false,
            randomName: true
        },
        cache: { driver: "file", path: "public/cache", prefix: "fa_", ttl: 3600 },
        session: { driver: "native", path: "public/session", prefix: "", cookie: "FA_SID", expire: 1440 },
        cookie: {},
        captcha: {
            length: 4, width: 120, height: 40,
            charset: "ABCDEFGHJKLMNPQRSTUVWXYZ23456789",
            sessionKey: "FastAspCaptcha", expire: 600
        },
        security: { xss: true, csrf: true, trustedProxies: [] },
        throttle: { enabled: false, globalMax: 120, window: 60, ipMax: 600 },
        log: {
            enabled: true,          /* 日志总开关；false 时全部不落盘 */
            driver: "file",         /* 预留：file 文件型（当前唯一驱动） */
            path: "public/logs",    /* 日志目录（相对站点根） */
            level: "debug",         /* 阈值：debug < info < warn < error；低于阈值不写 */
            dateFormat: "yyyyMMdd", /* 文件名日期格式 */
            fileFormat: "{date}.log"/* 文件名占位 {date}；可按通道如 "{date}.error.log" */
        },
        access: {
            enabled: false,          /* 应用配置中打开权限控制 */
            session: "FastAspUser",  /* 登录用户存放的会话键 */
            uid: "uid",
            group: "group",
            guest: "guest",
            superAdmin: "admin",
            db: "",                  /* 用户组表名；配了则按组名查库取权限，查不到回落 groups */
            groups: { guest: [], user: [], editor: [], admin: ["*"] },
            loginUrl: "",
            denyUrl: "",
            token: false,
            tokenKey: "_token",
            tokenTtl: 7200,
            tokenOnce: true,
            ipAllow: [],
            ipDeny: []
        }
    };

    function capitalize(s) {
        s = String(s || "");
        return s.charAt(0).toUpperCase() + s.substring(1);
    }

    /* 合并配置：可传多份来源，后者覆盖前者；分组深度覆盖，兼容旧版扁平键（db / layout 等）
       典型调用：mergeConfig(commonConfig, options, appConfig, routeCfg)
       优先级：core 默认值 < 公共配置 < 入口 options < 应用配置 < route.asp */
    function mergeConfig() {
        var raws = [].slice.call(arguments), raw, cfg = Json.parse(Json.stringify(defaults));
        var groups = ["database", "view", "upload", "cache", "session", "cookie", "captcha", "security", "log", "access", "throttle", "adminAuth"];
        var routeKeys = ["controllerKey", "actionKey", "groupKey", "routeMap", "urlSuffix", "urlSuffixOut", "hideEntry", "trustRewriteHeader", "pageMode", "pageKey"];
        var scalars = ["debug", "charset", "app", "defaultApp", "defaultController", "defaultAction",
            "multiApp", "appPrefix", "hideEntry", "appDir", "viewDir", "defaultLayout",
            "controllerKey", "actionKey", "groupKey", "routeMap", "urlSuffix", "urlSuffixOut", "trustRewriteHeader", "pageMode", "pageKey"];
        var i, j, g, k;
        for (i = 0; i < raws.length; i++) {
            raw = raws[i] || {};
            for (j = 0; j < groups.length; j++) {
                g = groups[j];
                if (raw[g]) cfg[g] = F.extend({}, cfg[g], raw[g]);
            }
        }
        /* route 分组 -> 扁平路由键 */
        for (i = 0; i < raws.length; i++) {
            raw = raws[i] || {};
            if (raw.route) {
                for (j = 0; j < routeKeys.length; j++) {
                    if (raw.route[routeKeys[j]] !== undefined) cfg[routeKeys[j]] = raw.route[routeKeys[j]];
                }
            }
        }
        /* 旧版兼容：db -> database */
        for (i = 0; i < raws.length; i++) {
            raw = raws[i] || {};
            if (raw.db) cfg.database = F.extend({}, cfg.database, raw.db);
        }
        /* 旧版兼容：扁平 layout -> view.layout */
        for (i = 0; i < raws.length; i++) {
            raw = raws[i] || {};
            if (raw.layout !== undefined) cfg.view.layout = raw.layout;
        }

        /* 扁平标量覆盖 */
        for (i = 0; i < raws.length; i++) {
            raw = raws[i] || {};
            for (j = 0; j < scalars.length; j++) {
                k = scalars[j];
                if (raw[k] !== undefined) cfg[k] = raw[k];
            }
        }

        /* 兼容镜像：db / layout 指向分组 */
        cfg.db = cfg.database;
        cfg.layout = cfg.view.layout;
        return cfg;
    }

    /* 读取公共配置 apps/config/common.asp（跨应用共享的分组，如数据库 / 验证码 / 日志） */
    function loadCommonConfig() {
        var rel = F.joinPath(defaults.appDir, "config", "common.asp");
        if (!F.fileExists(rel)) return {};
        var text = F.readFile(rel);
        var fn = new Function("F", "return (function(){ var CommonConfig = {}; " + text + "; return CommonConfig; })();");
        return fn(F) || {};
    }

    /* 读取应用配置文件（返回对象，覆盖默认配置） */
    function loadAppConfig(app) {
        var rel = F.joinPath(defaults.appDir, app, "Conf", "Config.asp");
        if (!F.fileExists(rel)) return {};
        var text = F.readFile(rel);
        var fn = new Function("F", "return (function(){ var AppConfig = {}; " + text + "; return AppConfig; })();");
        return fn(F) || {};
    }

    /* 读取应用独立路由文件 apps/<app>/route.asp（返回路由规则对象）。
       支持扁平写法（routeMap/controllerKey/...）或包在 route: {} 内；
       路由文件可选，缺省时回落 Config.asp 内的 route 段。 */
    function loadAppRoute(app) {
        var rel = F.joinPath(defaults.appDir, app, "route.asp");
        if (!F.fileExists(rel)) return {};
        var text = F.readFile(rel);
        var fn = new Function("F", "return (function(){ var RouteConfig = {}; " + text + "; return RouteConfig; })();");
        var raw = fn(F) || {};
        if (raw.route && typeof raw.route === "object") return raw.route;
        return raw;
    }

    /* 模块依赖注入表：模块 / 扩展可按名取用核心对象 */
    function moduleDeps() {
        return {
            FastAsp: self, F: F, Security: Security, Json: Json, Cache: Cache,
            Log: Log, FA_Session: FA_Session, FA_Cookie: FA_Cookie, Captcha: Captcha,
            FastModel: FastModel, FastDb: FastDb, FastQuery: FastQuery,
            FastCollection: FastCollection, FastThrottle: FastThrottle, Config: Config,
            FastAccess: FastAccess, Hash: Hash,
            FastDate: FastDate, FastFile: FastFile, FastImage: FastImage, FastStr: FastStr, FastArr: FastArr
        };
    }

    /* 读取并执行一个模块文件；exports 为模块导出对象，返回 exports */
    function evalModule(rel, extraDeps) {
        var text = F.readFile(rel);
        var deps = moduleDeps();
        if (extraDeps) {
            var x;
            for (x in extraDeps) { if (extraDeps.hasOwnProperty(x)) deps[x] = extraDeps[x]; }
        }
        var names = [], values = [], k;
        for (k in deps) {
            if (deps.hasOwnProperty(k)) { names.push(k); values.push(deps[k]); }
        }
        var exportsObj = {};
        names.push("exports");
        values.push(exportsObj);
        var fn = new Function(names.join(","), text);
        fn.apply(null, values);
        return exportsObj;
    }

    /* 加载目录下全部 .asp 模块；返回 模块名 -> exports 映射 */
    function loadModules(dir, extraDeps) {
        var out = {};
        if (!F.dirExists(dir)) return out;
        var files = F.listFiles(dir, ".asp");
        for (var i = 0; i < files.length; i++) {
            var rel = F.joinPath(dir, files[i]);
            var name = files[i].replace(/\.asp$/i, "");
            try { out[name] = evalModule(rel, extraDeps); }
            catch (e) { Log.error("模块加载失败 " + rel + ": " + e.description); }
        }
        return out;
    }

    /* 自动加载应用 Models 目录下的模型，注册到 FastAsp.models */
    function loadAppModels(app) {
        var dir = F.joinPath(defaults.appDir, app, "Models");
        if (!F.dirExists(dir)) return;
        var files = F.listFiles(dir, ".asp");
        for (var i = 0; i < files.length; i++) {
            var rel = F.joinPath(dir, files[i]);
            var text = F.readFile(rel);
            var fn = new Function("FastAsp", "F", "Security", "FastModel", "FastDb", "FastQuery", "FastCollection", "Json", "Cache", "Config", text);
            fn(self, F, Security, FastModel, FastDb, FastQuery, FastCollection, Json, Cache, Config);
        }
    }

    /* 自动加载应用 Validate 目录下的验证器，注册到 FastAsp.validators */
    function loadAppValidates(app) {
        var dir = F.joinPath(defaults.appDir, app, "Validate");
        if (!F.dirExists(dir)) return;
        var files = F.listFiles(dir, ".asp");
        for (var i = 0; i < files.length; i++) {
            var rel = F.joinPath(dir, files[i]);
            var text = F.readFile(rel);
            var fn = new Function("FastAsp", "F", "Security", "Validator", "Config", text);
            fn(self, F, Security, Validator, Config);
        }
    }

    /* 加载应用 Common/ 目录下全部模块（公共函数 / 服务），并入 FastAsp.modules */
    function loadAppCommon(app) {
        var dir = F.joinPath(defaults.appDir, app, "Common");
        var mods = loadModules(dir);
        for (var k in mods) { if (mods.hasOwnProperty(k)) self.modules[k] = mods[k]; }
    }

    /* 加载框架级 extensions/ 目录下全部扩展模块，并入 FastAsp.modules */
    function loadExtensions() {
        var mods = loadModules("extensions");
        for (var k in mods) { if (mods.hasOwnProperty(k)) self.modules[k] = mods[k]; }
    }

    /* 加载控制器文件，返回控制器构造函数 */
    function loadController(route) {
        var ctorName = capitalize(route.controller) + "Controller";
        var rel = F.joinPath(defaults.appDir, route.app, "Controllers", ctorName + ".asp");
        if (!F.fileExists(rel)) return null;
        var text = F.readFile(rel);
        var fn = new Function(
            "FastAsp", "F", "Security", "Hash", "Validator", "FastController", "FastAuthController", "FastAccess", "FastModel", "FastDb", "FastQuery", "FastCollection",
            "FastDate", "FastFile", "FastImage", "FastStr", "FastArr",
            "FastPager", "Json", "FA_Session", "FA_Cookie", "Log", "Cache", "Captcha", "FastThrottle", "Config",
            "session", "cookie", "input", "url", "dump",
            "isset", "empty", "is_null", "is_array", "is_object", "is_string", "is_bool",
            "is_number", "is_numeric", "is_scalar", "in_array", "count", "array_key_exists", "value",
            "trim", "ltrim", "rtrim", "strtolower", "strtoupper", "ucfirst", "strlen", "substr",
            "str_replace", "strpos", "explode", "implode", "join", "array_keys", "array_unique",
            "is_email", "is_url", "is_mobile", "is_alpha",
            "captcha_check", "Request", "Response", "Server",
            "var " + ctorName + ";\n" + text + "\nreturn " + ctorName + ";"
        );
        return fn(self, F, Security, Hash, Validator, FastController, FastAuthController, FastAccess, FastModel, FastDb, FastQuery, FastCollection,
            FastDate, FastFile, FastImage, FastStr, FastArr,
            FastPager, Json, FA_Session, FA_Cookie, Log, Cache, Captcha, FastThrottle, Config,
            FA_Session, FA_Cookie,
            function (n, d) { return self.request ? self.request.param(n, d) : ""; },
            function (p, pr) { return self.router ? self.router.buildUrl(p, pr) : "#"; },
            F.dump,
            isset, empty, is_null, is_array, is_object, is_string, is_bool,
            is_number, is_numeric, is_scalar, in_array, count, array_key_exists, value,
            trim, ltrim, rtrim, strtolower, strtoupper, ucfirst, strlen, substr,
            str_replace, strpos, explode, implode, join, array_keys, array_unique,
            is_email, is_url, is_mobile, is_alpha,
            Captcha.check, Request, Response, Server);
    }

    /* 动作方法查找（大小写不敏感回落）；
       拒绝基类保留动作（session/cookie/redirect/display/config/model 等），
       避免框架能力被当作 URL 动作暴露（造成会话写入、开放重定向等越权） */
    function findAction(ctrl, action) {
        var name = String(action || "");
        if (!name || !/^[A-Za-z][A-Za-z0-9_]*$/.test(name)) return null;
        if (typeof FastController !== "undefined" && FastController.isReservedActionName &&
            FastController.isReservedActionName(name)) return null;
        if (typeof ctrl[name] === "function") return ctrl[name];
        var key;
        for (key in ctrl) {
            if (key === "constructor" || key === "prototype") continue;
            if (key.toLowerCase() === name.toLowerCase() && typeof ctrl[key] === "function") {
                if (typeof FastController !== "undefined" && FastController.isReservedActionName &&
                    FastController.isReservedActionName(key)) return null;
                return ctrl[key];
            }
        }
        return null;
    }

    /* 写操作（POST/PUT/DELETE）CSRF 校验：优先 Access 按动作隔离令牌，
       其次 Security 全局令牌；校验失败返回 false（已输出响应） */
    function checkWriteCsrf(access, req, res, route) {
        var m = req.method().toUpperCase();
        if (m !== "POST" && m !== "PUT" && m !== "PATCH" && m !== "DELETE") return true;
        var cfg = FastAsp.config.security || {};
        if (cfg.csrf === false) return true;
        try {
            if (access && access.cfg.enabled && access.cfg.token) {
                if (access.checkToken(route.controller + "/" + route.action)) return true;
                res.status(403);
                res.json({ code: 403, msg: "表单令牌校验失败，请刷新页面重试", data: null }, 403);
                return false;
            }
            /* 表单/查询串 token，或 JSON 写请求常用的 X-CSRF-Token / X-Token 请求头 */
            var tok = req.param("_csrf") || req.header("X-CSRF-Token") || req.header("X-Token");
            if (Security.checkCsrf(tok)) return true;
            res.status(403);
            res.json({ code: 403, msg: "CSRF 校验失败，请刷新页面重试", data: null }, 403);
            return false;
        } catch (e) {
            res.status(403);
            res.json({ code: 403, msg: "CSRF 校验失败，请刷新页面重试", data: null }, 403);
            return false;
        }
    }

    /* IP 限制：access.enabled 时按 ipAllow/ipDeny 拦截 */
    function checkAccessIp(access) {
        if (!access || !access.cfg || !access.cfg.enabled) return true;
        try {
            return access.checkIp() !== false;
        } catch (e) {
            Log.error("Access IP 校验异常: " + e.description);
            return false;
        }
    }

    /* 全局限流（throttle.enabled 时） */
    function checkThrottle() {
        var t = FastAsp.config.throttle;
        if (!t || !t.enabled) return true;
        var key = "global";
        try {
            if (!FastThrottle.check(key, t.globalMax || 120, t.window || 60)) {
                FastAsp.response.status(429);
                FastAsp.response.json({ code: 429, msg: "请求过于频繁，请稍后再试", data: null }, 429);
                return false;
            }
        } catch (e) { Log.error("限流异常: " + e.description); }
        return true;
    }

    function run(options) {
        options = options || {};

        /* 应用物理根目录（core 的上一级）：corePath 指向 core/Bootstrap.asp，
           第一次上跳得到 core 目录，第二次上跳得到站点根 */
        var corePath = Server.MapPath("core/Bootstrap.asp");
        F.setRoot(F.parentDir(F.parentDir(corePath)));

        /* 先按默认配置解析路由，确定实际应用（预路由） */
        var commonConfig = loadCommonConfig();
        var preRouter = new FastRouter(mergeConfig(commonConfig, options), new FastRequest());
        var route = preRouter.resolve();

        /* 按实际应用合并配置；公共配置 < 应用配置，route.asp 独立路由文件最后合并，优先级最高 */
        var appConfig = loadAppConfig(route.app);
        var routeCfg = loadAppRoute(route.app);
        self.config = mergeConfig(commonConfig, options, appConfig, routeCfg);
        self.config.app = route.app;
        self.config.fixedApp = !!options.app; /* 入口固定绑定应用：URL 不再重复应用段 */
        self.config.entryScript = self.requestScriptName();

        Response.Charset = self.config.charset;

        /* 装配核心对象 */
        self.request = new FastRequest();
        self.response = new FastResponse();
        self.router = new FastRouter(self.config, self.request);
        self.access = new FastAccess(self.config.access, self.request, self.response, self.router);
        self.view = new FastView(self.config, self.request, self.response, self.router);
        self.view.access = self.access;
        self.uploader = new FastUploader(self.request);
        self.request.uploader = self.uploader;

        /* 先做全局限流 / IP 限制 / IP 限流，再解析 multipart 上传，防未授权大包耗尽内存 */
        if (!checkThrottle()) return;
        if (!checkAccessIp(self.access)) return;
        if (self.config.throttle && self.config.throttle.enabled) {
            try {
                if (!FastThrottle.check("ip:" + self.request.ip(),
                    self.config.throttle.ipMax || 600, self.config.throttle.window || 60)) {
                    self.response.status(429);
                    self.response.json({ code: 429, msg: "访问过于频繁，请稍后再试", data: null }, 429);
                    return;
                }
            } catch (e) { Log.error("IP 限流异常: " + e.description); }
        }

        /* multipart 请求自动解析上传（异常不中断，交由控制器判定 up.error） */
        var ct = self.request.header("Content-Type").toLowerCase();
        if (ct.indexOf("multipart/form-data") >= 0) {
            try {
                self.uploader.parse(self.config.upload);
            } catch (e) {
                self.uploader.error = "上传解析失败：" + e.description;
                Log.error("上传解析异常: " + e.description);
            }
        }

        /* 重新基于真实请求解析路由 */
        route = self.router.resolve();
        self.config.app = route.app;

        /* 数据库连接（配置可用时才连接） */
        var dbCfg = self.config.database;
        if (dbCfg && (dbCfg.connstr || dbCfg.path || dbCfg.server)) {
            try { self.db = new FastDb(dbCfg); } catch (e) { self.db = null; Log.error("DB 连接失败: " + e.description); }
        }
        if (self.access) self.access.db = self.db;

        loadAppModels(route.app);
        loadAppValidates(route.app);
        loadExtensions();
        loadAppCommon(route.app);

        var Ctor = loadController(route);
        if (!Ctor) { cleanup(); FastError.notFound(); return; }

        /* 写操作 CSRF 中间件（已于 multipart 解析后执行，可读取表单内令牌） */
        if (!checkWriteCsrf(self.access, self.request, self.response, route)) { cleanup(); return; }

        var ctrl = null;
        try {
            ctrl = new Ctor();
            ctrl.beforeAction();
        } catch (ex) {
            FastError.report(ex, "控制器装配/前置处理");
            return;
        }

        var action = findAction(ctrl, route.action);
        if (!action) { FastError.notFound(); return; }

        try {
            action.apply(ctrl, route.args);
        } catch (ex) {
            FastError.report(ex, "动作 " + route.app + "/" + route.controller + "/" + route.action);
        }

        cleanup();
    }

    function cleanup() {
        if (self.uploader && self.uploader.close) { try { self.uploader.close(); } catch (eU) { } }
        if (self.db) { try { self.db.close(); } catch (eD) { } self.db = null; }
    }

    /* 模型工厂：按注册名取模型实例 */
    self.model = function (name) {
        var Ctor = self.models[name];
        if (!Ctor) return null;
        var m = new Ctor();
        if (!m.db) m.db = self.db;
        return m;
    };

    /* 模块按需加载：require("模块名") -> 模块 exports；先查 extensions/，再查应用 Common/ */
    self.require = function (name) {
        if (self.modules[name]) return self.modules[name];
        var candidates = [
            F.joinPath("extensions", name + ".asp"),
            F.joinPath(defaults.appDir, self.config.app, "Common", name + ".asp")
        ];
        var i, rel = "";
        for (i = 0; i < candidates.length; i++) {
            if (F.fileExists(candidates[i])) { rel = candidates[i]; break; }
        }
        if (!rel && F.fileExists(name)) rel = name;
        if (!rel) throw new Error("模块不存在: " + name);
        var exp = evalModule(rel);
        self.modules[name] = exp;
        return exp;
    };

    /* 对象深度合并（src 覆盖 dest，返回 dest） */
    function deepMerge(dest, src) {
        var k;
        for (k in src) {
            if (!src.hasOwnProperty(k)) continue;
            var sv = src[k];
            if (sv !== null && typeof sv === "object" && !F.isArray(sv) &&
                dest[k] !== null && dest[k] !== undefined && typeof dest[k] === "object" && !F.isArray(dest[k])) {
                deepMerge(dest[k], sv);
            } else {
                dest[k] = sv;
            }
        }
        return dest;
    }

    /* 配置读取：Config() 全量 / Config("db") 整段 / Config("db.host") 单项 */
    self.configGet = function (key) {
        if (key === undefined || key === null || key === "") return self.config;
        var parts = String(key).split("."), o = self.config, i;
        for (i = 0; i < parts.length; i++) {
            if (o === null || o === undefined) return undefined;
            o = o[parts[i]];
        }
        return o;
    };

    /* 配置写入：
     * Config("debug", true)            顶层标量
     * Config("database", { port: 3307 })  整段对象深度合并
     * Config("database.port", 3307)    点号标量
     * Config("database", { ... })      点号路径对象深度合并
     */
    self.configSet = function (key, value) {
        var parts = String(key).split("."), o = self.config, i;
        for (i = 0; i < parts.length - 1; i++) {
            if (o[parts[i]] === null || o[parts[i]] === undefined || typeof o[parts[i]] !== "object") o[parts[i]] = {};
            o = o[parts[i]];
        }
        var last = parts[parts.length - 1];
        if (value !== null && typeof value === "object" && !F.isArray(value)) {
            if (o[last] === null || o[last] === undefined || typeof o[last] !== "object" || F.isArray(o[last])) o[last] = {};
            deepMerge(o[last], value);
        } else {
            o[last] = value;
        }
    };

    self.requestScriptName = function () {
        var sn = Request.ServerVariables("SCRIPT_NAME") + "";
        /* 去掉协议域名（404 转发等极端场景），保留站点内完整入口路径 */
        sn = sn.replace(/^[a-zA-Z]+:\/\/[^\/]+/, "");
        if (!sn) sn = "/index.asp";
        if (sn.charAt(0) !== "/") sn = "/" + sn;
        return sn;
    };

    self.run = run;
    return self;
})();

/* 全局配置助手：
 * Config()                  全量配置
 * Config("db") / Config("db.host") 读取
 * Config("debug", true)     写标量
 * Config("db", { port: 3307 }) 整段深度合并
 * Config("db.host", "x")    点号写
 * Config({ "debug": true, "db.port": 3307 }) 批量写入
 */
function Config(key, value) {
    /* 批量写入：第一个参数为对象 */
    if (key !== null && typeof key === "object" && !F.isArray(key)) {
        var k;
        for (k in key) {
            if (key.hasOwnProperty(k)) FastAsp.configSet(k, key[k]);
        }
        return;
    }
    if (value === undefined) return FastAsp.configGet(key);
    FastAsp.configSet(key, value);
}
%>
