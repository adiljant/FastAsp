<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Hash.asp
 * 加密与密码哈希模块（经典 ASP JScript 5.8，ECMAScript 3 兼容）
 *
 *   - md5(str)                 RFC 1321 MD5，输出 32 位十六进制小写
 *   - password_hash(plain)     随机加盐哈希，产出自描述存储串 $fa$<salt>$<digest>
 *   - password_verify(plain, stored)  恒定时间比对，校验明文与存储串是否匹配
 *   - randomSalt(len)          生成随机盐
 *   - hashEqual(a, b)          恒定时间字符串比对
 *
 * 说明：经典 ASP 环境无法使用 PHP password_hash 的 bcrypt / argon2，本模块以
 * MD5 加盐多轮派生作为可落地的替代方案；安全要求极高的站点应在可扩展层接入
 * 更强的 COM / 系统加密组件。
 * ========================================================================== */

/* ------------------------------ MD5 内核 ------------------------------ */

function _md5SafeAdd(x, y) {
    var lsw = (x & 0xFFFF) + (y & 0xFFFF);
    var msw = (x >> 16) + (y >> 16) + (lsw >> 16);
    return (msw << 16) | (lsw & 0xFFFF);
}

function _md5Rot(num, cnt) {
    return (num << cnt) | (num >>> (32 - cnt));
}

function _md5Cmn(q, a, b, x, s, t) {
    return _md5SafeAdd(_md5Rot(_md5SafeAdd(_md5SafeAdd(a, q), _md5SafeAdd(x, t)), s), b);
}

function _md5FF(a, b, c, d, x, s, t) { return _md5Cmn((b & c) | ((~b) & d), a, b, x, s, t); }
function _md5GG(a, b, c, d, x, s, t) { return _md5Cmn((b & d) | (c & (~d)), a, b, x, s, t); }
function _md5HH(a, b, c, d, x, s, t) { return _md5Cmn(b ^ c ^ d, a, b, x, s, t); }
function _md5II(a, b, c, d, x, s, t) { return _md5Cmn(c ^ (b | (~d)), a, b, x, s, t); }

/* 字符串 -> UTF-8 原始串（每字符一个字节） */
function _md5Utf8Rstr(str) {
    return unescape(encodeURIComponent(str));
}

/* 原始串 -> 32 位小端字数组（预填 0，避免稀疏数组洞） */
function _md5Rstr2Binl(input) {
    var output = [], i, length8 = input.length * 8;
    for (i = 0; i < ((input.length >> 2) || 1); i++) output[i] = 0;
    for (i = 0; i < length8; i += 8) {
        output[i >> 5] |= (input.charCodeAt(i / 8) & 255) << (i % 32);
    }
    return output;
}

/* 32 位字数组 -> 原始字节串 */
function _md5Binl2Rstr(input) {
    var output = "", length32 = input.length * 32, i;
    for (i = 0; i < length32; i += 8) {
        output += String.fromCharCode((input[i >> 5] >>> (i % 32)) & 255);
    }
    return output;
}

/* 原始字节串 -> 十六进制 */
function _md5Rstr2Hex(input) {
    var hex = "0123456789abcdef", output = "", x, i;
    for (i = 0; i < input.length; i++) {
        x = input.charCodeAt(i);
        output += hex.charAt((x >>> 4) & 15) + hex.charAt(x & 15);
    }
    return output;
}

function _md5Core(x, len) {
    x[len >> 5] |= 0x80 << (len % 32);
    x[(((len + 64) >>> 9) << 4) + 14] = len;

    var a = 1732584193, b = -271733879, c = -1732584194, d = 271733878;
    var i, oa, ob, oc, od;

    for (i = 0; i < x.length; i += 16) {
        oa = a; ob = b; oc = c; od = d;

        a = _md5FF(a, b, c, d, x[i + 0], 7, -680876936);
        d = _md5FF(d, a, b, c, x[i + 1], 12, -389564586);
        c = _md5FF(c, d, a, b, x[i + 2], 17, 606105819);
        b = _md5FF(b, c, d, a, x[i + 3], 22, -1044525330);
        a = _md5FF(a, b, c, d, x[i + 4], 7, -176418897);
        d = _md5FF(d, a, b, c, x[i + 5], 12, 1200080426);
        c = _md5FF(c, d, a, b, x[i + 6], 17, -1473231341);
        b = _md5FF(b, c, d, a, x[i + 7], 22, -45705983);
        a = _md5FF(a, b, c, d, x[i + 8], 7, 1770035416);
        d = _md5FF(d, a, b, c, x[i + 9], 12, -1958414417);
        c = _md5FF(c, d, a, b, x[i + 10], 17, -42063);
        b = _md5FF(b, c, d, a, x[i + 11], 22, -1990404162);
        a = _md5FF(a, b, c, d, x[i + 12], 7, 1804603682);
        d = _md5FF(d, a, b, c, x[i + 13], 12, -40341101);
        c = _md5FF(c, d, a, b, x[i + 14], 17, -1502002290);
        b = _md5FF(b, c, d, a, x[i + 15], 22, 1236535329);

        a = _md5GG(a, b, c, d, x[i + 1], 5, -165796510);
        d = _md5GG(d, a, b, c, x[i + 6], 9, -1069501632);
        c = _md5GG(c, d, a, b, x[i + 11], 14, 643717713);
        b = _md5GG(b, c, d, a, x[i + 0], 20, -373897302);
        a = _md5GG(a, b, c, d, x[i + 5], 5, -701558691);
        d = _md5GG(d, a, b, c, x[i + 10], 9, 38016083);
        c = _md5GG(c, d, a, b, x[i + 15], 14, -660478335);
        b = _md5GG(b, c, d, a, x[i + 4], 20, -405537848);
        a = _md5GG(a, b, c, d, x[i + 9], 5, 568446438);
        d = _md5GG(d, a, b, c, x[i + 14], 9, -1019803690);
        c = _md5GG(c, d, a, b, x[i + 3], 14, -187363961);
        b = _md5GG(b, c, d, a, x[i + 8], 20, 1163531501);
        a = _md5GG(a, b, c, d, x[i + 13], 5, -1444681467);
        d = _md5GG(d, a, b, c, x[i + 2], 9, -51403784);
        c = _md5GG(c, d, a, b, x[i + 7], 14, 1735328473);
        b = _md5GG(b, c, d, a, x[i + 12], 20, -1926607734);

        a = _md5HH(a, b, c, d, x[i + 5], 4, -378558);
        d = _md5HH(d, a, b, c, x[i + 8], 11, -2022574463);
        c = _md5HH(c, d, a, b, x[i + 11], 16, 1839030562);
        b = _md5HH(b, c, d, a, x[i + 14], 23, -35309556);
        a = _md5HH(a, b, c, d, x[i + 1], 4, -1530992060);
        d = _md5HH(d, a, b, c, x[i + 4], 11, 1272893353);
        c = _md5HH(c, d, a, b, x[i + 7], 16, -155497632);
        b = _md5HH(b, c, d, a, x[i + 10], 23, -1094730640);
        a = _md5HH(a, b, c, d, x[i + 13], 4, 681279174);
        d = _md5HH(d, a, b, c, x[i + 0], 11, -358537222);
        c = _md5HH(c, d, a, b, x[i + 3], 16, -722521979);
        b = _md5HH(b, c, d, a, x[i + 6], 23, 76029189);
        a = _md5HH(a, b, c, d, x[i + 9], 4, -640364487);
        d = _md5HH(d, a, b, c, x[i + 12], 11, -421815835);
        c = _md5HH(c, d, a, b, x[i + 15], 16, 530742520);
        b = _md5HH(b, c, d, a, x[i + 2], 23, -995338651);

        a = _md5II(a, b, c, d, x[i + 0], 6, -198630844);
        d = _md5II(d, a, b, c, x[i + 7], 10, 1126891415);
        c = _md5II(c, d, a, b, x[i + 14], 15, -1416354905);
        b = _md5II(b, c, d, a, x[i + 5], 21, -57434055);
        a = _md5II(a, b, c, d, x[i + 12], 6, 1700485571);
        d = _md5II(d, a, b, c, x[i + 3], 10, -1894986606);
        c = _md5II(c, d, a, b, x[i + 10], 15, -1051523);
        b = _md5II(b, c, d, a, x[i + 1], 21, -2054922799);
        a = _md5II(a, b, c, d, x[i + 8], 6, 1873313359);
        d = _md5II(d, a, b, c, x[i + 15], 10, -30611744);
        c = _md5II(c, d, a, b, x[i + 6], 15, -1560198380);
        b = _md5II(b, c, d, a, x[i + 13], 21, 1309151649);
        a = _md5II(a, b, c, d, x[i + 4], 6, -145523070);
        d = _md5II(d, a, b, c, x[i + 11], 10, -1120210379);
        c = _md5II(c, d, a, b, x[i + 2], 15, 718787259);
        b = _md5II(b, c, d, a, x[i + 9], 21, -343485551);

        a = _md5SafeAdd(a, oa); b = _md5SafeAdd(b, ob);
        c = _md5SafeAdd(c, oc); d = _md5SafeAdd(d, od);
    }
    return [a, b, c, d];
}

/* ------------------------------ 对外 API ------------------------------ */

var Hash = (function () {

    /* 明文 -> 32 位 MD5 十六进制 */
    function md5(str) {
        str = String(str == null ? "" : str);
        var raw = _md5Utf8Rstr(str);
        return _md5Rstr2Hex(_md5Binl2Rstr(_md5Core(_md5Rstr2Binl(raw), raw.length * 8)));
    }

    /* 生成随机盐（默认 16 位字母数字） */
    function randomSalt(len) {
        var chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
        var n = len || 16, out = "", i;
        for (i = 0; i < n; i++) {
            out += chars.charAt(Math.floor(Math.random() * chars.length));
        }
        return out;
    }

    /* 派生摘要：两轮 MD5，盐 + 明文混合 */
    function _digest(salt, plain) {
        return md5(md5(salt + plain) + salt + plain);
    }

    /* 密码哈希：返回 $fa$<salt>$<digest>，可直接入库 */
    function password_hash(plain) {
        plain = String(plain == null ? "" : plain);
        var salt = randomSalt(16);
        return "$fa$" + salt + "$" + _digest(salt, plain);
    }

    /* 恒定时间比对，降低时序侧信道风险 */
    function hashEqual(a, b) {
        a = String(a == null ? "" : a);
        b = String(b == null ? "" : b);
        if (a.length !== b.length) return false;
        var diff = 0, i;
        for (i = 0; i < a.length; i++) {
            diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
        }
        return diff === 0;
    }

    /* 校验明文是否匹配存储哈希；兼容旧的纯 MD5 存储串 */
    function password_verify(plain, stored) {
        plain = String(plain == null ? "" : plain);
        stored = String(stored == null ? "" : stored);
        if (!stored) return false;

        if (stored.indexOf("$fa$") === 0) {
            var parts = stored.split("$");
            if (parts.length < 4) return false;
            var salt = parts[2], digest = parts[3];
            return hashEqual(_digest(salt, plain), digest);
        }
        /* 兼容历史纯 MD5 口令 */
        return hashEqual(md5(plain), stored);
    }

    return {
        md5: md5,
        randomSalt: randomSalt,
        password_hash: password_hash,
        password_verify: password_verify,
        hashEqual: hashEqual
    };
})();
%>
