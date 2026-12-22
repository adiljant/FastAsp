/* ==========================================================================
 * FastAsp / Validate.asp
 * 表单验证类：规则驱动，支持 required / email / url / int / number /
 * min / max / length / minlength / maxlength / in / regex / same
 *
 * 用法：
 *   var v = new Validator({
 *       username: { required: true, minlength: 3, maxlength: 20, label: "用户名" },
 *       email:    { required: true, email: true, label: "邮箱" },
 *       age:      { int: true, min: 0, max: 120, label: "年龄" }
 *   });
 *   if (!v.check(req.all())) { this.error(v.firstError()); return; }
 * ========================================================================== */

function Validator(rules, data) {
    this.rules = rules || {};
    this.data = data || {};
    this.errors = [];
}

Validator.prototype._value = function (field) {
    var v = this.data[field];
    return v === null || v === undefined ? "" : String(v);
};

Validator.prototype.check = function (data) {
    if (data) this.data = data;
    this.errors = [];
    var field, rule;
    for (field in this.rules) {
        if (!this.rules.hasOwnProperty(field)) continue;
        rule = this.rules[field];
        this._checkField(field, rule);
    }
    return this.errors.length === 0;
};

Validator.prototype._checkField = function (field, rule) {
    var value = this._value(field);
    var label = rule.label || field;
    var self = this;

    function fail(msg) {
        var custom = rule.message ? rule.message : msg;
        self.errors.push(F.format(custom, label));
    }

    var empty = F.isEmpty(value);

    if (rule.required && empty) { fail("{0} 不能为空"); return; }
    if (empty) return; /* 非必填且为空，跳过后续规则 */

    if (rule.email && !/^[\w\.\-\+]+@[\w\-]+(\.[\w\-]+)+$/.test(value)) {
        fail("{0} 邮箱格式不正确"); return;
    }
    if (rule.url && !/^https?:\/\/[\w\-\.]+(:\d+)?(\/[\w\-\.\?\=\&\#\/]*)?$/i.test(value)) {
        fail("{0} URL 格式不正确"); return;
    }
    if (rule.int && !/^-?\d+$/.test(F.trim(value))) {
        fail("{0} 必须为整数"); return;
    }
    if (rule.number && isNaN(parseFloat(value))) {
        fail("{0} 必须为数字"); return;
    }
    if (rule.min !== undefined && parseFloat(value) < rule.min) {
        fail("{0} 不能小于 " + rule.min); return;
    }
    if (rule.max !== undefined && parseFloat(value) > rule.max) {
        fail("{0} 不能大于 " + rule.max); return;
    }
    if (rule.length !== undefined && value.length !== rule.length) {
        fail("{0} 长度必须为 " + rule.length + " 位"); return;
    }
    if (rule.minlength !== undefined && value.length < rule.minlength) {
        fail("{0} 长度不能少于 " + rule.minlength + " 个字符"); return;
    }
    if (rule.maxlength !== undefined && value.length > rule.maxlength) {
        fail("{0} 长度不能超过 " + rule.maxlength + " 个字符"); return;
    }
    if (F.isArray(rule.in) && !F.inArray(rule.in, value)) {
        fail("{0} 取值不在允许范围内"); return;
    }
    if (rule.regex) {
        var re = (rule.regex instanceof RegExp) ? rule.regex : new RegExp(rule.regex);
        if (!re.test(value)) { fail("{0} 格式不正确"); return; }
    }
    if (rule.same || rule.confirm) {
        var target = rule.same || rule.confirm;
        if (value !== this._value(target)) { fail("{0} 两次输入不一致"); return; }
    }
    if (rule.mobile && !/^1[3-9]\d{9}$/.test(value)) {
        fail("{0} 手机号格式不正确"); return;
    }
    if (rule.alpha && !/^\w+$/.test(value)) {
        fail("{0} 只能包含字母、数字或下划线"); return;
    }
    if (rule.between && F.isArray(rule.between)) {
        var num = parseFloat(value);
        if (isNaN(num) || num < rule.between[0] || num > rule.between[1]) {
            fail("{0} 数值须在 " + rule.between[0] + " ~ " + rule.between[1] + " 之间"); return;
        }
    }
};

Validator.prototype.passes = function () { return this.errors.length === 0; };

Validator.prototype.firstError = function () {
    return this.errors.length ? this.errors[0] : "";
};

Validator.prototype.errorString = function (sep) {
    return this.errors.join(sep || "；");
};
