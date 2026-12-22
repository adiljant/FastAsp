/* ==========================================================================
 * home 应用配置（覆盖核心默认配置，ThinkPHP 风格分组）
 * ========================================================================== */
AppConfig = {
    debug: true,
    charset: "utf-8",

    view: {
        layout: "layout"
    },

    database: {
        type: "ACCESS",
        provider: "Microsoft.Jet.OLEDB.4.0",
        path: "public/data/app.mdb",
        server: "", name: "", user: "", password: "", connstr: ""
    },

    upload: {
        savePath: "public/uploads",
        allowExt: "jpg,png,gif,bmp,webp",
        maxSize: "2Mb",
        maxFileSize: "2Mb",
        charset: "utf-8",
        overwrite: false,
        randomName: true
    },

    cache: {
        path: "public/cache",
        prefix: "fa_home_",
        ttl: 3600
    },

    captcha: {
        length: 4,
        width: 120,
        height: 40
    },

    security: { xss: true, csrf: true },

    /* 权限控制（enabled: true 后由 Access 接管登录态 / 权限 / 令牌 / IP 校验） */
    access: {
        enabled: false,
        session: "FastAspUser",
        uid: "uid",
        group: "group",
        guest: "guest",
        super: "admin",
        groups: {
            guest:  [],
            user:   ["post.add", "comment.add"],
            editor: ["post.*", "comment.*"],
            admin:  ["*"]
        },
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
