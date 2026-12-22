---
sidebar_position: 14
slug: /multi-app
---

# 多应用与多入口

## 多应用

应用位于 `apps/<应用名>/`，各自拥有独立的控制器、模型、视图与配置：

```
apps/
├── home/      # 前台
├── admin/     # 后台
└── api/       # 接口
```

每个应用目录结构一致：

```
home/
├── Conf/Config.asp
├── Controllers/
├── Models/
├── Validate/
├── Views/
└── Common/Function.asp
```

### 新增一个应用

1. 在 `apps/` 下创建目录，如 `blog/`；
2. 建好 `Conf / Controllers / Models / Validate / Views` 子目录；
3. 编写 `Conf/Config.asp` 与控制器、视图；
4. 通过入口绑定，或在路由首段访问。

## 单入口（推荐）

`index.asp` 为统一入口，不绑定固定应用，由路径首段识别：

```asp
<%@Language="JScript" CodePage="65001"%>
<!--#include file="core/Bootstrap.asp"-->
<script language="jscript" runat="server">
FastAsp.run({ entry: "index" });
</script>
```

访问 `/home/控制器/动作`、`/admin/控制器/动作` 分别进入对应应用；不带应用段时使用默认应用 `home`。

## 多入口（可选）

也可为每个应用单独建入口文件，调用 `FastAsp.run()` 绑定固定应用：

```asp
<%@Language="JScript" CodePage="65001"%>
<!--#include file="core/Bootstrap.asp"-->
<script language="jscript" runat="server">
FastAsp.run({ app: "admin", entry: "admin" });
</script>
```

| 入口 | 绑定应用 | 用途 |
| --- | --- | --- |
| `index.asp` | 按路径识别（默认 `home`） | 统一单入口 |
| `admin.asp` | `admin` | 后台管理 |
| `api.asp` | `api` | JSON 接口 |

### 新增入口

复制现有入口文件，修改 `app` 与 `entry` 即可，例如新建 `mobile.asp` 绑定 `h5` 应用：

```js
FastAsp.run({ app: "h5", entry: "mobile" });
```

## 应用识别优先级

1. 入口 `run()` 传入的 `app` 作为默认应用；
2. 当 `multiApp: true` 且路径首段命中 `apps/` 目录时，覆盖为该应用；
3. 路由解析结果中的 `route.app` 决定加载哪一套控制器与视图。

## 应用间隔离

- 控制器 / 视图按应用目录加载，互不干扰；
- 配置可在各应用 `Conf/Config.asp` 独立覆盖；
- 模型自动加载当前应用 `Models/` 目录；
- Session / Cookie 仍为站点级共享，跨应用登录态需自行设计前缀。
