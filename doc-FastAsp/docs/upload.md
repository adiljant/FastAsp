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
- 图片建议二次校验真实类型（如重新编码）。
