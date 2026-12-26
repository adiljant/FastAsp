---
sidebar_position: 11
slug: /debug
---

# 调试

## 调试模式

应用配置开启 `debug`：

```js
AppConfig = { debug: true };
```

开启后：

- 错误页展示异常位置、错误号与消息详情；
- 模板未找到时返回注释提示（`debug: false` 时则为 404）；
- 便于在老 ASP 环境定位问题。上线前请关闭。

## 输出调试信息

控制器 / 视图 / 公共函数中可用：

```js
var str = dump(obj);        // 对象转字符串（F.dump）
Log.debug("当前参数：" + Json.stringify(this.req.all()));
```

## 常用排查清单

页面 500 / 组件未找到时，依次检查：

1. IIS 已开启 **ASP** 功能，允许 JScript；
2. 站点启用**父路径**；
3. 页面编码为 UTF-8（`CodePage="65001"`）；
4. `public/uploads`、`public/data`、`public/cache`、`public/logs` 有写入权限；
5. 数据库连接串 / 驱动配置正确；
6. 打开 `debug: true` 查看详细错误位置；
7. 查看 `public/logs/` 下当天日志。

## 常见问题

### 控制器动作不执行

- 动作名大小写：路由查找忽略大小写，但方法名需与定义一致；
- 控制器文件名须为 `XxxController.asp`，变量名同为 `XxxController`；
- 动作返回前不要遗漏 `return`。

### 模板变量为空

- 确认 `assign` 的键名与模板中裸变量 / `viewData.键名` 一致；
- 视图把合法标识符键名编译为局部变量（`var 键 = __data["键"]`），裸变量可直接解析；也可用 `viewData.xxx`、`$.xxx`；
- 键名含 `-`、空格、中文等非标识符字符时，只能用 `viewData["键名"]` 读取。
- 模板语法错误：`debug: true` 输出 `<!-- 模板编译错误[...] -->` 注释；`debug: false` 输出空内容并写 `Log.error`，不暴露行号与错误号。
- Ajax / JSON 请求的未捕获异常返回 **500** + `{"code":0,"msg":"服务器内部错误"}`（debug 时带位置与详情）。

### 中文乱码

- 入口与应用配置 `charset: "utf-8"`；
- 模板文件以 UTF-8 保存；
- 上传文本解码字符集与浏览器一致。

### IIS 环境特有错误

| 现象 | 原因与处理 |
| --- | --- |
| 全站 500，入口只剩注释 | 入口 / 模板里用了 `<%-- --%>`（VBScript 注释）或漏逗号等语法错误，JScript 编译失败静默不执行；改 `<% // %>` 并检查逗号、引号、括号 |
| 500.19（配置节无法识别） | IIS 未安装 Request Filtering 模块却写了 `<requestFiltering>`；删除该节，改用仓库自带的 URL Rewrite 拦截规则 |
| “缺少 VBArray” / 上传解析失败 | 部分 JScript 宿主不提供 `VBArray`；框架上传已改用 iso-8859-1 字节保真文本读取，不依赖 VBArray。自行扩展时也不要使用 `new VBArray(...)` |
| ASP 0206（BinaryRead 不能调用） | 在 `Request.BinaryRead` 之前访问了 `Request.Form` / `Request.QueryString` 集合；multipart 请求须先读二进制体。框架已自动处理，自定义代码注意顺序 |
| ASP 0156（头已发送） | 先 `Response.Write` 了内容再改状态码 / 响应头；改头、写 Cookie 必须在任何输出之前 |
| POST 一律 403 | 写操作 CSRF 中间件拦截：表单缺 `_csrf` 隐藏域（`Sec.field()`），或令牌过期；见 [安全组件](./security) |
