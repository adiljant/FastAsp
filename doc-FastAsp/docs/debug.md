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
- 模板未找到时返回注释提示而不是空白；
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
- 视图经 `with($)` 包裹，裸变量可直接解析；也可用 `viewData.xxx`、`$.xxx`。

### 中文乱码

- 入口与应用配置 `charset: "utf-8"`；
- 模板文件以 UTF-8 保存；
- 上传文本解码字符集与浏览器一致。
