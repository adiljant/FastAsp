<%
/* ==========================================================================
 * FastAsp / Router.asp
 * 路由解析（ThinkPHP 风格单入口多应用）：
 *   路径：/[应用]/控制器/动作/参数1/参数2 ...
 * 支持 PATH_INFO 美化路径、IIS 重写（HTTP_X_REWRITE_URL / 404 转发）、
 * 查询参数 ?c=Controller&a=action&g=Group；静态路由映射 routeMap
 * 分页地址形态由 route.pageMode 控制：
 *   query（默认）?page=N ；path → /控制器/动作/page/N.html ；dash → /控制器/动作-page-N.html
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
        segments: [],
        page: 0
    };
}

/* 分页路径段名（route.pageKey，默认 page；仅允许单词字符，防正则注入） */
FastRouter.prototype._pageKey = function () {
    var k = String((this.cfg && this.cfg.pageKey) || "page").toLowerCase();
    if (!/^\w+$/.test(k)) k = "page";
    return k;
};

/* 取原始路径（优先 PATH_INFO，其次服务端重写头，再回退 REQUEST_URI / 404 转发）。
   安全：客户端可伪造的 X-Rewrite-URL 请求头不再无条件采信（会被用来绕过入口脚本绑定）；
   仅当配置 route.trustRewriteHeader=true（明确有可信前置重写组件时）才读取。 */
FastRouter.prototype._rawPath = function () {
    var sn = this.req.server("SCRIPT_NAME");
    var path = this.req.pathInfo();
    /* 内部重写后 PATH_INFO 可能只等于入口脚本名（无附加路径），此时视为空路径 */
    if (path && path !== "/" && path !== sn) return path;

    if (this.cfg && this.cfg.trustRewriteHeader) {
        var rewrite = this.req.server("HTTP_X_REWRITE_URL");
        if (rewrite) return rewrite;
    }
    /* IIS 自身写入的原始 URL（UNENCODED_URL 是服务端变量，客户端请求头无法伪造） */
    var orig = this.req.server("UNENCODED_URL");
    if (orig && orig.charAt(0) === "/" && sn && orig.indexOf(sn) !== 0) return orig;

    /* IIS 内部重写（无 PATH_INFO、未下发重写头）：REQUEST_URI 通常保留原始美化路径。
       若 REQUEST_URI 直接以当前入口脚本 SCRIPT_NAME 开头，说明是裸入口 / 查询参数直访，
       不把入口脚本名当作路径段，避免盖掉 ?c=&a= 查询模式。 */
    var uri = this.req.server("REQUEST_URI");
    if (uri && sn && uri.indexOf(sn) !== 0) return uri;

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

    /* 多应用：首段命中应用目录则先消费掉，映射按应用内相对路径匹配。
       入口固定绑定应用（fixedApp）时不被路径首段切换应用。 */
    if (this.cfg.multiApp && !this.cfg.fixedApp && segs.length && this._isApp(segs[0])) {
        r.app = segs.shift();
    }
    /* 固定绑定应用的入口：REQUEST_URI 重写后仍可能保留应用前缀段，
       首段与当前应用名一致时剥掉，避免把应用段误当成控制器。 */
    if (this.cfg.fixedApp && segs.length &&
        String(segs[0]).toLowerCase() === String(this.cfg.app).toLowerCase()) {
        segs.shift();
    }

    /* 路径分页（route.pageMode = path / dash）：在路由映射之前剥离页码段，
       使 /index/page/2.html、/index-page-2.html 与 /index.html 命中同一路由。
       - path：末尾两段为 [pageKey, 数字]
       - dash：末段以 -pageKey-数字 结尾（如 index-page-2） */
    var pageKey = this._pageKey();
    var pageMode = this.cfg.pageMode || "query";
    var pageNo = 0;
    if (segs.length && (pageMode === "path" || pageMode === "dash")) {
        if (pageMode === "path" && segs.length >= 2 &&
            String(segs[segs.length - 2]).toLowerCase() === pageKey &&
            /^\d+$/.test(String(segs[segs.length - 1]))) {
            pageNo = parseInt(segs[segs.length - 1], 10);
            segs.splice(segs.length - 2, 2);
        } else if (pageMode === "dash") {
            var lastSeg = String(segs[segs.length - 1]);
            var dashRe = new RegExp("^(.*)-" + pageKey + "-(\\d+)$", "i");
            var dm = lastSeg.match(dashRe);
            if (dm && dm[1] !== "") {
                pageNo = parseInt(dm[2], 10);
                segs[segs.length - 1] = dm[1];
            }
        }
        if (pageNo > 0) {
            r.page = pageNo;
            /* 作为 page 参数默认值交给请求对象，查询串 ?page=N 仍优先 */
            if (this.req && this.req.setRoutePage) this.req.setRoutePage(pageKey, pageNo);
        }
    }

    /* 路由映射：先精确匹配，再按 :param 参数化模式匹配。
       routeMap = { "about": "Index/about", "article/:id": "Article/show" } */
    var mapKey = segs.join("/");
    var routeMap = this.cfg.routeMap || {};
    var mapped = null;
    var matchedParams = [];
    var matchedLen = segs.length;
    if (Object.prototype.hasOwnProperty.call(routeMap, mapKey)) {
        mapped = String(routeMap[mapKey]).split("/");
    } else {
        for (var pat in routeMap) {
            if (!routeMap.hasOwnProperty(pat)) continue;
            var hit = this._matchRoutePattern(pat, segs);
            if (hit) {
                mapped = String(routeMap[pat]).split("/");
                matchedParams = hit;
                matchedLen = String(pat).replace(/^\/+|\/+$/g, "").split("/").length;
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
        var extra = segs.slice(matchedLen);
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

    /* 剩余段作为动作参数（先做 URL 解码，UTF-8 中文参数不再乱码；%2F 已被拆成多段，不支持） */
    var used = (segs.length >= 1 ? 1 : 0) + (segs.length >= 2 ? 1 : 0);
    r.args = [];
    for (var ai = used; ai < segs.length; ai++) r.args.push(this._decodeSeg(segs[ai]));
    /* 查询模式兜底：无段式参数时，把主键查询串（默认 id）作为首个动作参数，
       使 ?c=Article&a=show&id=1 这类请求能绑定到 show(id) 形参。 */
    if (!r.args.length) {
        var pk = this.cfg.pk || "id";
        var qid = this.req.get(pk);
        if (qid !== "") r.args = [qid];
    }
    r.segments = segs;

    return r;
};

/* 路径段 URL 解码（decodeURIComponent 失败时按原样返回，避免非法编码抛错） */
FastRouter.prototype._decodeSeg = function (seg) {
    seg = String(seg);
    if (seg.indexOf("%") < 0) return seg;
    try { return decodeURIComponent(seg.replace(/\+/g, "%20")); } catch (e) { return seg; }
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

/* 生成 URL：优先反向匹配 routeMap 别名，未命中再按 控制器/动作 拼原始路径。
   U("Article/show", {id:4})，若有 "article/detail/:id": "Article/show"，
   生成 /index.asp/home/article/detail/4.html；否则 /index.asp/home/article/show/4 */
FastRouter.prototype.buildUrl = function (path, params, entry) {
    var entryScript = entry || this.cfg.entryScript;
    var base = this.cfg.baseUrl || "";
    /* hideEntry：生成 URL 不带入口脚本名（依赖服务器重写分发到前端控制器） */
    if (!this.cfg.hideEntry) base += entryScript;

    /* 站点内路径统一补前导斜杠，避免生成相对路径被浏览器按当前目录叠加 */
    if (!/^https?:\/\//i.test(base) && base.charAt(0) !== "/") base = "/" + base;
    /* 折叠 base 内多余斜杠（baseUrl 尾斜杠 + entryScript 首斜杠），保留协议 :// */
    base = base.replace(/([^:])\/\/+/g, "$1/");

    var parts = String(path || "").replace(/^\/+|\/+$/g, "").split("/");
    var partsClean = [];
    var i;
    for (i = 0; i < parts.length; i++) {
        if (parts[i] !== "") partsClean.push(parts[i]);
    }

    var controller = partsClean[0] || this.cfg.defaultController;
    var action = partsClean[1] || this.cfg.defaultAction;

    /* 反向路由：按 控制器/动作 + 参数查找定义好的美化路径 */
    var rev = this._reverseRoute(controller, action, params || {});
    var segs, usedParams = {}, used, k;

    if (rev) {
        segs = rev.segs;
        for (used = 0; used < rev.used.length; used++) usedParams[rev.used[used]] = true;
    } else {
        segs = partsClean;
    }

    /* 单入口多应用：自动带上当前应用段（路径首段已是应用名则不重复添加）。
       入口固定绑定应用（fixedApp，run({app})）时省略应用段，避免 /index.asp/home/form.html 重复 home。 */
    if (this.cfg.multiApp && this.route.app && this.cfg.appPrefix !== false && !this.cfg.fixedApp) {
        if (!segs.length || segs[0].toLowerCase() !== String(this.route.app).toLowerCase()) {
            segs.unshift(this.route.app);
        }
    }
    /* 固定绑定入口且隐藏入口脚本（hideEntry）：URL 中不再有 .asp 入口名，
       需把应用名作为公开前缀段保留，否则 /admin/...、/api/... 前缀分发规则
       无法回到对应固定入口。 */
    if (this.cfg.multiApp && this.cfg.fixedApp && this.cfg.hideEntry && this.route.app &&
        segs.length && segs[0].toLowerCase() !== String(this.route.app).toLowerCase()) {
        segs.unshift(this.route.app);
    }

    var qs = [];
    var pageMode = this.cfg.pageMode || "query";
    var pageKey = this._pageKey();
    var pageVal = 0;
    var pageDone = false;
    if (params) {
        for (k in params) {
            if (!params.hasOwnProperty(k)) continue;
            if (usedParams[k]) continue; /* 已并入路由路径的参数不再进查询串 */
            /* 分页参数：path / dash 模式并入路径，query 模式（默认）走查询串 */
            if ((k === pageKey || k === "page") && (pageMode === "path" || pageMode === "dash")) {
                pageVal = parseInt(params[k], 10);
                if (!(pageVal > 0)) pageVal = 0;
                pageDone = true;
                continue;
            }
            if (k === "page" || k === "p" || k === pageKey) {
                qs.push(encodeURIComponent(k) + "=" + encodeURIComponent(params[k]));
                continue;
            }
            /* 未命中路由时保留原位置参数行为；命中路由后多余参数走查询串 */
            if (!rev && segs.length < 4 && params[k] !== undefined && params[k] !== "") {
                segs.push(String(params[k]));
            } else {
                qs.push(encodeURIComponent(k) + "=" + encodeURIComponent(params[k]));
            }
        }
    }

    /* 路径分页：page 1 省略页码段，保持首页规范 URL（/index.html 即第 1 页） */
    if (pageDone && pageVal > 1) {
        if (!segs.length) segs = [controller, action];
        if (pageMode === "path") {
            segs.push(pageKey, String(pageVal));
        } else {
            segs[segs.length - 1] = segs[segs.length - 1] + "-" + pageKey + "-" + pageVal;
        }
    }

    /* 输出后缀（如配置 urlSuffix: ".html"） */
    var outSuffix = this.cfg.urlSuffixOut || "";
    if (outSuffix && segs.length && String(outSuffix).charAt(0) === ".") {
        segs[segs.length - 1] += outSuffix;
    }

    var url = base.replace(/\/+$/, "");
    if (segs.length) url += "/" + segs.join("/");
    /* 折叠多余斜杠（保留协议 ://），避免隐藏入口时产出 //home/... */
    url = url.replace(/([^:])\/\/+/g, "$1/").replace(/^\/\/+/, "/");
    if (qs.length) url += "?" + qs.join("&");
    return url;
};

/* 反向路由：根据 控制器/动作 + 参数在 routeMap 中查找定义好的路径别名。
   命中返回 { segs: [路径段], used: [已消费的参数名] }；未命中返回 null。
   先匹配无占位符的精确别名，再匹配 :参数化模式。 */
FastRouter.prototype._reverseRoute = function (controller, action, params) {
    var self = this;
    var routeMap = this.cfg.routeMap || {};
    var c = String(controller || "").toLowerCase();
    var a = String(action || "").toLowerCase();

    function splitVal(val) {
        var v = String(val).split("/"), vv = [], j;
        for (j = 0; j < v.length; j++) {
            if (v[j] !== "") vv.push(v[j]);
        }
        /* 剥离映射值首段应用名 */
        if (self.cfg.multiApp && vv.length && self._isApp(vv[0])) vv.shift();
        return vv;
    }

    var key;
    /* 第一遍：精确别名（路径中无 :占位符）优先 */
    for (key in routeMap) {
        if (!routeMap.hasOwnProperty(key)) continue;
        if (String(key).indexOf(":") >= 0) continue;
        var vv = splitVal(routeMap[key]);
        if (vv.length >= 2 &&
            vv[vv.length - 2].toLowerCase() === c &&
            vv[vv.length - 1].toLowerCase() === a) {
            return { segs: this._patternSegs(key, params, []), used: [] };
        }
    }

    /* 第二遍：参数化模式；占位参数缺失时该模式不可反向，继续下一条 */
    for (key in routeMap) {
        if (!routeMap.hasOwnProperty(key)) continue;
        if (String(key).indexOf(":") < 0) continue;
        var vv2 = splitVal(routeMap[key]);
        if (vv2.length < 2 ||
            vv2[vv2.length - 2].toLowerCase() !== c ||
            vv2[vv2.length - 1].toLowerCase() !== a) continue;
        var used = [];
        var segs = this._patternSegs(key, params, used);
        if (segs) return { segs: segs, used: used };
    }

    return null;
};

/* 把模式键展开为路径段：:name 用 params[name] 替换；缺参返回 null。
   used 收集已消费的参数名（供调用方排除出查询串）。 */
FastRouter.prototype._patternSegs = function (key, params, used) {
    var pSegs = String(key).replace(/^\/+|\/+$/g, "").split("/");
    var segs = [], i;
    for (i = 0; i < pSegs.length; i++) {
        var p = pSegs[i];
        if (p.charAt(0) === ":") {
            var name = p.substring(1);
            var val = params[name];
            if (val === undefined || val === null || val === "") return null;
            used.push(name);
            segs.push(encodeURIComponent(String(val)));
        } else {
            segs.push(p);
        }
    }
    return segs;
};
%>
