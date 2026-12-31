<%
/* ==========================================================================
 * FastAsp / Validate.asp
 * 表单验证类：规则驱动，支持 required / email / url / int / number /
 * min / max / length / minlength / maxlength / in / regex / same / confirm /
 * mobile / alpha / between / csrf / captcha；支持场景（scene）与类级消息映射
 *
 * 独立验证器（apps/<app>/Validate/XxxValidate.asp）结构：
 *   XxxValidate = {
 *       rule:   { username: { required: true, label: "用户名" }, ... },
 *       message:{ "username.required": "请填写用户名" },
 *       scene:  { register: ["username","email"], login: ["username","password"] }
 *   };
 *   FastAsp.validators.Xxx = XxxValidate;
 *
 * 控制器：
 *   var v = this.validate("UserValidate");
 *   if (!v.check(this.req.all(), "register")) { this.error(v.firstError()); return; }
 * ========================================================================== */

function Validator(rules, data, options) {
    options = options || {};
    this.rules = rules || {};
    this.data = data || {};
    this.messages = options.messages || options.message || {};
    this.scenes = options.scene || options.scenes || {};
    this.errors = [];
}

Validator.prototype._value = function (field) {
    var v = this.data[field];
    return v === null || v === undefined ? "" : String(v);
};

Validator.prototype._fields = function (scene) {
    var list = [], k;
    if (scene && this.scenes[scene]) return this.scenes[scene];
    for (k in this.rules) {
        if (this.rules.hasOwnProperty(k)) list.push(k);
    }
    return list;
};

Validator.prototype.check = function (data, scene) {
    if (data) this.data = data;
    this.errors = [];
    var fields = this._fields(scene), i;
    for (i = 0; i < fields.length; i++) {
        var field = fields[i];
        if (this.rules[field]) this._checkField(field, this.rules[field]);
    }
    return this.errors.length === 0;
};

Validator.prototype._checkField = function (field, rule) {
    var value = this._value(field);
    var label = rule.label || field;
    var self = this;

    function fail(ruleKey, msg) {
        var custom = rule.message || (self.messages[field + "." + ruleKey]) || msg;
        self.errors.push(F.format(custom, label));
    }

    var empty = F.isEmpty(value);

    if (rule.required && empty) { fail("required", "{0} 不能为空"); return; }

    /* CSRF 令牌校验：token 优先取数据中的 _csrf 字段，否则取当前字段值 */
    if (rule.csrf) {
        var tokenVal = (this.data._csrf !== undefined && this.data._csrf !== null) ? this.data._csrf : value;
        if (!Security.checkCsrf(tokenVal)) { fail("csrf", "{0} 表单令牌无效，请刷新页面重试"); return; }
    }
    /* 图形验证码校验（不区分大小写，通过后立即销毁） */
    if (rule.captcha && !empty) {
        if (!Captcha.check(value)) { fail("captcha", "{0} 验证码错误"); return; }
    }

    if (empty) return; /* 非必填且为空，跳过后续规则 */

    if (rule.email && !/^[\w\.\-\+]+@[\w\-]+(\.[\w\-]+)+$/.test(value)) {
        fail("email", "{0} 邮箱格式不正确"); return;
    }
    if (rule.url && !/^https?:\/\/[\w\-\.]+(:\d+)?(\/[\w\-\.\?\=\&\#\/]*)?$/i.test(value)) {
        fail("url", "{0} URL 格式不正确"); return;
    }
    if (rule.int && !/^-?\d+$/.test(F.trim(value))) {
        fail("int", "{0} 必须为整数"); return;
    }
    if (rule.number && !/^-?\d+(\.\d+)?$/.test(F.trim(value))) {
        fail("number", "{0} 必须为数字"); return;
    }
    if (rule.min !== undefined && rule.min !== null) {
        if (!/^-?\d+(\.\d+)?$/.test(F.trim(value)) || parseFloat(value) < Number(rule.min)) {
            fail("min", "{0} 不能小于 " + rule.min); return;
        }
    }
    if (rule.max !== undefined && rule.max !== null) {
        if (!/^-?\d+(\.\d+)?$/.test(F.trim(value)) || parseFloat(value) > Number(rule.max)) {
            fail("max", "{0} 不能大于 " + rule.max); return;
        }
    }
    if (rule.length !== undefined && value.length !== rule.length) {
        fail("length", "{0} 长度必须为 " + rule.length + " 位"); return;
    }
    if (rule.minlength !== undefined && value.length < rule.minlength) {
        fail("minlength", "{0} 长度不能少于 " + rule.minlength + " 个字符"); return;
    }
    if (rule.maxlength !== undefined && value.length > rule.maxlength) {
        fail("maxlength", "{0} 长度不能超过 " + rule.maxlength + " 个字符"); return;
    }
    if (F.isArray(rule["in"])) {
        var okIn = false, list = rule["in"], i;
        for (i = 0; i < list.length; i++) {
            if (String(list[i]) === value) { okIn = true; break; }
        }
        if (!okIn) { fail("in", "{0} 取值不在允许范围内"); return; }
    }
    if (rule.regex) {
        var re = (rule.regex instanceof RegExp) ? rule.regex : new RegExp(rule.regex);
        if (!re.test(value)) { fail("regex", "{0} 格式不正确"); return; }
    }
    if (rule.same || rule.confirm) {
        var target = rule.same || rule.confirm;
        if (value !== this._value(target)) { fail("same", "{0} 两次输入不一致"); return; }
    }
    if (rule.mobile && !/^1[3-9]\d{9}$/.test(value)) {
        fail("mobile", "{0} 手机号格式不正确"); return;
    }
    if (rule.alpha && !/^\w+$/.test(value)) {
        fail("alpha", "{0} 只能包含字母、数字或下划线"); return;
    }
    if (rule.between && F.isArray(rule.between)) {
        var num = parseFloat(value);
        if (!/^-?\d+(\.\d+)?$/.test(F.trim(value)) || num < rule.between[0] || num > rule.between[1]) {
            fail("between", "{0} 数值须在 " + rule.between[0] + " ~ " + rule.between[1] + " 之间"); return;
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
%>
