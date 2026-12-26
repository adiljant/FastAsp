/* ==========================================================================
 * home / Article 控制器：列表 + 详情（模型优先，数据库不可用时回退演示数据）
 * 路由：index.asp/home/Article/index?page=2 ；详情 /Article/show/5
 * ========================================================================== */

ArticleController = FastController.extend({

    /* 演示数据兜底（未配置数据库 / 表为空时使用） */
    _demo: function () {
        return [
            { id: 1, title: "FastAsp 路由机制详解", summary: "PATH_INFO / 重写 / 查询参数三种路由方式。" },
            { id: 2, title: "Request 与 Response 封装", summary: "参数读取、JSON 响应、跳转、Cookie 与下载。" },
            { id: 3, title: "上传类 multipart 解析", summary: "Adodb.Stream 二进制流解析与文件保存策略。" },
            { id: 4, title: "表单验证规则一览", summary: "required / email / int / min / max / regex / same。" },
            { id: 5, title: "查询构造器链式操作", summary: "where / field / order / limit / page / join / 聚合。" }
        ];
    },

    index: function () {
        var model = this.model("Article");
        var page = this.req.int("page", 1);
        var rows = 6;
        var list = [], total = 0, fromDb = false;

        if (model && FastAsp.db) {
            total = model.countActive();
            fromDb = total > 0;      /* 按总数判定数据源，避免越界页空列表误回退到演示数据 */
            if (fromDb) list = model.getList(page, rows);
        }

        if (!fromDb) {
            list = this._demo();
            total = list.length;
            var pager0 = this.paginate(total, rows);
            var start = pager0.offset();
            list = list.slice(start, start + rows);
        }

        var pager = this.paginate(total, rows);
        this.assign("title", "文章列表");
        this.assign("list", list);
        this.assign("pager", pager.render());
        this.display("Article/index");
    },

    /* 动作参数：/Article/show/5 */
    show: function (id) {
        var idSafe = Security.intSafe(id);
        var model = this.model("Article");
        var item = (model && FastAsp.db) ? model.findById(idSafe) : null;

        if (!item) {
            var demo = this._demo();
            for (var i = 0; i < demo.length; i++) {
                if (demo[i].id === idSafe) { item = demo[i]; break; }
            }
        }
        if (!item) { FastError.notFound(); return; }
        this.assign("title", item.title);
        this.assign("article", item);
        this.display("Article/show");
    }
});
