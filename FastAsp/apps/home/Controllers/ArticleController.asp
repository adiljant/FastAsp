/* ==========================================================================
 * home / Article 控制器：列表 + 详情（演示路由参数 /:id 与分页助手）
 * ========================================================================== */

ArticleController = FastController.extend({

    /* 演示数据；实际项目中由 Model 从数据库读取 */
    _articles: function () {
        return [
            { id: 1, title: "FastAsp 路由机制详解", summary: "PATH_INFO / 重写 / 查询参数三种路由方式。" },
            { id: 2, title: "Request 与 Response 封装", summary: "参数读取、JSON 响应、跳转、Cookie 与下载。" },
            { id: 3, title: "上传类 multipart 解析", summary: "Adodb.Stream 二进制流解析与文件保存策略。" },
            { id: 4, title: "表单验证规则一览", summary: "required / email / int / min / max / regex / same。" },
            { id: 5, title: "查询构造器链式操作", summary: "where / field / order / limit / page / join / 聚合。" }
        ];
    },

    index: function () {
        var all = this._articles();
        var pager = this.paginate(all.length, 2);
        var start = pager.offset();
        var list = all.slice(start, start + 2);
        this.assign("title", "文章列表");
        this.assign("list", list);
        this.assign("pager", pager.render());
        this.display("Article/index");
    },

    /* 动作参数：/Article/show/5 */
    show: function (id) {
        var idSafe = Security.intSafe(id);
        var list = this._articles();
        var item = null;
        for (var i = 0; i < list.length; i++) {
            if (list[i].id === idSafe) { item = list[i]; break; }
        }
        if (!item) { FastError.notFound(); return; }
        this.assign("title", item.title);
        this.assign("article", item);
        this.display("Article/show");
    }
});
