<%
/* ==========================================================================
 * FastAsp / Image.asp
 * 图片处理类 FastImage：格式检测、jpg 与 jfif 互转。
 *
 * 不依赖 GDI+（本机 GDIPlus.Image 不可用，Server.CreateObject 报 800401f3），
 * 通过文件头 magic bytes 识别真实格式。JFIF 本质是带 JFIF APP0 段的 JPEG，
 * 与普通 jpg 字节兼容，互转在字节层面完成，无需重编码。
 *
 * 用法：
 *   FastImage.detect("public/uploads/a.jpg")        // {ext, mime, kind, jfif}
 *   FastImage.isJfif(path) / FastImage.isJpeg(path)
 *   FastImage.convert(src, dst, "jfif")             // jpg/jfif 互转
 *   FastImage.toJfif(src, dst) / FastImage.toJpg(src, dst)
 * ========================================================================== */

var FastImage = (function () {

    /* 读取文件全部字节（纯 JScript，iso-8859-1 文本保真，避免 VBArray 不可用） */
    function _readBytes(p) {
        var st = Server.CreateObject("Adodb.Stream");
        st.Type = 1; st.Mode = 3; st.Open();
        st.LoadFromFile(F.mapPath(p));
        var txt = Server.CreateObject("Adodb.Stream");
        txt.Type = 1; txt.Mode = 3; txt.Open();
        st.CopyTo(txt);
        txt.Position = 0;
        txt.Type = 2;
        txt.Charset = "iso-8859-1";
        var raw = txt.ReadText();
        txt.Close();
        st.Close();
        var bytes = [], i;
        for (i = 0; i < raw.length; i++) bytes.push(raw.charCodeAt(i) & 255);
        return bytes;
    }

    /* 把字节数组写入文件（iso-8859-1 单字节一一映射，二进制保真）。
       按 8KB 分块 push 再 join，避免大图逐字符 += 导致的 O(n²) 字符串复制。 */
    function _writeBytes(p, bytes) {
        var chunks = [], buf = "", i, n = bytes.length, CHUNK = 8192;
        for (i = 0; i < n; i++) {
            buf += String.fromCharCode(bytes[i] & 255);
            if (buf.length >= CHUNK) { chunks.push(buf); buf = ""; }
        }
        if (buf.length) chunks.push(buf);
        var s = chunks.join("");
        var st = Server.CreateObject("Adodb.Stream");
        st.Type = 2; st.Mode = 3;
        st.Charset = "iso-8859-1";
        st.Open();
        st.WriteText(s);
        st.SaveToFile(F.mapPath(p), 2);
        st.Close();
        return true;
    }

    /* 标准 JFIF APP0 段（注入用）：FF E0 + len(16) + "JFIF\0" + 版本1.1 + 单位/密度/缩略图 */
    var JFIF_APP0 = [
        0xFF, 0xE0, 0x00, 0x10,
        0x4A, 0x46, 0x49, 0x46, 0x00,   /* "JFIF\0" */
        0x01, 0x01,                       /* 版本 1.1 */
        0x00,                             /* 单位：无 */
        0x00, 0x01,                       /* X 密度 1 */
        0x00, 0x01,                       /* Y 密度 1 */
        0x00, 0x00,                       /* 缩略图宽 */
        0x00, 0x00                        /* 缩略图高 */
    ];

    /* 依据字节数组识别图片真实格式 */
    function detectBytes(bytes) {
        var unknown = { ext: "", mime: "application/octet-stream", kind: "unknown", jfif: false };
        if (!bytes || bytes.length < 4) return unknown;

        /* JPEG：SOI(FF D8) 后首个段为 APP0 且含 "JFIF" 则为 JFIF，否则普通 jpg */
        if (bytes[0] === 0xFF && bytes[1] === 0xD8 && bytes[2] === 0xFF) {
            var jfif = false;
            if (bytes[3] === 0xE0 && bytes.length >= 11) {
                if (bytes[6] === 0x4A && bytes[7] === 0x46 && bytes[8] === 0x49 &&
                    bytes[9] === 0x46 && bytes[10] === 0x00) {
                    jfif = true;
                }
            }
            return {
                ext: jfif ? "jfif" : "jpg",
                mime: "image/jpeg",
                kind: jfif ? "jfif" : "jpeg",
                jfif: jfif
            };
        }
        /* PNG */
        if (bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4E && bytes[3] === 0x47)
            return { ext: "png", mime: "image/png", kind: "png", jfif: false };
        /* GIF */
        if (bytes[0] === 0x47 && bytes[1] === 0x49 && bytes[2] === 0x46 && bytes[3] === 0x38)
            return { ext: "gif", mime: "image/gif", kind: "gif", jfif: false };
        /* WEBP：RIFF....WEBP */
        if (bytes.length >= 12 && bytes[0] === 0x52 && bytes[1] === 0x49 && bytes[2] === 0x46 && bytes[3] === 0x46 &&
            bytes[8] === 0x57 && bytes[9] === 0x45 && bytes[10] === 0x42 && bytes[11] === 0x50)
            return { ext: "webp", mime: "image/webp", kind: "webp", jfif: false };
        /* BMP */
        if (bytes[0] === 0x42 && bytes[1] === 0x4D)
            return { ext: "bmp", mime: "image/bmp", kind: "bmp", jfif: false };
        /* ICO */
        if (bytes[0] === 0x00 && bytes[1] === 0x00 && bytes[2] === 0x01 && bytes[3] === 0x00)
            return { ext: "ico", mime: "image/x-icon", kind: "ico", jfif: false };
        return unknown;
    }

    /* 检测文件真实格式 */
    function detect(p) {
        try { return detectBytes(_readBytes(p)); }
        catch (e) { return { ext: "", mime: "application/octet-stream", kind: "unknown", jfif: false }; }
    }

    function isJfif(p) { return detect(p).jfif; }
    function isJpeg(p) { var d = detect(p); return d.kind === "jpeg" || d.jfif; }

    /* 注入 JFIF APP0 段（在 SOI 之后插入）；已是 JFIF 则原样返回 */
    function _injectJfif(bytes) {
        if (bytes[0] !== 0xFF || bytes[1] !== 0xD8) return bytes;
        if (detectBytes(bytes).jfif) return bytes;
        var out = [bytes[0], bytes[1]];
        var i;
        for (i = 0; i < JFIF_APP0.length; i++) out.push(JFIF_APP0[i]);
        for (i = 2; i < bytes.length; i++) out.push(bytes[i]);
        return out;
    }

    /* 剥离 JFIF APP0 段（首个段为 APP0 时移除），得到无 JFIF 标记的 jpg */
    function _stripJfif(bytes) {
        if (bytes.length < 6 || bytes[0] !== 0xFF || bytes[1] !== 0xD8) return bytes;
        if (!(bytes[2] === 0xFF && bytes[3] === 0xE0)) return bytes;
        var alen = (bytes[4] << 8) | bytes[5];
        var segLen = 2 + alen;                 /* marker(2) + length字段及payload(alen) */
        var out = [bytes[0], bytes[1]];
        var i;
        for (i = 2 + segLen; i < bytes.length; i++) out.push(bytes[i]);
        return out;
    }

    /* 转换：src -> dst，target ∈ {jpg, jpeg, jfif}；任何 IO 异常都收口为 ok:false，不向调用方冒泡 */
    function convert(src, dst, target) {
        var t = String(target || "").toLowerCase();
        if (t === "jpeg") t = "jpg";
        if (t !== "jpg" && t !== "jfif") {
            return { ok: false, ext: "", msg: "不支持的目标格式：" + target };
        }
        try {
            var bytes = _readBytes(src);
            var d = detectBytes(bytes);
            if (d.kind !== "jpeg" && !d.jfif) {
                return { ok: false, ext: "", msg: "源文件不是 JPEG，无法在 jpg/jfif 间转换" };
            }
            var out;
            if (t === "jfif") {
                out = _injectJfif(bytes);
            } else { /* jpg */
                out = d.jfif ? _stripJfif(bytes) : bytes;
            }
            _writeBytes(dst, out);
            return { ok: true, ext: t, msg: "已转为 " + t.toUpperCase() };
        } catch (e) {
            return { ok: false, ext: "", msg: "转换失败：" + (e && e.description ? e.description : String(e)) };
        }
    }

    function toJfif(src, dst) { return convert(src, dst, "jfif"); }
    function toJpg(src, dst) { return convert(src, dst, "jpg"); }

    return {
        detect: detect,
        detectBytes: detectBytes,
        isJfif: isJfif,
        isJpeg: isJpeg,
        convert: convert,
        toJfif: toJfif,
        toJpg: toJpg,
        _readBytes: _readBytes,
        _writeBytes: _writeBytes
    };
})();
%>
