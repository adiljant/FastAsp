/* ==========================================================================
 * FastAsp / Log.asp
 * 简易文件日志：按天写入 public/logs/yyyyMMdd.log
 * ========================================================================== */

var Log = (function () {

    function write(level, msg) {
        try {
            var dir = "public/logs";
            F.createDirRecursive(dir);
            var file = F.joinPath(dir, F.formatDate(new Date(), "yyyyMMdd") + ".log");
            var line = "[" + F.formatDate(new Date()) + "] [" + level + "] " + msg + "\r\n";
            F.appendFile(file, line);
        } catch (e) { /* 日志失败不中断业务 */ }
    }

    return {
        info: function (m) { write("INFO", m); },
        warn: function (m) { write("WARN", m); },
        error: function (m) { write("ERROR", m); },
        debug: function (m) { write("DEBUG", m); }
    };
})();
