<%
/* ==========================================================================
 * FastAsp / Upload.asp
 * 上传类：解析 multipart/form-data（Adodb.Stream 二进制流），支持多文件、
 * 扩展名校验、单文件/总大小限制、目录自动创建、随机命名 / 覆盖策略
 *
 * 用法（控制器内）：
 *   var up = FastAsp.uploader;
 *   up.parse({
 *       savePath: "public/uploads",
 *       allowExt: "jpg,png,gif,bmp,webp",
 *       maxSize: 2*1048576,        // 总大小（字节），或 "2Mb"
 *       maxFileSize: 2*1048576,    // 单文件大小
 *       charset: "utf-8",
 *       overwrite: false,
 *       randomName: true
 *   });
 *   if (up.error) { this.error(up.error); return; }
 *   var count = up.save("file1", { savePath: "public/uploads" });
 * ========================================================================== */

function FastUploader(request) {
    this.req = request;
    this.fields = {};
    this.files = [];
    this.master = null;
    this.boundary = "";
    this.parsed = false;
    this.error = "";
    this.cfg = {
        savePath: "public/uploads",
        allowExt: "*",
        maxSize: -1,
        maxFileSize: -1,
        charset: "utf-8",
        overwrite: false,
        randomName: true
    };
}

/* ---------------- 内部工具 ---------------- */

FastUploader.prototype._asciiBytes = function (s) {
    var out = [], i;
    for (i = 0; i < s.length; i++) out.push(s.charCodeAt(i) & 255);
    return out;
};

FastUploader.prototype._indexOf = function (arr, seq, from) {
    var i, j;
    outer: for (i = from; i <= arr.length - seq.length; i++) {
        for (j = 0; j < seq.length; j++) {
            if (arr[i + j] !== seq[j]) continue outer;
        }
        return i;
    }
    return -1;
};

/* 从主流指定区间解码为文本 */
FastUploader.prototype._decodeRange = function (start, length, charset) {
    if (length <= 0) return "";
    var st = Server.CreateObject("Adodb.Stream");
    st.Type = 1; st.Mode = 3; st.Open();
    this.master.Position = start;
    this.master.CopyTo(st, length);
    st.Position = 0;
    st.Type = 2;
    st.Charset = charset || this.cfg.charset || "utf-8";
    var s = st.ReadText();
    st.Close();
    return s;
};

FastUploader.prototype._parseHeader = function (headerText) {
    var info = { name: "", fileName: "", contentType: "" };
    var lines = headerText.split(/\r\n|\r|\n/);
    var i, m;
    for (i = 0; i < lines.length; i++) {
        var line = lines[i];
        if (/content-disposition:/i.test(line)) {
            m = line.match(/name\s*=\s*"([^"]*)"/i);
            if (m) info.name = m[1];
            m = line.match(/filename\s*=\s*"([^"]*)"/i);
            if (m) info.fileName = m[1];
        } else if (/content-type:/i.test(line)) {
            info.contentType = F.trim(line.replace(/content-type:/i, ""));
        }
    }
    return info;
};

FastUploader.prototype._extAllowed = function (ext) {
    var allow = String(this.cfg.allowExt || "*").toLowerCase();
    if (allow === "*" || allow === "") return true;
    var rawList = allow.replace(/\./g, "").split(/[,;]/), list = [];
    for (var li = 0; li < rawList.length; li++) {
        var itemExt = F.trim(rawList[li]);
        if (itemExt) list.push(itemExt);
    }
    if (!list.length) return false;
    /* .jfif 是带 JFIF 段的 JPEG，与 jpg/jpeg 字节兼容：白名单含 jpg/jpeg 时一并放行 */
    if (ext === "jfif" && (F.inArray(list, "jpg") || F.inArray(list, "jpeg"))) return true;
    return F.inArray(list, ext.toLowerCase());
};

/* ---------------- 解析 ---------------- */

FastUploader.prototype.parse = function (options) {
    var self = this;
    F.extend(this.cfg, options || {});
    this.cfg.maxSize = F.sizeToBytes(this.cfg.maxSize);
    this.cfg.maxFileSize = F.sizeToBytes(this.cfg.maxFileSize);

    var ctRaw = this.req.header("Content-Type");
    var ct = ctRaw.toLowerCase();
    if (ct.indexOf("multipart/form-data") < 0) {
        this.error = "请求不是 multipart/form-data 类型";
        return false;
    }
    /* 分隔符区分大小写：必须从原始（未小写化）的 Content-Type 提取 */
    var bm = ctRaw.match(/boundary\s*=\s*"?([^;"']+)"?/);
    if (!bm) { this.error = "未找到 boundary"; return false; }
    this.boundary = bm[1];

    var total = Request.TotalBytes;
    if (this.cfg.maxSize > 0 && total > this.cfg.maxSize) {
        this.error = "上传总大小超过限制";
        return false;
    }

    /* 读入主流 */
    this.master = Server.CreateObject("Adodb.Stream");
    this.master.Type = 1; this.master.Mode = 3; this.master.Open();
    var read = 0, chunk;
    var bs = 16384;
    while (read < total) {
        var n = Math.min(bs, total - read);
        chunk = Request.BinaryRead(n);
        this.master.Write(chunk);
        read += n;
    }
    /* 纯 JScript 读取字节：把主流二进制复制到临时流，转 iso-8859-1 文本
       （字节 0-255 与 U+0000-U+00FF 一一对应），再按 charCodeAt 还原字节。
       本 IIS 的 JScript 引擎无法 new VBArray（报“缺少 VBArray”），故不用 SAFEARRAY 转换。
       主流 this.master 保持二进制，供 save() / _decodeRange 的 CopyTo 使用。 */
    this.master.Position = 0;
    var txt = Server.CreateObject("Adodb.Stream");
    txt.Type = 1; txt.Mode = 3; txt.Open();
    this.master.CopyTo(txt);
    txt.Position = 0;
    txt.Type = 2;
    txt.Charset = "iso-8859-1";
    var rawText = txt.ReadText();
    txt.Close();
    this.master.Position = 0;
    var bytes = [];
    for (var bi = 0; bi < rawText.length; bi++) bytes.push(rawText.charCodeAt(bi) & 255);
    if (bytes.length === 0) {
        this.error = "上传数据读取失败（二进制流无法解析）";
        return false;
    }

    var delim = this._asciiBytes("--" + this.boundary);
    var delimLen = delim.length;
    var CRLF = [13, 10];

    var pos = this._indexOf(bytes, delim, 0);
    if (pos < 0) { this.error = "boundary 未匹配"; return false; }
    pos += delimLen + 2; /* 跳过 boundary 行尾 CRLF */

    while (true) {
        var next = this._indexOf(bytes, delim, pos);
        if (next < 0) break;

        /* 头/体分隔 CRLFCRLF */
        var sep = this._indexOf(bytes, [13, 10, 13, 10], pos);
        if (sep < 0 || sep > next) break;

        var headerStart = pos;
        var headerLen = sep - pos;
        var bodyStart = sep + 4;
        var bodyEnd = next - 2; /* 去掉文件体前的 CRLF */
        if (bodyEnd < bodyStart) bodyEnd = bodyStart;

        var headerText = this._decodeRange(headerStart, headerLen, this.cfg.charset);
        var info = this._parseHeader(headerText);

        if (info.fileName && F.trim(info.fileName) !== "") {
            var size = bodyEnd - bodyStart;
            if (this.cfg.maxFileSize > 0 && size > this.cfg.maxFileSize) {
                this.error = "文件 " + info.fileName + " 超过单文件大小限制";
                return false;
            }
            var localName = info.fileName.replace(/\//g, "\\").replace(/\0/g, "");
            var baseName = localName;
            var bs2 = localName.lastIndexOf("\\");
            if (bs2 >= 0) baseName = localName.substring(bs2 + 1);
            var ext = "";
            var dot = baseName.lastIndexOf(".");
            if (dot >= 0) ext = baseName.substring(dot + 1).toLowerCase();

            if (!this._extAllowed(ext)) {
                this.error = "不允许上传 ." + ext + " 类型文件";
                return false;
            }

            var item = {
                fieldName: info.name,
                fileName: baseName,
                localName: localName,
                contentType: info.contentType || "application/octet-stream",
                ext: ext,
                size: size,
                start: bodyStart,
                saved: false,
                savedPath: "",
                savedUrl: ""
            };
            this.files.push(item);
            this._addField(info.name, baseName);
        } else {
            var fieldValue = this._decodeRange(bodyStart, bodyEnd - bodyStart, this.cfg.charset);
            this._addField(info.name, fieldValue);
        }

        pos = next + delimLen;
        /* 结束标记 -- */
        if (bytes[pos] === 45 && bytes[pos + 1] === 45) break;
        pos += 2;
    }

    this.parsed = true;
    return true;
};

FastUploader.prototype._addField = function (name, value) {
    if (this.fields[name] === undefined) {
        this.fields[name] = value;
    } else if (this.fields[name] instanceof Array) {
        this.fields[name].push(value);
    } else {
        this.fields[name] = [this.fields[name], value];
    }
};

FastUploader.prototype.field = function (name) {
    return this.fields[name] === undefined ? "" : this.fields[name];
};

/* 按表单名取文件：单文件返回对象，多文件返回数组，未找到返回 null */
FastUploader.prototype.file = function (name) {
    var hit = [];
    for (var i = 0; i < this.files.length; i++) {
        if (this.files[i].fieldName.toLowerCase() === String(name).toLowerCase()) hit.push(this.files[i]);
    }
    if (hit.length === 0) return null;
    if (hit.length === 1) return hit[0];
    return hit;
};

/* 保存指定表单名的文件；opts: { savePath, newName, overwrite, randomName, imageConvert }
   imageConvert: "jpg" / "jfif"，对 JPEG 族文件（jpg/jpeg/jfif）在落盘后做格式互转，
   并同步修正扩展名与记录；非 JPEG 文件忽略。 */
FastUploader.prototype.save = function (fieldName, opts) {
    opts = opts || {};
    var savePath = opts.savePath || this.cfg.savePath;
    var overwrite = (opts.overwrite !== undefined) ? opts.overwrite : this.cfg.overwrite;
    var randomName = (opts.randomName !== undefined) ? opts.randomName : this.cfg.randomName;
    var imgConvert = opts.imageConvert ? String(opts.imageConvert).toLowerCase() : "";
    if (imgConvert === "jpeg") imgConvert = "jpg";
    var count = 0;

    var target = F.mapPath(savePath);
    F.createDirRecursive(target);
    if (target.slice(-1) !== "\\") target += "\\";

    for (var i = 0; i < this.files.length; i++) {
        var item = this.files[i];
        if (fieldName && item.fieldName.toLowerCase() !== String(fieldName).toLowerCase()) continue;

        var finalName;
        if (opts.newName) finalName = opts.newName + (item.ext ? "." + item.ext : "");
        else if (randomName) finalName = F.formatDate(new Date(), "yyyyMMddHHmmss") + F.randomNum(4) + (item.ext ? "." + item.ext : "");
        else finalName = item.fileName;

        /* 图片格式互转：对 JPEG 族（jpg/jpeg/jfif），目标扩展名先确定，
           直接读取上传字节做转换后写入，不产生临时文件 */
        var outExt = item.ext;
        if (imgConvert && (item.ext === "jpg" || item.ext === "jpeg" || item.ext === "jfif")) {
            outExt = imgConvert;
            if (finalName.lastIndexOf(".") > 0) {
                finalName = finalName.substring(0, finalName.lastIndexOf(".")) + "." + imgConvert;
            } else {
                finalName += "." + imgConvert;
            }
        }

        var filePath = target + finalName;
        if (!overwrite) {
            filePath = this._uniquePath(filePath);
            finalName = filePath.split(/[\\\/]/).pop();
        }

        var out = Server.CreateObject("Adodb.Stream");
        out.Type = 1; out.Mode = 3; out.Open();
        this.master.Position = item.start;
        this.master.CopyTo(out, item.size);

        if (outExt !== item.ext) {
            /* 需要转换：先把上传字节写入临时源，经 FastImage 转换后写入目标 */
            var tmpSrc = filePath + ".tmp";
            out.SaveToFile(tmpSrc, 2);
            out.Close();
            var conv = FastImage.convert(tmpSrc, filePath, outExt);
            if (!conv.ok) {
                /* 转换失败：保留原始字节文件（用原扩展名） */
                var fb = Server.CreateObject("Adodb.Stream");
                fb.Type = 1; fb.Mode = 3; fb.Open();
                fb.LoadFromFile(tmpSrc);
                var origName = finalName.substring(0, finalName.lastIndexOf(".")) + "." + item.ext;
                fb.SaveToFile(target + origName, overwrite ? 2 : 1);
                fb.Close();
                finalName = origName;
                outExt = item.ext;
                filePath = target + finalName;
            }
            var fso0 = Server.CreateObject("Scripting.FileSystemObject");
            if (F.fileExists(tmpSrc)) fso0.DeleteFile(tmpSrc, true);
            if (conv.ok) item.converted = outExt;
        } else {
            out.SaveToFile(filePath, overwrite ? 2 : 1);
            out.Close();
        }

        item.saved = true;
        item.savedPath = filePath;
        item.fileName = finalName;
        item.savedExt = outExt;
        item.savedUrl = "/" + F.joinPath(savePath, finalName).replace(/\\/g, "/");
        count++;
    }
    return count;
};

FastUploader.prototype.close = function () {
    if (this.master) { try { this.master.Close(); } catch (e) { } this.master = null; }
};

FastUploader.prototype._uniquePath = function (path) {
    var o = Server.CreateObject("Scripting.FileSystemObject");
    if (!o.FileExists(path)) return path;
    var dot = path.lastIndexOf(".");
    var base = dot >= 0 ? path.substring(0, dot) : path;
    var suffix = dot >= 0 ? path.substring(dot) : "";
    var i = 1, candidate;
    do {
        candidate = base + "(" + i + ")" + suffix;
        i++;
    } while (o.FileExists(candidate));
    return candidate;
};
%>
