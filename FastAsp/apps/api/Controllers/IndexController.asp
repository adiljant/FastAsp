/* api / Index 控制器：接口问候 */
IndexController = FastController.extend({
    index: function () {
        this.json({
            code: 1,
            msg: "ok",
            data: {
                name: "FastAsp",
                version: FastAsp.version,
                time: F.formatDate(new Date())
            }
        });
    }
});
