/* ==========================================================================
 * api 接口应用 · 默认配置（ThinkPHP 风格分组，覆盖核心默认值）
 * 定位：纯 JSON 响应，不使用母版视图；鉴权走 Access 令牌 / 请求头，
 * 不依赖浏览器表单 CSRF。
 * ========================================================================== */

AppConfig = {

    /* ---------------- 应用扁平项 ---------------- */
    debug: false,                    /* 生产环境关闭，避免泄露内部错误 */
    charset: "utf-8",

    /* 路由规则见同目录上级的 route.asp */

    /* ---------------- 数据库 ---------------- */
    database: {
        type: "ACCESS",
        provider: "Microsoft.ACE.OLEDB.12.0",
        path: "public/data/fastasp.mdb",
        server: "", name: "", user: "", password: "", connstr: "",
        driver: "MySQL ODBC 8.0 Driver",
        prefix: "fa_",
        pk: "id"
    },

    /* ---------------- 视图（接口关闭母版） ---------------- */
    view: {
        layout: "",                 /* 空串 / null / false 均关闭布局 */
        layoutDir: "",
        contentName: "__content"
    },

    /* ---------------- 上传（接口按需放开，默认收紧） ---------------- */
    upload: {
        savePath: "public/uploads/api",
        allowExt: "jpg,png,gif,bmp,webp",
        maxSize: "2Mb",
        maxFileSize: "2Mb",
        charset: "utf-8",
        overwrite: false,
        randomName: true
    },

    /* ---------------- 缓存（接口数据缓存） ---------------- */
    cache: {
        driver: "memory",           /* 接口计数 / 数据缓存用内存型，不落盘 */
        path: "public/cache",
        prefix: "fa_api_",
        ttl: 600
    },

    /* ---------------- Session / Cookie ---------------- */
    session: {
        driver: "file",             /* 接口无浏览器 Session 依赖，用文件型会话 */
        path: "public/session",
        prefix: "api_",
        cookie: "ApiSID",
        expire: 120
    },
    cookie: {
        path: "/",
        httponly: true,
        secure: false
    },

    /* ---------------- 验证码（接口一般不用，保留默认） ---------------- */
    captcha: {
        length: 4,
        width: 120,
        height: 40,
        charset: "ABCDEFGHJKLMNPQRSTUVWXYZ23456789",
        sessionKey: "FastAspCaptcha",
        expire: 600
    },

    /* ---------------- 安全 ---------------- */
    security: {
        xss: true,                  /* 入参 / 出参清洗 */
        csrf: false,                /* 接口用令牌 / 请求头鉴权，关闭表单 CSRF */
        trustedProxies: []          /* 仅信任名单内反代 IP 才读 XFF 头 */
    },

    /* ---------------- 全局限流（接口防刷） ---------------- */
    throttle: {
        enabled: true,               /* 接口开启限流，防刷 */
        globalMax: 600,
        window: 60,
        ipMax: 1200                  /* 每 IP 每分钟最多 1200 次请求 */
    },

    /* ---------------- 日志（接口记 info 及以上，便于排查调用） ---------------- */
    log: {
        enabled: true,
        driver: "file",
        path: "public/logs",
        level: "info",
        dateFormat: "yyyyMMdd",
        fileFormat: "{date}.log"
    },

    /* ---------------- 权限控制 Access（接口令牌鉴权） ---------------- */
    /* 开启 enabled 后，受限接口用 checkToken / 请求头 X-CSRF-Token 校验；
       无登录态的公开接口在控制器 authRules 里置 false 放行。 */
    access: {
        enabled: true,               /* 接口开启 Access：令牌鉴权 / IP 限制生效 */
        session: "ApiToken",
        uid: "uid",
        group: "group",
        guest: "guest",
        superAdmin: "admin",
        db: "",
        groups: {
            guest: [],
            user:  ["api.read"],
            admin: ["*"]
        },
        loginUrl: "",               /* 接口拒绝走 JSON 401，不做页面跳转 */
        denyUrl: "",
        token: true,                /* 接口令牌按动作隔离，请求头携带 */
        tokenKey: "_token",
        tokenTtl: 7200,
        tokenOnce: false,           /* 接口令牌可复用，不一次性消费 */
        ipAllow: [],
        ipDeny: []
    }
};
