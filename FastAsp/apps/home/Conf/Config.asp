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

    security: { xss: true, csrf: true }
};
