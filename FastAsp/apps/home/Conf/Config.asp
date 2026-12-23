/* ==========================================================================
 * home 前台门户 · 默认配置（ThinkPHP 风格分组，覆盖核心默认值）
 * 说明：未写出的分组 / 键继承 core/Bootstrap.asp 内的 defaults；
 *       上线前把 debug 改为 false。
 * ========================================================================== */

AppConfig = {

    /* ---------------- 应用扁平项 ---------------- */
    debug: true,                    /* 调试模式：错误页显示详情，上线关闭 */
    charset: "utf-8",

    /* ---------------- 路由 ---------------- */
    route: {
        controllerKey: "c",         /* 查询参数控制器键名 */
        actionKey: "a",             /* 查询参数动作键名 */
        groupKey: "g",              /* 查询参数分组键名 */
        routeMap: {                 /* 静态路由映射：路径 -> 控制器/动作 */
            "about": "Index/about"
        },
        urlSuffix: "html,htm,shtml",/* 允许剥离的后缀；空为 html/htm/shtml/json/xml */
        urlSuffixOut: ".html"       /* 生成 URL 时追加的后缀 */
    },

    /* ---------------- 数据库 ---------------- */
    /* type: ACCESS / SQLITE / MSSQL / MYSQL / OTHER */
    database: {
        type: "ACCESS",            /* ACCESS / SQLITE / MSSQL / MYSQL / OTHER */
        provider: "Microsoft.Jet.OLEDB.4.0",
        path: "public/data/app.mdb",
        server: "", name: "", user: "", password: "", connstr: "",
        driver: "MySQL ODBC 8.0 Driver",
        prefix: "",                 /* 表前缀 */
        pk: "id"                    /* 主键名 */
    },

    /* ---------------- 视图 ---------------- */
    view: {
        layout: "layout",           /* 布局名；null / "" / false 关闭母版 */
        layoutDir: "",              /* 布局目录预留 */
        contentName: "__content"    /* 布局中子模板内容占位名 */
    },

    /* ---------------- 上传 ---------------- */
    upload: {
        savePath: "public/uploads",
        allowExt: "jpg,png,gif,bmp,webp",  /* 逗号分隔；* 不限 */
        maxSize: "2Mb",             /* 总大小限制，字节或 "2Mb"；-1 不限 */
        maxFileSize: "2Mb",         /* 单文件大小限制 */
        charset: "utf-8",
        overwrite: false,
        randomName: true
    },

    /* ---------------- 缓存 ---------------- */
    cache: {
        driver: "file",             /* file 文件型 / memory 内存型 */
        path: "public/cache",
        prefix: "fa_home_",
        ttl: 3600                   /* 默认有效期（秒） */
    },

    /* ---------------- Session / Cookie ---------------- */
    session: {
        driver: "native",           /* native 内建 Session / file 文件型 */
        path: "public/session",
        prefix: "",
        cookie: "FA_SID",
        expire: 1440                /* 文件型会话有效期（分钟） */
    },
    cookie: {
        path: "/",
        httponly: true,
        secure: false               /* HTTPS 站点置 true */
    },

    /* ---------------- 验证码 ---------------- */
    captcha: {
        length: 4,
        width: 120,
        height: 40,
        charset: "ABCDEFGHJKLMNPQRSTUVWXYZ23456789",
        sessionKey: "FastAspCaptcha",
        expire: 600                 /* 有效期（秒） */
    },

    /* ---------------- 安全 ---------------- */
    security: {
        xss: true,                  /* 输出 / 入参 XSS 清洗 */
        csrf: true                  /* CSRF 校验开关 */
    },

    /* ---------------- 日志 ---------------- */
    log: {
        enabled: true,
        driver: "file",             /* file 文件型 */
        path: "public/logs",
        level: "debug",             /* debug < info < warn < error；上线可调 warn */
        dateFormat: "yyyyMMdd",
        fileFormat: "{date}.log"
    },

    /* ---------------- 权限控制 Access ---------------- */
    /* enabled: true 后由 Access 接管登录态 / 权限 / 令牌 / IP 校验；
       组权限可配在 groups，也可落库（db 指用户组表名，查不到回落 groups） */
    access: {
        enabled: false,
        session: "FastAspUser",     /* 登录用户存放的会话键 */
        uid: "uid",
        group: "group",
        guest: "guest",
        super: "admin",
        db: "",                     /* 用户组表名；留空只读 groups */
        groups: {
            guest:  [],
            user:   ["post.view", "comment.add"],
            editor: ["post.add", "post.edit", "post.*", "comment.*"],
            admin:  ["*"]
        },
        loginUrl: "",               /* 页面未登录跳转地址 */
        denyUrl: "",                /* 页面无权限跳转地址 */
        token: false,               /* 是否启用按动作隔离的 CSRF 令牌 */
        tokenKey: "_token",
        tokenTtl: 7200,
        tokenOnce: true,
        ipAllow: [],                /* 非空即只允许名单内网段 */
        ipDeny: []
    }
};
