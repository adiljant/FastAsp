<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / File.asp
 * 文件系统扩展类（静态单例 FastFile）：存在判断、读写、目录列举、
 * 大小与路径信息；路径相对站点根，内部经 F.mapPath 转物理路径
 * ========================================================================== */

var FastFile = (function () {

    function physical(p) { return F.mapPath(p); }

    function exists(p) {
        try { return F.fileExists(p) || F.dirExists(p); } catch (e) { return false; }
    }

    function isFile(p) {
        try { return F.fileExists(p); } catch (e) { return false; }
    }

    function isDir(p) {
        try { return F.dirExists(p); } catch (e) { return false; }
    }

    function read(p) {
        try { return F.readFile(p); } catch (e) { return ""; }
    }

    function write(p, text) {
        try { return F.writeFile(p, text === null || text === undefined ? "" : text); }
        catch (e) { return false; }
    }

    function append(p, text) {
        try { return F.appendFile(p, text === null || text === undefined ? "" : text); }
        catch (e) { return false; }
    }

    function mkdir(p) {
        try { return F.createDirRecursive(p); } catch (e) { return false; }
    }

    function list(dir, ext) {
        try { return F.listFiles(dir, ext); } catch (e) { return []; }
    }

    function size(p) {
        try { return F.fso().GetFile(physical(p)).Size; } catch (e) { return 0; }
    }

    function deleteFile(p) {
        try {
            var f = F.fso();
            if (f.FileExists(physical(p))) { f.DeleteFile(physical(p)); return true; }
            return false;
        } catch (e) { return false; }
    }

    function name(p) {
        try { return F.fso().GetFile(physical(p)).Name; } catch (e) {
            var s = String(p || ""), i = s.lastIndexOf("/");
            var j = s.lastIndexOf("\\");
            if (j > i) i = j;
            return i >= 0 ? s.substring(i + 1) : s;
        }
    }

    function ext(p) { return F.getExt(name(p)); }

    function basename(p) {
        var n = name(p), i = n.lastIndexOf(".");
        return i > 0 ? n.substring(0, i) : n;
    }

    function dirname(p) {
        try { return F.parentDir(p); } catch (e) { return ""; }
    }

    return {
        exists: exists,
        isFile: isFile,
        isDir: isDir,
        read: read,
        write: write,
        append: append,
        mkdir: mkdir,
        list: list,
        size: size,
        delete: deleteFile,
        name: name,
        ext: ext,
        basename: basename,
        dirname: dirname
    };
})();
%>
