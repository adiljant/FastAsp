/* ==========================================================================
 * home 应用配置（覆盖核心默认配置）
 * ========================================================================== */
AppConfig = {
    debug: true,
    charset: "utf-8",
    layout: "layout",

    /* 数据库（ACCESS 示例；MSSQL / MYSQL / 自定义连接串见文档） */
    db: {
        type: "ACCESS",
        provider: "Microsoft.Jet.OLEDB.4.0",
        path: "public/data/app.mdb",
        server: "", name: "", user: "", password: "", connstr: ""
    },

    /* 上传默认策略 */
    upload: {
        savePath: "public/uploads",
        allowExt: "jpg,png,gif,bmp,webp",
        maxSize: "2Mb",
        maxFileSize: "2Mb",
        charset: "utf-8",
        overwrite: false,
        randomName: true
    },

    security: { xss: true, csrf: true }
};
