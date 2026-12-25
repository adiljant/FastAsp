/* ==========================================================================
 * admin 后台管理 · 默认配置（ThinkPHP 风格分组，覆盖核心默认值）
 * 后台默认走 FastAuthController 登录守卫（控制器内声明 sessionKey /
 * guestActions）；需要细粒度权限时再打开 access 分组。
 * ========================================================================== */

AppConfig = {

    /* ---------------- 应用扁平项 ---------------- */
    debug: false,                    /* 上线前改为 false */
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

    /* ---------------- 视图 ---------------- */
    view: {
        layout: "layout",
        layoutDir: "",
        contentName: "__content"
    },

    /* ---------------- 上传（后台收紧类型与大小） ---------------- */
    upload: {
        savePath: "public/uploads/admin",
        allowExt: "jpg,png,gif,bmp,webp,pdf,doc,docx,xls,xlsx",
        maxSize: "5Mb",
        maxFileSize: "5Mb",
        charset: "utf-8",
        overwrite: false,
        randomName: true
    },

    /* ---------------- 缓存（后台短 TTL，避免数据陈旧） ---------------- */
    cache: {
        driver: "file",
        path: "public/cache",
        prefix: "fa_admin_",
        ttl: 1800
    },

    /* ---------------- Session / Cookie ---------------- */
    session: {
        driver: "native",
        path: "public/session",
        prefix: "admin_",
        cookie: "AdminSID",
        expire: 720                 /* 后台会话 12 小时 */
    },
    cookie: {
        path: "/admin",
        httponly: true,
        secure: false               /* HTTPS 站点置 true */
    },

    /* ---------------- 验证码（后台登录用） ---------------- */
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
        xss: true,
        csrf: true,
        trustedProxies: []          /* 内网反代可填 ["127.0.0.1","192.168.0.0/16"] */
    },

    /* ---------------- 全局限流（后台可适度收紧） ---------------- */
    throttle: {
        enabled: true,               /* 后台开启限流，防暴力登录 */
        globalMax: 300,
        window: 60,
        ipMax: 180                   /* 每 IP 每分钟最多 180 次请求 */
    },

    /* ---------------- 日志（后台只记告警及以上，减少噪音） ---------------- */
    log: {
        enabled: true,
        driver: "file",
        path: "public/logs",
        level: "warn",
        dateFormat: "yyyyMMdd",
        fileFormat: "{date}.log"
    },

    /* ---------------- 权限控制 Access（细粒度权限，按需打开） ---------------- */
    /* 后台默认用 FastAuthController 只判断登录；开启 enabled 后可按组 / 规则
       控制按钮与动作，用户组权限可落库（db）或写在 groups。 */
    access: {
        enabled: true,               /* 后台开启 Access：IP 限制 / 令牌 / 组权限生效 */
        session: "AdminUser",
        uid: "uid",
        group: "group",
        guest: "guest",
        superAdmin: "admin",
        db: "",                        /* 演示库未建 fa_usergroup 表，置空走下方 groups 配置；
                                          如需按组落库，建表后填 "usergroup" */
        groups: {
            guest:  [],
            editor: ["post.edit", "comment.delete"],
            admin:  ["*"]
        },
        loginUrl: "Admin/login",       /* 未登录跳转（路由路径） */
        denyUrl: "",
        token: true,                   /* 后台写操作按动作隔离令牌 */
        tokenKey: "_token",
        tokenTtl: 7200,
        tokenOnce: true,
        ipAllow: [],                   /* 内网后台可填 ["192.168.*", "10.0.0.0/8"] */
        ipDeny: []
    },

    /* ---------------- 后台演示账号（口令加盐哈希存储，杜绝明文比对） ---------------- */
    /* 生产环境应改为从用户模型读取哈希校验；此处为演示内置账号。
       口令明文 123456，存储串由 Hash.password_hash 产出（$fa$盐$摘要）。 */
    adminAuth: {
        user: "admin",
        passHash: "$fa$yeAp4SLFebTEWSqR$fc68907d46b2b6d6d4c967e649e9d722"
    }
};
