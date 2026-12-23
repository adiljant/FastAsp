<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Log.asp
 * 文件日志：按天写入 public/logs/yyyyMMdd.log（目录 / 级别 / 命名由 log 分组配置）
 * 配置示例：
 *   log: {
 *       enabled: true,            // 总开关
 *       driver: "file",          // file 文件型
 *       path: "public/logs",     // 日志目录
 *       level: "debug",          // debug < info < warn < error，低于阈值不写
 *       dateFormat: "yyyyMMdd",
 *       fileFormat: "{date}.log"
 *   }
 * ========================================================================== */

var Log = (function () {

    var LEVELS = { debug: 10, info: 20, warn: 30, error: 40 };

    /* 读取当前生效的日志配置（运行时取，避免在引导阶段依赖尚未装配的 FastAsp） */
    function cfg() {
        var def = {
            enabled: true,
            driver: "file",
            path: "public/logs",
            level: "debug",
            dateFormat: "yyyyMMdd",
            fileFormat: "{date}.log"
        };
        try {
            var c = (typeof FastAsp !== "undefined" && FastAsp.config && FastAsp.config.log) || {};
            var k;
            for (k in def) { if (def.hasOwnProperty(k) && c[k] === undefined) c[k] = def[k]; }
            return c;
        } catch (e) {
            return def;
        }
    }

    function levelNo(level) {
        var n = LEVELS[String(level).toLowerCase()];
        return n === undefined ? 20 : n;
    }

    function write(level, msg) {
        try {
            var c = cfg();
            if (c.enabled === false) return;
            if (levelNo(level) < levelNo(c.level)) return;

            var now = new Date();
            var fileName = String(c.fileFormat || "{date}.log").replace("{date}", F.formatDate(now, c.dateFormat));
            var file = F.joinPath(c.path, fileName);
            var line = "[" + F.formatDate(now) + "] [" + String(level).toUpperCase() + "] " + msg + "\r\n";
            F.appendFile(file, line);
        } catch (e) { /* 日志失败不中断业务 */ }
    }

    return {
        log: function (level, m) { write(level, m); },
        info: function (m) { write("info", m); },
        warn: function (m) { write("warn", m); },
        error: function (m) { write("error", m); },
        debug: function (m) { write("debug", m); }
    };
})();
%>
