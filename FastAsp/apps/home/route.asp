/* ==========================================================================
 * home 前台门户 · 独立路由配置（apps/home/route.asp）
 * 规则说明：
 *   - routeMap 键为路径段，值为 "控制器/动作"（可带应用段）；
 *   - 精确匹配优先，未命中再按 :param 参数化模式匹配；
 *   - 路径参数按模式中 :name 的顺序传入动作方法。
 * 本文件可选；未写出的路由键继承 core/Bootstrap.asp 默认值。
 * ========================================================================== */

RouteConfig = {

    /* 查询参数键名（?c=控制器&a=动作&g=分组） */
    controllerKey: "c",
    actionKey: "a",
    groupKey: "g",

    /* 允许剥离的 URL 后缀；空为 html/htm/shtml/json/xml */
    urlSuffix: "html,htm,shtml",
    /* 生成 URL 时追加的后缀 */
    urlSuffixOut: ".html",
    /* 分页地址形态：query（?page=2）/ path（/index/page/2.html）/ dash（/index-page-2.html）
       这里用 path：分页链接生成 /home/User/index/page/2.html，第 1 页仍是 /home/User/index.html */
    pageMode: "path",
    pageKey: "page",
    /* 隐藏入口脚本名：生成纯美化路径，依赖服务器重写分发 */
    hideEntry: true,

    /* 静态 / 参数化路由映射。
       注意：参数化段尽量用 ≥3 段（如 article/detail/:id），避免两段式
       `article/:id` 抢掉直接的控制器/动作路径（如 /Article/index）。 */
    routeMap: {
        /* 精确路径 */
        "about":              "Index/about",
        "form":               "Index/form",

        /* 三段参数化：:id 匹配任意单段，按顺序传入动作 */
        "article/detail/:id": "Article/show",
        "user/profile/:id":    "User/show",

        /* 多段参数化示例 */
        "article/category/:name": "Article/index"
    }
};
