/* ==========================================================================
 * home 应用公共函数模块
 * 框架自动加载 Common/ 下全部 .asp；通过 exports 暴露函数 / 服务，
 * 控制器中用 require("Function").greet(name) 调用（模块名即文件名）。
 * 依赖（Security / F / Cache ...）由框架按名注入，无需自行声明。
 * ========================================================================== */

exports.greet = function (name) {
    return "你好，" + Security.htmlEncode(name);
};

/* 示例：组合核心助手的自定义服务 */
exports.demoTitle = function () {
    return "FastAsp · " + F.now();
};
