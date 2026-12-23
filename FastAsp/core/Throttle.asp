<%@ Language="JScript" CodePage="65001" %>
<%
/* ==========================================================================
 * FastAsp / Throttle.asp
 * 文件缓存固定窗口限流器（对齐 FastPHP Throttle 思路）
 *   FastThrottle.check(key, max, windowSec)  当前窗口是否允许通过
 *   FastThrottle.remaining(key, max, windowSec) 窗口内剩余可用次数
 *   FastThrottle.reset(key)                  清空计数
 * 计数记录落文件缓存，windowSec 秒为一个固定窗口；超窗后重新计数
 * ========================================================================== */

var FastThrottle = (function () {

    function recordKey(key) { return "throttle:" + key; }

    /* 读取当前窗口记录；超窗则重置 */
    function load(key, windowSec) {
        var ck = recordKey(key);
        var now = new Date().getTime();
        var rec = Cache.get(ck, null);
        if (!rec || now > rec.resetAt) {
            rec = { count: 0, resetAt: now + windowSec * 1000 };
        }
        return rec;
    }

    function check(key, max, windowSec) {
        max = Security.intSafe(max || 10);
        windowSec = Security.intSafe(windowSec || 60);
        var rec = load(key, windowSec);
        rec.count += 1;
        Cache.set(recordKey(key), rec, windowSec);
        return rec.count <= max;
    }

    function remaining(key, max, windowSec) {
        max = Security.intSafe(max || 10);
        windowSec = Security.intSafe(windowSec || 60);
        var rec = load(key, windowSec);
        return Math.max(0, max - rec.count);
    }

    function reset(key) { Cache.delete(recordKey(key)); }

    return {
        check: check,
        allow: check,
        remaining: remaining,
        reset: reset
    };
})();
%>
