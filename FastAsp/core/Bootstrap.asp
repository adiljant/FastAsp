/* ==========================================================================
 * FastAsp / Bootstrap.asp
 * 框架引导：按依赖顺序加载核心库，装配 Request / Response / Router / View /
 * Uploader / Db / Controller，解析路由并分发到对应控制器动作
 * ========================================================================== */

<!--#include file="Helpers.asp"-->
<!--#include file="Session.asp"-->
<!--#include file="Cookie.asp"-->
<!--#include file="Security.asp"-->
<!--#include file="Json.asp"-->
<!--#include file="Pager.asp"-->
<!--#include file="Log.asp"-->
<!--#include file="Request.asp"-->
<!--#include file="Response.asp"-->
<!--#include file="Upload.asp"-->
<!--#include file="Validate.asp"-->
<!--#include file="Model.asp"-->
<!--#include file="Router.asp"-->
<!--#include file="View.asp"-->
<!--#include file="Controller.asp"-->
<!--#include file="Error.asp"-->

var FastAsp = (function () {

    var self = {
        version: "1.1.0",
        config: {},
        request: null,
        response: null,
        router: null,
        view: null,
        uploader: null,
        db: null,
        models: {}
    };

    var defaults = {
        debug: false,
        charset: "utf-8",
        app: "home",
        defaultApp: "home",
        entry: "index",
        entryScript: "index.asp",
        baseUrl: "/",
        multiApp: true,
        appPrefix: true,
        appDir: "apps",
        viewDir: "Views",
        layout: "layout",
        defaultController: "Index",
        defaultAction: "index",
        controllerKey: "c",
        actionKey: "a",
        groupKey: "g",
        routeMap: {},
        db: {
            type: "ACCESS",
            provider: "Microsoft.Jet.OLEDB.4.0",
            path: "public/data/app.mdb",
            server: "", name: "", user: "", password: "", connstr: ""
        },
        upload: {
            savePath: "public/uploads",
            allowExt: "*",
            maxSize: -1,
            maxFileSize: -1,
            charset: "utf-8",
            overwrite: false,
            randomName: true
        },
        security: { xss: true, csrf: true }
    };

    function capitalize(s) {
        s = String(s || "");
        return s.charAt(0).toUpperCase() + s.substring(1);
    }

    /* 读取应用配置文件（返回对象，覆盖默认配置） */
    function loadAppConfig(app) {
        var rel = F.joinPath(defaults.appDir, app, "Conf", "Config.asp");
        if (!F.fileExists(rel)) return {};
        var text = F.readFile(rel);
        var fn = new Function("F", "return (function(){ var AppConfig = {}; " + text + "; return AppConfig; })();");
        return fn(F) || {};
    }

    /* 自动加载应用 Models 目录下的模型，注册到 FastAsp.models */
    function loadAppModels(app) {
        var dir = F.joinPath(defaults.appDir, app, "Models");
        if (!F.dirExists(dir)) return;
        var files = F.listFiles(dir, ".asp");
        for (var i = 0; i < files.length; i++) {
            var rel = F.joinPath(dir, files[i]);
            var text = F.readFile(rel);
            var fn = new Function("FastAsp", "F", "Security", "FastModel", "FastDb", "FastQuery", "Json", text);
            fn(self, F, Security, FastModel, FastDb, FastQuery, Json);
        }
    }

    /* 加载应用公共函数库 */
    function loadAppCommon(app) {
        var rel = F.joinPath(defaults.appDir, app, "Common", "Function.asp");
        if (!F.fileExists(rel)) return;
        var text = F.readFile(rel);
        var fn = new Function("FastAsp", "F", "Security", "FA_Session", "FA_Cookie", "Log", text);
        fn(self, F, Security, FA_Session, FA_Cookie, Log);
    }

    /* 加载控制器文件，返回控制器构造函数 */
    function loadController(route) {
        var ctorName = capitalize(route.controller) + "Controller";
        var rel = F.joinPath(defaults.appDir, route.app, "Controllers", ctorName + ".asp");
        if (!F.fileExists(rel)) return null;
        var text = F.readFile(rel);
        var fn = new Function(
            "FastAsp", "F", "Security", "Validator", "FastController", "FastModel", "FastDb", "FastQuery",
            "FastPager", "Json", "FA_Session", "FA_Cookie", "Log", "Config", "Request", "Response", "Server",
            "var " + ctorName + ";\n" + text + "\nreturn " + ctorName + ";"
        );
        return fn(self, F, Security, Validator, FastController, FastModel, FastDb, FastQuery,
            FastPager, Json, FA_Session, FA_Cookie, Log, Config, Request, Response, Server);
    }

    /* 动作方法查找（大小写不敏感回落） */
    function findAction(ctrl, action) {
        if (typeof ctrl[action] === "function") return ctrl[action];
        var key;
        for (key in ctrl) {
            if (key.toLowerCase() === String(action).toLowerCase() && typeof ctrl[key] === "function") {
                return ctrl[key];
            }
        }
        return null;
    }

    function run(options) {
        options = options || {};

        /* 应用物理根目录（core 的上一级） */
        var corePath = Server.MapPath("core/Bootstrap.asp");
        F.setRoot(F.parentDir(corePath));

        /* 先合并默认配置与入口选项 */
        self.config = F.extend({}, defaults, options);
        self.config.db = F.extend({}, defaults.db, options.db || {});
        self.config.upload = F.extend({}, defaults.upload, options.upload || {});

        self.config.entryScript = self.requestScriptName();
        Response.Charset = self.config.charset;

        /* 装配核心对象 */
        self.request = new FastRequest();
        self.response = new FastResponse();
        self.router = new FastRouter(self.config, self.request);
        self.view = new FastView(self.config, self.request, self.response, self.router);
        self.uploader = new FastUploader(self.request);
        self.request.uploader = self.uploader;

        /* multipart 请求自动解析上传 */
        var ct = self.request.header("Content-Type").toLowerCase();
        if (ct.indexOf("multipart/form-data") >= 0) {
            self.uploader.parse(self.config.upload);
        }

        /* 先解析路由，确定实际应用 */
        var route = self.router.resolve();
        self.config.app = route.app;

        /* 按实际应用合并配置 */
        var appConfig = loadAppConfig(route.app);
        self.config = F.extend(self.config, appConfig);
        self.config.db = F.extend({}, defaults.db, appConfig.db || {}, options.db || {});
        self.config.upload = F.extend({}, defaults.upload, appConfig.upload || {}, options.upload || {});

        /* 数据库连接（配置可用时才连接） */
        if (self.config.db && (self.config.db.connstr || self.config.db.path || self.config.db.server)) {
            try { self.db = new FastDb(self.config.db); } catch (e) { self.db = null; Log.error("DB 连接失败: " + e.description); }
        }

        loadAppModels(route.app);
        loadAppCommon(route.app);

        var Ctor = loadController(route);
        if (!Ctor) { FastError.notFound(); return; }

        var ctrl = new Ctor();
        ctrl.beforeAction();

        var action = findAction(ctrl, route.action);
        if (!action) { FastError.notFound(); return; }

        try {
            action.apply(ctrl, route.args);
        } catch (ex) {
            FastError.report(ex, "控制器 " + route.controller + " / " + route.action);
        }

        if (self.db) { try { self.db.close(); } catch (e) { } }
    }

    /* 模型工厂：按注册名取模型实例 */
    self.model = function (name) {
        var Ctor = self.models[name];
        if (!Ctor) return null;
        var m = new Ctor();
        if (!m.db) m.db = self.db;
        return m;
    };

    /* 配置读写助手 */
    self.configGet = function (key) { return self.config[key]; };
    self.configSet = function (key, value) { self.config[key] = value; };

    self.requestScriptName = function () {
        var sn = Request.ServerVariables("SCRIPT_NAME") + "";
        var idx = sn.lastIndexOf("/");
        if (idx >= 0) sn = sn.substring(idx + 1);
        return sn || "index.asp";
    };

    self.run = run;
    return self;
})();

/* 全局配置助手：Config("db.type") / Config("debug", true) */
function Config(key, value) {
    if (value === undefined) return FastAsp.configGet(key);
    FastAsp.configSet(key, value);
}
