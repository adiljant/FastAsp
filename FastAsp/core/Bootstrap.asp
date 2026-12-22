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
        version: "1.0.0",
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
        entry: "index",
        entryScript: "index.asp",
        baseUrl: "/",
        multiApp: true,
        appDir: "apps",
        viewDir: "Views",
        layout: "layout",
        defaultController: "Index",
        defaultAction: "index",
        controllerKey: "c",
        actionKey: "a",
        groupKey: "g",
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
            var fn = new Function("FastAsp", "F", "Security", "FastModel", "FastDb", "Json", text);
            fn(self, F, Security, FastModel, FastDb, Json);
        }
    }

    /* 加载应用公共函数库 */
    function loadAppCommon(app) {
        var rel = F.joinPath(defaults.appDir, app, "Common", "Function.asp");
        if (!F.fileExists(rel)) return;
        var text = F.readFile(rel);
        var fn = new Function("FastAsp", "F", "Security", "FA_Session", "FA_Cookie", text);
        fn(self, F, Security, FA_Session, FA_Cookie);
    }

    /* 加载控制器文件，返回控制器构造函数 */
    function loadController(route) {
        var ctorName = capitalize(route.controller) + "Controller";
        var rel = F.joinPath(defaults.appDir, route.app, "Controllers", ctorName + ".asp");
        if (!F.fileExists(rel)) return null;
        var text = F.readFile(rel);
        var fn = new Function(
            "FastAsp", "F", "Security", "Validator", "FastController", "FastModel", "FastDb",
            "Json", "FA_Session", "FA_Cookie", "Request", "Response", "Server",
            "var " + ctorName + ";\n" + text + "\nreturn " + ctorName + ";"
        );
        return fn(self, F, Security, Validator, FastController, FastModel, FastDb,
            Json, FA_Session, FA_Cookie, Request, Response, Server);
    }

    function run(options) {
        options = options || {};

        /* 应用物理根目录（core 的上一级） */
        var corePath = Server.MapPath("core/Bootstrap.asp");
        F.setRoot(F.parentDir(corePath));

        /* 合并默认配置 -> 应用配置 -> 入口选项 */
        var appConfig = loadAppConfig(options.app || defaults.app);
        self.config = F.extend({}, defaults, appConfig, options);
        self.config.db = F.extend({}, defaults.db, appConfig.db || {}, options.db || {});
        self.config.upload = F.extend({}, defaults.upload, appConfig.upload || {}, options.upload || {});

        /* 当前入口脚本名 */
        var scriptName = self.requestScriptName();
        self.config.entryScript = scriptName;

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

        /* 数据库连接（配置可用时才连接） */
        if (self.config.db && (self.config.db.connstr || self.config.db.path || self.config.db.server)) {
            try { self.db = new FastDb(self.config.db); } catch (e) { self.db = null; }
        }

        loadAppModels(self.config.app);
        loadAppCommon(self.config.app);

        /* 路由解析 + 分发 */
        var route = self.router.resolve();
        self.config.app = route.app;

        var Ctor = loadController(route);
        if (!Ctor) { FastError.notFound(); return; }

        var ctrl = new Ctor();
        ctrl.beforeAction();

        var action = route.action;
        if (typeof ctrl[action] !== "function") { FastError.notFound(); return; }

        try {
            ctrl[action].apply(ctrl, route.args);
        } catch (ex) {
            FastError.report(ex, "控制器 " + route.controller + " / " + action);
        }

        if (self.db) { try { self.db.close(); } catch (e) { } }
    }

    self.requestScriptName = function () {
        var sn = Request.ServerVariables("SCRIPT_NAME") + "";
        var idx = sn.lastIndexOf("/");
        if (idx >= 0) sn = sn.substring(idx + 1);
        return sn || "index.asp";
    };

    self.run = run;
    return self;
})();
