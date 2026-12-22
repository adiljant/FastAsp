/* ==========================================================================
 * api / User 控制器：用户列表 / 详情
 * 路由示例：
 *   api.asp/User/index
 *   api.asp/User/show/3
 * ========================================================================== */

UserController = FastController.extend({

    _users: function () {
        return [
            { id: 1, name: "admin", role: "管理员" },
            { id: 2, name: "guest", role: "访客" },
            { id: 3, name: "editor", role: "编辑" }
        ];
    },

    index: function () {
        this.json({ code: 1, data: this._users() });
    },

    show: function (id) {
        var uid = Security.intSafe(id);
        var list = this._users();
        var item = null;
        for (var i = 0; i < list.length; i++) {
            if (list[i].id === uid) { item = list[i]; break; }
        }
        if (!item) { this.json({ code: 404, msg: "用户不存在" }, "404 Not Found"); return; }
        this.json({ code: 1, data: item });
    }
});
