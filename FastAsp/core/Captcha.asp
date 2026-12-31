<%
/* ==========================================================================
 * FastAsp / Captcha.asp
 * 验证码：纯 SVG 输出（不依赖 AspJpeg / GDI 等第三方组件），码值存 Session
 * 渲染：粗体文本逐字符（随机颜色 / ±13° 倾斜 / 纵向抖动），保证清晰可读；
 *       叠加低透明干扰线与稀疏干扰点，兼顾可读与防机读。
 * 配置（ThinkPHP 风格 captcha 分组）：
 *   captcha: { length: 4, width: 120, height: 40, charset: "ABCDEFGHJKLMNPQRSTUVWXYZ23456789",
 *              sessionKey: "FastAspCaptcha", expire: 600 }
 * 用法：
 *   页面：<img src="/captcha.asp" onclick="this.src='/captcha.asp?_='+Math.random()" />
 *   校验：if (!Captcha.check(this.req.post("captcha"))) { this.error("验证码错误"); return; }
 * ========================================================================== */

var Captcha = (function () {

    function cfg() {
        var c = (typeof Config === "function") ? Config("captcha") : null;
        return F.extend({
            length: 4,
            width: 120,
            height: 40,
            charset: "ABCDEFGHJKLMNPQRSTUVWXYZ23456789",
            sessionKey: "FastAspCaptcha",
            expire: 600
        }, c || {});
    }

    /* 码值生成：走 F.randomFromCharset（GUID 熵池 + 拒绝采样），避免 Math.random 可预测 */
    function randomCode(len) {
        return F.randomFromCharset(len, cfg().charset);
    }

    /* Session 里存 {code, at(毫秒时间戳)}；兼容旧版纯字符串值 */
    function loadSaved(key) {
        var raw = FA_Session(key);
        if (!raw) return null;
        raw = String(raw);
        if (raw.charAt(0) === "{") {
            try { var o = Json.parse(raw); if (o && o.code) return o; } catch (e) { }
        }
        return { code: raw, at: 0 };
    }

    function expired(c, saved) {
        var ttl = Security.intSafe(c.expire) * 1000;
        if (ttl <= 0 || !saved.at) return false;   /* expire<=0 或旧版无时间戳：不判过期 */
        return (new Date().getTime() - saved.at) > ttl;
    }

    /* 取当前码；不存在或已过期则生成。force 为真时忽略已有码，强制生成新码（刷新场景） */
    function generate(force) {
        var c = cfg();
        var saved = loadSaved(c.sessionKey);
        var code = saved ? saved.code : "";
        if ((!code) || force || expired(c, saved)) {
            code = randomCode(c.length);
            FA_Session(c.sessionKey, Json.stringify({ code: code, at: new Date().getTime() }));
        }
        return code;
    }

    /* 校验（不区分大小写，校验 captcha.expire 有效期）；无论对错校验后立即销毁，防止重放 */
    function check(input) {
        var c = cfg();
        var saved = loadSaved(c.sessionKey);
        if (!saved || !saved.code) return false;
        var ok = F.lower(String(input || "")) === F.lower(saved.code) && !expired(c, saved);
        FA_Session(c.sessionKey, null);
        return ok;
    }

    function _rand(min, max) { return min + Math.random() * (max - min); }

    /* 输出 SVG 图片：粗体文本逐字符渲染，保证可读；叠加轻量干扰线 / 点
       每次刷新强制生成新码（force=true），避免只换颜色不换码 */
    function image() {
        var c = cfg();
        var code = generate(true);
        var W = Security.intSafe(c.width) || 120;
        var H = Security.intSafe(c.height) || 40;
        var palette = ["#2c3e50", "#c0392b", "#2980b9", "#27ae60", "#8e44ad", "#d35400"];
        var i, x, ch, color, rotate, dy, cx, baseline, fontSize;

        var svg = "<svg xmlns='http://www.w3.org/2000/svg' width='" + W + "' height='" + H +
            "' viewBox='0 0 " + W + " " + H + "'>";
        svg += "<rect width='100%' height='100%' fill='#f4f6f8'/>";

        /* 干扰线（低透明，避免遮挡字符） */
        for (i = 0; i < 3; i++) {
            var x1 = _rand(0, W), y1 = _rand(0, H), x2 = _rand(0, W), y2 = _rand(0, H);
            svg += "<line x1='" + x1.toFixed(1) + "' y1='" + y1.toFixed(1) + "' x2='" +
                x2.toFixed(1) + "' y2='" + y2.toFixed(1) + "' stroke='" +
                palette[Math.floor(Math.random() * palette.length)] + "' stroke-width='1' opacity='0.35'/>";
        }

        /* 干扰点（稀疏，轻干扰） */
        for (i = 0; i < 14; i++) {
            svg += "<circle cx='" + _rand(0, W).toFixed(1) + "' cy='" + _rand(0, H).toFixed(1) +
                "' r='1' fill='#999' opacity='0.5'/>";
        }

        /* 字符：粗体文本，逐字符随机颜色 + 旋转 + 纵向抖动，保证清晰可读 */
        var step = (W - 20) / code.length;
        var ox = 10;
        fontSize = Math.round(H * 0.66);
        baseline = H * 0.68;
        for (i = 0; i < code.length; i++) {
            ch = code.charAt(i);
            cx = ox + step * (i + 0.5);
            color = palette[Math.floor(Math.random() * palette.length)];
            rotate = (Math.random() * 26 - 13).toFixed(1);   /* ±13° 随机倾斜 */
            dy = (Math.random() * 5 - 2.5).toFixed(1);        /* 纵向抖动 */
            svg += "<text x='" + cx.toFixed(1) + "' y='" + baseline.toFixed(1) + "' dy='" + dy + "'" +
                " fill='" + color + "' font-family='Verdana, Arial, Helvetica, sans-serif'" +
                " font-size='" + fontSize + "' font-weight='bold' text-anchor='middle'" +
                " transform='rotate(" + rotate + " " + cx.toFixed(1) + " " + baseline.toFixed(1) + ")'>" +
                ch + "</text>";
        }
        svg += "</svg>";

        Response.AddHeader("Cache-Control", "no-store, no-cache, must-revalidate");
        Response.AddHeader("Pragma", "no-cache");
        Response.ContentType = "image/svg+xml; charset=utf-8";
        Response.Charset = "utf-8";
        Response.Write(svg);
        Response.End();
    }

    return { generate: generate, check: check, image: image };
})();
%>
