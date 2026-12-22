/* ==========================================================================
 * admin 应用配置（ThinkPHP 风格分组）
 * ========================================================================== */
AppConfig = {
    debug: true,
    charset: "utf-8",

    view: { layout: "layout" },

    database: {
        type: "ACCESS",
        provider: "Microsoft.Jet.OLEDB.4.0",
        path: "public/data/app.mdb"
    },

    cache: {
        path: "public/cache",
        prefix: "fa_admin_",
        ttl: 1800
    }
};
