<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Router.asp
 * 路由解析（ThinkPHP 风格单入口多应用）：
 *   路径：/[应用]/控制器/动作/参数1/参数2 ...
 * 支持 PATH_INFO 美化路径、IIS 重写（HTTP_X_REWRITE_URL / 404 转发）、
 * 查询参数 ?c=Controller&a=action&g=Group；静态路由映射 routeMap
 * ========================================================================== */

function FastRouter(config, request) {
    this.cfg = config;
    this.req = request;
    this.route = {
        app: config.app,
        controller: config.defaultController,
        action: config.defaultAction,
        group: "",
        args: [],
        segments: []
    };
}

/* 取原始路径（优先重写头，其次 PATH_INFO） */
FastRouter.prototype._rawPath = function () {
    var path = this.req.pathInfo();
    if (path && path !== "/") return path;

    var rewrite = this.req.server("HTTP_X_REWRITE_URL");
    if (rewrite) return rewrite;

    /* IIS 404 转发：QUERY_STRING = 404;http://host/path?query */
    var qs = this.req.server("QUERY_STRING");
    if (qs && /^404;https?:\/\//i.test(qs)) {
        var m = qs.match(/^404;https?:\/\/[^\/]+(\/[^?]*)/i);
        if (m) return m[1];
    }
    return "";
};

/* 首段是否为已注册应用目录 */
FastRouter.prototype._isApp = function (name) {
    if (!name) return false;
    var dir = F.joinPath(this.cfg.appDir, name);
    return F.dirExists(dir);
};

FastRouter.prototype.resolve = function () {
    var r = this.route;
    var raw = this._rawPath();
    var segs = [];
    if (raw) {
        raw = raw.replace(/^[a-zA-Z]+:\/\/[^\/]+/, ""); /* 去掉协议域名（404 转发场景） */
        var qpos = raw.indexOf("?");
        if (qpos >= 0) raw = raw.substring(0, qpos);
        segs = raw.replace(/^\/+|\/+$/g, "").split("/");
        if (segs.length === 1 && segs[0] === "") segs = [];
    }

    /* 剥离 URL 后缀（如 /Article/show/3.html），先去后缀再做路由映射 */
    if (segs.length) {
        segs[segs.length - 1] = this._stripSuffix(segs[segs.length - 1]);
    }

    /* 多应用：首段命中应用目录则先消费掉，映射按应用内相对路径匹配 */
    if (this.cfg.multiApp && segs.length && this._isApp(segs[0])) {
        r.app = segs.shift();
    }

    /* 路由映射：先精确匹配，再按 :param 参数化模式匹配。
       routeMap = { "about": "Index/about", "article/:id": "Article/show" } */
    var mapKey = segs.join("/");
    var routeMap = this.cfg.routeMap || {};
    var mapped = null;
    var matchedParams = [];
    if (routeMap[mapKey]) {
        mapped = String(routeMap[mapKey]).split("/");
    } else {
        for (var pat in routeMap) {
            if (!routeMap.hasOwnProperty(pat)) continue;
            var hit = this._matchRoutePattern(pat, segs);
            if (hit) {
                mapped = String(routeMap[pat]).split("/");
                matchedParams = hit;
                break;
            }
        }
    }
    if (mapped) {
        /* 映射值首段仍带应用段时（如 home/article/show），先剥离 */
        if (mapped.length && this.cfg.multiApp && this._isApp(mapped[0])) {
            r.app = mapped.shift();
        }
        /* mapped 前两段为控制器/动作，其后为目标固定参数；路径参数按 :name 顺序补入 */
        var extra = segs.slice(mapped.length);
        segs = mapped.concat(matchedParams, extra);
    }

    /* 控制器 / 分组 / 动作 / 参数 */
    var ck = this.cfg.controllerKey, ak = this.cfg.actionKey, gk = this.cfg.groupKey;

    var queryC = this.req.get(ck);
    var queryA = this.req.get(ak);
    var queryG = this.req.get(gk);

    r.group = queryG || "";
    if (segs.length >= 1 && !queryC) r.controller = this._cleanName(segs[0], this.cfg.defaultController);
    if (segs.length >= 2 && !queryA) r.action = this._cleanName(segs[1], this.cfg.defaultAction);
    if (queryC) r.controller = this._cleanName(queryC, this.cfg.defaultController);
    if (queryA) r.action = this._cleanName(queryA, this.cfg.defaultAction);

    /* 剩余段作为动作参数 */
    var used = (segs.length >= 1 ? 1 : 0) + (segs.length >= 2 ? 1 : 0);
    r.args = segs.slice(used);
    r.segments = segs;

    return r;
};

/* 剥离末尾 URL 后缀（.html/.htm/.json/.xml...） */
FastRouter.prototype._stripSuffix = function (seg) {
    var dot = String(seg).lastIndexOf(".");
    if (dot < 0) return seg;
    var ext = String(seg).substring(dot + 1).toLowerCase();
    var allowed = this.cfg.urlSuffix || "html,htm,shtml,json,xml";
    var list = String(allowed).split(",");
    var i;
    for (i = 0; i < list.length; i++) list[i] = F.trim(list[i]).toLowerCase();
    if (F.inArray(list, ext)) return String(seg).substring(0, dot);
    return seg;
};

/* 参数化路由匹配：模式段 `:name` 匹配任意单段；其余段大小写不敏感相等。
   命中返回按顺序收集的参数数组，未命中返回 null。 */
FastRouter.prototype._matchRoutePattern = function (pat, segs) {
    var pSegs = String(pat).replace(/^\/+|\/+$/g, "").split("/");
    if (pSegs.length !== segs.length) return null;
    var params = [];
    for (var i = 0; i < pSegs.length; i++) {
        var p = pSegs[i];
        if (p.charAt(0) === ":") {
            if (!segs[i]) return null;
            params.push(segs[i]);
        } else if (p.toLowerCase() !== String(segs[i]).toLowerCase()) {
            return null;
        }
    }
    return params;
};

/* 名称白名单：仅字母数字下划线，防止路径穿越 */
FastRouter.prototype._cleanName = function (name, def) {
    name = F.trim(String(name || ""));
    if (!/^\w+$/.test(name)) return def;
    return name;
};

/* 生成 URL：U("Article/show", {id:5}) -> /index.asp/home/article/show/5 */
FastRouter.prototype.buildUrl = function (path, params, entry) {
    var entryScript = entry || this.cfg.entryScript;
    var base = this.cfg.baseUrl + entryScript;

    /* 站点内路径统一补前导斜杠，避免生成相对路径被浏览器按当前目录叠加 */
    if (!/^https?:\/\//i.test(base) && base.charAt(0) !== "/") base = "/" + base;
    /* 折叠 base 内多余斜杠（baseUrl 尾斜杠 + entryScript 首斜杠），保留协议 :// */
    base = base.replace(/([^:])\/\/+/g, "$1/");

    var parts = String(path || "").replace(/^\/+|\/+$/g, "").split("/");
    var segs = [];
    var i;
    for (i = 0; i < parts.length; i++) {
        if (parts[i] !== "") segs.push(parts[i]);
    }

    /* 单入口多应用：自动带上当前应用段（路径首段已是应用名则不重复添加） */
    if (this.cfg.multiApp && this.route.app && this.cfg.appPrefix !== false) {
        if (!segs.length || segs[0].toLowerCase() !== String(this.route.app).toLowerCase()) {
            segs.unshift(this.route.app);
        }
    }

    var qs = [];
    if (params) {
        for (var k in params) {
            if (!params.hasOwnProperty(k)) continue;
            if (segs.length < 4 && params[k] !== undefined && params[k] !== "") {
                segs.push(String(params[k]));
            } else {
                qs.push(encodeURIComponent(k) + "=" + encodeURIComponent(params[k]));
            }
        }
    }

    /* 输出后缀（如配置 urlSuffix: ".html"） */
    var outSuffix = this.cfg.urlSuffixOut || "";
    if (outSuffix && segs.length && String(outSuffix).charAt(0) === ".") {
        segs[segs.length - 1] += outSuffix;
    }

    var url = base;
    if (segs.length) url += "/" + segs.join("/");
    if (qs.length) url += "?" + qs.join("&");
    return url;
};
%>
