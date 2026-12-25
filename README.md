# FastAsp

> 跑在**经典 ASP（JScript）**上的现代化 MVC 框架 —— 为熟悉老 ASP 的开发者平滑过渡现代 MVC 思想而设计。

本仓库是一个 FastAsp 全家桶，包含框架本体、文档站与编辑器扩展三个部分：

| 目录 | 说明 |
| --- | --- |
| [`FastAsp/`](./FastAsp) | 框架源码：Classic ASP + JScript（ECMAScript 3 兼容）实现的 MVC 框架，含 `home` / `admin` / `api` 三个示例应用 |
| [`doc-FastAsp/`](./doc-FastAsp) | 文档站：基于 Docusaurus 构建，提供框架的安装、配置、开发与部署文档 |
| [`fastasp-vscode/`](./fastasp-vscode) | VS Code 扩展：FastAsp 语法高亮 + 代码片段，纯 TextMate 语法包，无语言服务进程 |

## 框架简介

FastAsp 参考 MoAspEnginer 的入口、控制器、视图约定，用 **JScript（ECMAScript 3 兼容）** 重写，配置与分层风格对齐 ThinkPHP，补齐现代框架常用能力：

- **单入口多应用**：路径首段识别应用，可选多入口（前台 / 后台 / API）
- **请求 / 响应封装**：GET/POST/PUT/DELETE、Ajax/JSON 判断、混合取值、Cookie、Session、IP
- **模型层**：ADO 封装 + ThinkPHP 风格链式查询构造器，支持 ACCESS / MSSQL / MYSQL
- **视图引擎**：`<% %>` 模板编译、转义输出、布局母版、区块片段
- **表单验证**：规则驱动，支持场景与类级消息
- **上传 / 缓存 / 分页 / 验证码**：multipart 字节保真上传、文件 / 内存缓存、分页助手、纯 SVG 验证码
- **安全**：XSS 清洗、SQL 转义、整型安全转换、写操作 CSRF、口令加盐哈希、动作黑名单、IP 黑白名单、可信代理、固定窗口限流、Cookie HttpOnly/SameSite

## 环境要求

- Windows + IIS，已开启**经典 ASP（Active Server Pages）**功能
- ASP 脚本语言允许 **JScript**；站点启用父路径（Enable Parent Paths）
- 编码统一 UTF-8（`CodePage="65001"`）
- 支持的数据库：ACCESS、SQLITE、MSSQL、MYSQL，或自定义连接串

> ⚠️ 经典 ASP 已停止维护，本框架**不建议直接承载公网高并发业务**。语法为 ECMAScript 3 兼容，**不支持**箭头函数、`let` / `const`、模板字符串等现代语法。

## 快速开始

1. 下载 / 克隆本仓库，或直接使用 [`FastAsp/`](./FastAsp) 目录
2. 将 `FastAsp` 置于 IIS 站点目录下，应用程序池启用经典 ASP
3. 访问入口：
   - `index.asp` —— 前台
   - `admin.asp` —— 后台（演示账号 `admin / 123456`，生产请替换）
   - `api.asp` —— JSON 接口

```js
// apps/home/Controllers/ArticleController.asp
ArticleController = FastController.extend({

    index: function () {
        var list = this.model("Article")
            .where("status", "=", 1)
            .order("id DESC")
            .page(1, 10)
            .select();
        this.assign("list", list);
        this.display("Article/index");
    }

});
```

完整使用文档见 [`doc-FastAsp/`](./doc-FastAsp)（Docusaurus 站点）。

## 文档站

文档站源码在 [`doc-FastAsp/`](./doc-FastAsp)，本地构建：

```bash
cd doc-FastAsp
npm install
npm run start    # 本地开发，默认 http://localhost:3000
npm run build    # 生产构建，输出到 build/
```

## VS Code 扩展

在编辑器中为 FastAsp 提供语法高亮与代码片段。本地开发或打包：

```bash
cd fastasp-vscode
npm i -g @vscode/vsce
vsce package      # 生成 fastasp-*.vsix，在 VS Code「扩展 → 从 VSIX 安装」
```

## 版本

当前框架版本 **1.3.0**（见 `FastAsp/core/Bootstrap.asp` 中的 `version`）。

## 许可

MIT License，详见 [`LICENSE`](./LICENSE)。
