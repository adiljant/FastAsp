/* ==========================================================================
 * 公共配置（跨应用共享）
 * 说明：数据库 / 验证码 / 日志等在各应用间完全一致的分组统一放在这里，
 *       应用配置 apps/<app>/Conf/Config.asp 只需写出差异项即可覆盖。
 * 合并优先级：core 默认值 < 本公共配置 < 应用配置 < route.asp < 入口 options。
 * ========================================================================== */

CommonConfig = {

    /* ---------------- 数据库（各应用共用同一连接） ---------------- */
    /* type: ACCESS / SQLITE / MSSQL / MYSQL / OTHER
       表前缀 prefix 因应用而异，请在应用配置中覆盖（如 admin/api 用 "fa_"）。 */
    database: {
        type: "ACCESS",
        provider: "Microsoft.ACE.OLEDB.12.0",
        path: "public/data/fastasp.mdb",
        server: "", name: "", user: "", password: "", connstr: "",
        driver: "MySQL ODBC 8.0 Driver",
        pk: "id"                     /* 主键名 */
    },

    /* ---------------- 验证码（各应用一致） ---------------- */
    captcha: {
        length: 4,
        width: 120,
        height: 40,
        charset: "ABCDEFGHJKLMNPQRSTUVWXYZ23456789",
        sessionKey: "FastAspCaptcha",
        expire: 600                 /* 有效期（秒） */
    },

    /* ---------------- 日志（基础项一致，级别 level 由应用覆盖） ---------------- */
    /* 各应用按需覆盖 level：home debug / admin warn / api info。 */
    log: {
        enabled: true,
        driver: "file",             /* file 文件型 */
        path: "public/logs",
        dateFormat: "yyyyMMdd",
        fileFormat: "{date}.log"
    }
};
