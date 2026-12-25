<%
/* ==========================================================================
 * FastAsp / Captcha.asp
 * 验证码：纯 SVG 输出（不依赖 AspJpeg / GDI 等第三方组件），码值存 Session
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

    function randomCode(len) {
        var set = cfg().charset, out = "", i;
        for (i = 0; i < len; i++) {
            out += set.charAt(Math.floor(Math.random() * set.length));
        }
        return out;
    }

    /* 字符笔划骨架字模：在 10x14 归一化网格上用线段表示字符。
       SVG 标记里不再出现明文字符，避免直接查看源码读到验证码 */
    var GLYPHS = {
        "2": [[1,3,9,3],[9,3,9,11],[9,11,1,11],[1,11,1,7],[1,7,9,3]],
        "3": [[1,3,8,3],[8,3,9,5],[9,5,8,7],[8,7,9,9],[9,9,1,11],[1,11,9,11]],
        "4": [[8,11,1,4],[1,4,1,11],[1,11,9,11],[9,11,9,3],[9,3,9,11]],
        "5": [[9,3,1,3],[1,3,1,7],[1,7,8,7],[8,7,9,9],[9,9,1,11],[1,11,9,11]],
        "6": [[8,3,2,3],[2,3,1,5],[1,5,1,11],[1,11,8,11],[8,11,9,9],[9,9,1,7]],
        "7": [[1,3,9,3],[9,3,5,11],[5,11,5,11]],
        "8": [[4,2,6,2],[6,2,7,4],[7,4,6,6],[6,6,4,8],[4,8,5,10],[5,10,4,12],[3,12,7,12],[2,12,8,12],[2,10,3,8],[8,10,2,8],[2,6,8,6],[8,4,2,4],[2,2,7,2]],
        "9": [[2,7,8,3],[8,3,9,5],[9,5,8,7],[8,7,2,7],[2,7,2,11],[2,11,8,11]],
        "A": [[5,12,1,3],[1,3,9,3],[9,3,5,12],[2,12,8,12]],
        "B": [[1,3,7,3],[7,3,8,4],[8,4,7,6],[7,6,1,6],[1,6,7,9],[7,9,8,10],[8,10,7,12],[7,12,1,12]],
        "C": [[8,4,2,3],[2,3,1,5],[1,5,1,9],[1,9,2,11],[2,11,8,12],[8,12,7,10]],
        "D": [[1,3,6,3],[6,3,8,4],[8,4,7,6],[7,6,1,6],[1,6,6,9],[6,9,8,10],[8,10,7,12],[7,12,1,12]],
        "E": [[8,3,1,3],[1,3,1,12],[1,12,8,12],[8,12,1,7],[1,7,6,7]],
        "F": [[8,3,1,3],[1,3,1,12],[1,12,6,12],[6,12,1,7],[1,7,6,7]],
        "G": [[8,4,2,3],[2,3,1,5],[1,5,1,9],[1,9,2,11],[2,11,8,12],[8,12,7,10],[7,10,8,7],[8,7,5,7]],
        "H": [[1,3,1,12],[1,12,1,9],[1,9,8,9],[8,9,8,12],[8,12,8,3],[8,3,8,9],[8,9,1,9]],
        "J": [[1,12,8,12],[8,12,8,5],[8,5,7,3],[7,3,5,3],[5,3,3,3]],
        "K": [[1,3,1,12],[1,12,1,9],[1,9,4,12],[4,12,8,3],[8,3,1,9],[1,9,8,3]],
        "L": [[1,3,1,12],[1,12,8,12],[8,12,8,3]],
        "M": [[1,12,1,3],[1,3,3,9],[3,9,5,3],[5,3,7,9],[7,9,9,3],[9,3,9,12]],
        "N": [[1,12,1,3],[1,3,9,12],[9,12,9,3],[9,3,9,12]],
        "P": [[1,3,7,3],[7,3,8,4],[8,4,7,6],[7,6,1,6],[1,6,1,12],[1,12,4,12]],
        "Q": [[8,4,2,3],[2,3,1,5],[1,5,1,9],[1,9,2,11],[2,11,7,12],[7,12,9,12],[9,12,6,10],[6,10,3,7]],
        "R": [[1,3,7,3],[7,3,8,4],[8,4,7,6],[7,6,1,6],[1,6,8,12],[8,12,8,9],[8,9,4,12]],
        "S": [[8,4,7,3],[7,3,2,3],[2,3,1,5],[1,5,8,7],[8,7,9,9],[9,9,2,11],[2,11,1,12]],
        "T": [[1,3,9,3],[9,3,9,3],[5,3,5,12],[5,12,5,12]],
        "U": [[1,12,1,3],[1,3,8,3],[8,3,8,12],[8,12,1,12]],
        "V": [[1,3,5,12],[5,12,9,3],[9,3,9,3]],
        "W": [[1,3,3,12],[3,12,5,5],[5,5,7,12],[7,12,9,3],[9,3,9,3]],
        "X": [[1,3,9,12],[9,12,9,12],[9,12,1,3],[1,3,1,3]],
        "Y": [[1,3,5,7],[5,7,9,3],[9,3,9,3],[5,7,5,12]],
        "Z": [[1,3,9,3],[9,3,1,12],[1,12,9,12]]
    };

    /* 取字符的骨架线段；未定义则退化为对角线段 */
    function glyph(ch) {
        return GLYPHS[ch] || [[2, 2, 8, 12], [8, 12, 2, 12]];
    }

    /* 取当前码；不存在则生成 */
    function generate() {
        var c = cfg();
        var code = FA_Session(c.sessionKey);
        if (!code) {
            code = randomCode(c.length);
            FA_Session(c.sessionKey, code);
        }
        return code;
    }

    /* 校验（不区分大小写）；校验通过后立即销毁，防止重放 */
    function check(input) {
        var c = cfg();
        var saved = FA_Session(c.sessionKey);
        if (!saved) return false;
        var ok = F.lower(String(input || "")) === F.lower(saved);
        FA_Session(c.sessionKey, null);
        return ok;
    }

    function _rand(min, max) { return min + Math.random() * (max - min); }

    /* 输出 SVG 图片 */
    function image() {
        var c = cfg();
        var code = generate();
        var W = Security.intSafe(c.width) || 120;
        var H = Security.intSafe(c.height) || 40;
        var palette = ["#2c3e50", "#c0392b", "#2980b9", "#27ae60", "#8e44ad", "#d35400"];
        var i, x, y, ch, rotate, color;

        var svg = "<svg xmlns='http://www.w3.org/2000/svg' width='" + W + "' height='" + H +
            "' viewBox='0 0 " + W + " " + H + "'>";
        svg += "<rect width='100%' height='100%' fill='#f4f6f8'/>";

        /* 干扰线 */
        for (i = 0; i < 3; i++) {
            var x1 = _rand(0, W), y1 = _rand(0, H), x2 = _rand(0, W), y2 = _rand(0, H);
            svg += "<line x1='" + x1.toFixed(1) + "' y1='" + y1.toFixed(1) + "' x2='" +
                x2.toFixed(1) + "' y2='" + y2.toFixed(1) + "' stroke='" +
                palette[Math.floor(Math.random() * palette.length)] + "' stroke-width='1' opacity='0.5'/>";
        }

        /* 干扰点 */
        for (i = 0; i < 24; i++) {
            svg += "<circle cx='" + _rand(0, W).toFixed(1) + "' cy='" + _rand(0, H).toFixed(1) +
                "' r='1' fill='#999' opacity='0.6'/>";
        }

        /* 字符：用笔划骨架渲染，SVG 标记中不含明文字符 */
        var step = (W - 20) / code.length;
        var cellW = step, cellH = H - 12;
        var ox = 10, oy = 6;
        for (i = 0; i < code.length; i++) {
            ch = code.charAt(i);
            var segs = glyph(ch);
            var cx = ox + cellW * (i + 0.5);
            var scx = cellW / 10, scy = cellH / 14;
            color = palette[Math.floor(Math.random() * palette.length)];
            for (var s = 0; s < segs.length; s++) {
                var sg = segs[s];
                var ax = cx - scx * sg[0], ay = oy + scy * sg[1];
                var bx = cx + scx * sg[2], by = oy + scy * sg[3];
                svg += "<line x1='" + ax.toFixed(1) + "' y1='" + ay.toFixed(1) +
                    "' x2='" + bx.toFixed(1) + "' y2='" + by.toFixed(1) +
                    "' stroke='" + color + "' stroke-width='2.4' stroke-linecap='round' opacity='0.92'/>";
            }
        }
        svg += "</svg>";

        Response.ContentType = "image/svg+xml; charset=utf-8";
        Response.Charset = "utf-8";
        Response.Write(svg);
        Response.End();
    }

    return { generate: generate, check: check, image: image };
})();
%>
