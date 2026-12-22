/* ==========================================================================
 * 示例扩展模块（extensions/ 目录自动加载）
 * - 通过 exports 暴露服务；依赖由框架注入（Security / F / Cache / Log ...）
 * - 控制器 / 模型中：var demo = require("demo"); demo.greet("阿地江");
 * - 也可在 Bootstrap 装配后经 FastAsp.modules.demo 取用
 * ========================================================================== */

exports.greet = function (name) {
    return "你好，" + Security.htmlEncode(name) + "（来自扩展模块）";
};

exports.currentApp = function () {
    return FastAsp.config.app;
};
