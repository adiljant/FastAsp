/* admin 应用配置 */
AppConfig = {
    debug: true,
    charset: "utf-8",
    layout: "layout",
    db: {
        type: "ACCESS",
        provider: "Microsoft.Jet.OLEDB.4.0",
        path: "public/data/app.mdb"
    }
};
