---
sidebar_position: 2
slug: /installation
---

# 安装与部署

## 环境要求

- Windows + IIS（IIS 7 及以上均可）；
- 已在「Windows 功能」中开启 **ASP（Active Server Pages）**；
- IIS 站点 / 应用程序池允许 **JScript** 脚本；
- 站点启用**父路径**（Enable Parent Paths）；
- 全站编码统一 UTF-8。

## 部署步骤

1. 将仓库中的 `FastAsp` 目录整体复制到 IIS 站点目录，例如 `C:\inetpub\wwwroot\FastAsp`；
2. 在 IIS 管理器中把该目录设为**应用程序**；
3. 确认站点 ASP 选项：
   - 启用父路径：`True`；
   - 默认编码 / CodePage 为 `65001`（UTF-8）；
4. 给 `public/uploads`、`public/data`、`public/cache`、`public/session`、`public/logs` 目录授予写入权限；
5. 访问入口文件：

| 入口 | 绑定应用 | 说明 |
| --- | --- | --- |
| `index.asp` | 按路径识别（默认 `home`） | 统一单入口 |
| `admin.asp` | `admin` | 后台（演示账号 `admin / 123456`） |
| `api.asp` | `api` | JSON 接口 |
| `captcha.asp` | — | 验证码图片（SVG） |

## 目录一览

```
FastAsp/
├── index.asp / admin.asp / api.asp / captcha.asp   # 入口
├── core/                            # 框架核心（一般不修改）
├── apps/                            # 多应用目录
│   ├── home/
│   ├── admin/
│   └── api/
└── public/
    ├── uploads/                     # 上传目录
    ├── data/                        # 数据库文件
    ├── cache/                       # 文件缓存
    ├── session/                     # 文件型会话
    └── logs/                        # 运行日志
```

## 验证安装

访问 `index.asp`，看到 FastAsp 首页即安装成功；访问 `api.asp/api/Index/index` 应返回 JSON：

```json
{
  "code": 1,
  "msg": "ok",
  "data": { "name": "FastAsp", "version": "1.2.0" }
}
```

## 入口与路由

- **单入口**：页面请求统一进入 `index.asp`，路径格式 `/index.asp/[应用]/控制器/动作/参数`，例如 `index.asp/home/Article/show/3`；`default.asp` 为同内容默认文档回退。
- **多入口**：`admin.asp` 固定绑定 `admin` 应用、`api.asp` 固定绑定 `api` 应用，路径格式 `/admin.asp/控制器/动作`、`/api.asp/控制器/动作`。

各入口脚本内容、新增自定义入口的步骤详见 [路由 - 入口模式](./routing#入口模式)。

## IIS 美化 URL（可选）

框架支持从 `HTTP_X_REWRITE_URL` 或 IIS 404 转发中读取路径。如需去掉入口脚本名，可在 URL 重写模块中配置规则，把 `/home/Article/show/3` 转发到 `index.asp/home/Article/show/3`。
