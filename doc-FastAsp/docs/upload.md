---
sidebar_position: 12
slug: /upload
---

# 上传类

上传类 `FastUploader` 基于 `Adodb.Stream` 解析 `multipart/form-data`，实例挂在 `this.req.uploader`。

## 工作方式

- 表单必须设置 `enctype="multipart/form-data"`；
- 检测到 multipart 请求时，框架**自动解析**上传内容，无需手动调用 `parse()`；
- 解析结果：普通字段在 `uploader.fields`，文件项在 `uploader.files`。

### 字节保真读取（IIS 兼容）

部分 IIS / JScript 宿主不提供 `VBArray`，`Request.BinaryRead` 返回的 SAFEARRAY 无法直接转 JS 数组。框架的解析流程因此设计为：

1. `Request.BinaryRead(TotalBytes)` 读入二进制主流（`Adodb.Stream`）；
2. 主流 `CopyTo` 到临时流，临时流切 `Type=2`（文本）、`Charset="iso-8859-1"` 后 `ReadText()`——**逐字节保真**拿到整包文本（每字符低 8 位即原字节），用于 boundary 扫描与字段定位；
3. 文件内容仍从二进制主流按范围 `CopyTo` 落盘，保证二进制文件（图片等）逐字节一致。

:::note 顺序与内存
- multipart 请求必须**先 BinaryRead 再访问 Form 集合**，否则触发 ASP 0206；框架已自动处理，自定义代码不要提前读 `Request.Form`；
- 整包会读入内存做 boundary 扫描，建议 `maxSize` 控制在 2Mb 量级；大文件场景请调小限制或改用分片方案。
:::

## 视图表单

```asp
<form method="post" enctype="multipart/form-data" action="<%= U("Index/submit") %>">
    <%= Sec.field() %>
    <p>头像：<input type="file" name="avatar" /></p>
    <p><button type="submit">提交</button></p>
</form>
```

## 控制器处理

```js
submit: function () {
    var up = this.req.uploader;

    if (up.files.length === 0) {
        this.error("请选择要上传的文件");
        return;
    }
    if (up.error) {
        this.error(up.error);
        return;
    }

    // 按表单名保存文件
    var count = up.save("avatar", {
        savePath: "public/uploads",
        randomName: true,
        overwrite: false
    });

    var f = up.file("avatar");
    var file = (f instanceof Array) ? f[0] : f;
    // file.savedUrl 为可访问相对路径
}
```

## 解析配置

`parse(options)` / 配置文件中的 `upload` 段：

| 键 | 说明 |
| --- | --- |
| `savePath` | 保存目录（相对应用根目录），自动创建 |
| `allowExt` | 允许扩展名，逗号分隔；`*` 不限 |
| `maxSize` | 上传总大小限制，字节或 `"2Mb"` / `"512kb"` |
| `maxFileSize` | 单文件大小限制 |
| `charset` | 表单文本解码字符集 |
| `overwrite` | 是否覆盖同名文件 |
| `randomName` | 是否随机命名 |

## 保存选项

`save(fieldName, options)`：

| 选项 | 说明 |
| --- | --- |
| `savePath` | 覆盖默认保存目录 |
| `newName` | 指定文件名（不含扩展名） |
| `overwrite` | 是否覆盖 |
| `randomName` | 是否随机命名 |
| `imageConvert` | 图片格式转换：`"jpg"` / `"jfif"`。对 JPEG 族（jpg/jpeg/jfif）在落盘后做字节级互转并同步修正扩展名；非 JPEG 文件忽略，转换失败回退保留原始字节 |

:::note `.jfif` 白名单放行
`.jfif` 本质是带 JFIF 段的 JPEG，与 jpg/jpeg 字节兼容。当 `allowExt` 含 `jpg` 或 `jpeg` 时，`.jfif` 文件会被一并放行。
:::

## 文件项属性

| 属性 | 说明 |
| --- | --- |
| `fieldName` | 表单名 |
| `fileName` | 保存后的文件名 |
| `localName` | 客户端原始文件名 |
| `contentType` | MIME 类型 |
| `ext` | 扩展名（小写） |
| `size` | 文件大小（字节） |
| `saved` | 是否已保存 |
| `savedPath` | 物理保存路径 |
| `savedUrl` | 可访问相对路径 |
| `savedExt` | 保存后的实际扩展名 |
| `converted` | 经 `imageConvert` 转换后的目标格式（未转换无此属性） |

## 常用 API

| 方法 | 说明 |
| --- | --- |
| `parse(options)` | 手动解析（一般自动完成） |
| `field(name)` | 取普通字段值 |
| `file(name)` | 取文件项；多文件返回数组，未找到 `null` |
| `files` | 全部文件项数组 |
| `save(field, opts)` | 保存指定表单名的文件，返回成功数量 |
| `error` | 解析 / 校验错误信息 |

## 安全建议

- 严格配置 `allowExt`，不要上传可执行脚本；
- 上传目录禁止执行脚本权限；
- 文件随机命名，避免原始文件名覆盖与路径穿越；
- 图片建议二次校验真实类型（如用 `FastImage.detect()` 识别文件头，或重新编码）。

## 图片格式工具 FastImage

框架内置 `FastImage` 类（`core/Image.asp`），通过文件头 magic bytes 识别真实格式，并提供 JPEG 族（jpg/jfif）的字节级互转，不依赖 GDI+：

| 方法 | 说明 |
| --- | --- |
| `detect(path)` | 识别真实格式，返回 `{ext, mime, kind, jfif}` |
| `isJfif(path)` | 是否为 JFIF |
| `isJpeg(path)` | 是否为 JPEG 族 |
| `convert(src, dst, target)` | `target` 为 `"jpg"`/`"jfif"`，字节级互转 |
| `toJfif(src, dst)` / `toJpg(src, dst)` | `convert` 的快捷方式 |

```js
var d = FastImage.detect("public/uploads/a.jpg"); // { ext:"jfif", mime:"image/jpeg", kind:"jfif", jfif:true }
FastImage.convert("public/uploads/a.jpg", "public/uploads/a.jfif", "jfif");
```

支持识别 jpg、jfif、png、gif、webp、bmp、ico。JFIF 是带 JFIF APP0 段的 JPEG，与普通 jpg 字节兼容，互转在字节层面完成、无需重编码。
