/* ==========================================================================
 * home / Article 模型：继承 FastModel，绑定 articles 表
 * 控制器中通过 this.model("Article") 使用
 * ========================================================================== */

function ArticleModel() {
    FastModel.call(this);
    this.db = FastAsp.db;
    this.table = "articles";
    this.pk = "id";
}
ArticleModel.prototype = new FastModel();
ArticleModel.prototype.constructor = ArticleModel;

/* 分页列表：按 ID 倒序，仅取启用文章 */
ArticleModel.prototype.getList = function (page, listRows) {
    if (!this.db) return [];
    return this.where("status", "=", 1)
        .order("id DESC")
        .page(page || 1, listRows || 10)
        .select();
};

/* 启用文章总数 */
ArticleModel.prototype.countActive = function () {
    if (!this.db) return 0;
    return this.where("status", "=", 1).count();
};

/* 按 ID 取文章 */
ArticleModel.prototype.findById = function (id) {
    if (!this.db) return null;
    return this.where(this.pk, "=", id).find();
};

FastAsp.models.Article = ArticleModel;
