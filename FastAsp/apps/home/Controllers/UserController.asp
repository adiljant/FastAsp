/* ==========================================================================
 * home / User 控制器：演示模型工厂 + 查询构造器 + 分页
 * 路由：index.asp/home/User/index?page=2
 * ========================================================================== */

UserController = FastController.extend({

    index: function () {
        var model = this.model("User");
        var page = this.req.int("page", 1);
        var list = model ? model.getList(page, 10) : [];
        var total = model ? model.countActive() : 0;
        var pager = this.paginate(total, 10);

        this.assign("title", "用户列表");
        this.assign("list", list);
        this.assign("pager", pager.render());
        this.display("User/index");
    },

    show: function (id) {
        var model = this.model("User");
        var item = model ? model.find(id) : null;
        if (!item) { FastError.notFound(); return; }
        this.assign("title", "用户详情");
        this.assign("item", item);
        this.display("User/show");
    }
});
