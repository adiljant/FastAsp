/* ==========================================================================
 * home / User 模型：继承 FastModel，绑定 users 表
 * 控制器中通过 FastAsp.models.User 或 this.model("User") 使用
 * ========================================================================== */

function UserModel() {
    FastModel.call(this);
    this.db = FastAsp.db;
    this.table = "users";
    this.pk = "id";
}
UserModel.prototype = new FastModel();
UserModel.prototype.constructor = UserModel;

/* 分页列表：按 ID 倒序 */
UserModel.prototype.getList = function (page, listRows) {
    if (!this.db) return [];
    return this.where("status", "=", 1)
        .order("id DESC")
        .page(page || 1, listRows || 10)
        .select();
};

/* 启用用户总数（与列表条件一致） */
UserModel.prototype.countActive = function () {
    if (!this.db) return 0;
    return this.where("status", "=", 1).count();
};

/* 按昵称取用户（自定义条件） */
UserModel.prototype.findByName = function (name) {
    if (!this.db) return null;
    return this.where("name", "=", name).find();
};

/* 新增并返回自增 ID */
UserModel.prototype.create = function (data) {
    return this.insertGetId(data);
};

/* 按 ID 更新 */
UserModel.prototype.updateById = function (id, data) {
    return this.where(this.pk, "=", id).update(data);
};

FastAsp.models.User = UserModel;
