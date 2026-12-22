/* ==========================================================================
 * home / User 模型：继承 FastModel，绑定 users 表
 * 在控制器中通过 FastAsp.models.User 使用
 * ========================================================================== */

function UserModel() {
    FastModel.call(this);
    this.db = FastAsp.db;
    this.table = "users";
    this.pk = "id";
}
UserModel.prototype = new FastModel();
UserModel.prototype.constructor = UserModel;

/* 示例：按昵称取用户（可在子类自由扩展查询） */
UserModel.prototype.findByName = function (name) {
    if (!this.db) return null;
    var sql = "SELECT * FROM [" + this.table + "] WHERE name='" + this.db.escape(name) + "'";
    return this.db.one(this.db.query(sql));
};

FastAsp.models.User = UserModel;
