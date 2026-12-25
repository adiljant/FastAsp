import clsx from 'clsx';
import Link from '@docusaurus/Link';
import Layout from '@theme/Layout';
import Heading from '@theme/Heading';
import styles from './index.module.css';

const features = [
  {
    icon: '🧭',
    title: '单入口多应用',
    description: 'apps 目录下按应用隔离控制器、模型、视图、配置；路径首段识别应用，支持静态路由映射与 URL 后缀。',
    to: '/docs/multi-app',
  },
  {
    icon: '🛣️',
    title: '路由与 URL 生成',
    description: 'PATH_INFO / 查询参数 / IIS 重写兼容，动作参数、别名映射、URL 助手统一生成，后缀可剥离可追加。',
    to: '/docs/routing',
  },
  {
    icon: '🗄️',
    title: '模型与查询构造器',
    description: 'ADO 封装 + ThinkPHP 风格链式构造：where / field / order / limit / page / join / 聚合，内置事务与关联。',
    to: '/docs/model',
  },
  {
    icon: '🎨',
    title: '视图与布局模板',
    description: '`<% 逻辑 %>` 模板编译、转义输出、布局母版与区块片段，控制器级布局覆盖，默认关闭按需开启。',
    to: '/docs/view',
  },
  {
    icon: '🛡️',
    title: '验证 / 上传 / 安全',
    description: '规则驱动的表单验证、multipart 上传类、XSS 清洗、SQL 转义、整型安全转换、CSRF 与验证码。',
    to: '/docs/validation',
  },
  {
    icon: '📦',
    title: '缓存 · 会话 · 权限',
    description: '文件 / 内存双驱动缓存，原生 / 文件型会话，Access 组权限、令牌与 IP 黑白名单，口令加盐哈希。',
    to: '/docs/access',
  },
];

const highlights = [
  'ThinkPHP 风格分组配置',
  'ADO 数据库封装',
  '文件 / 内存缓存',
  '文件型 Session',
  '权限组件 Access',
  '密码加盐哈希',
  '分页助手 FastPager',
  '纯 SVG 验证码',
];

const quickCode = `/* apps/home/Controllers/ArticleController.asp */
ArticleController = FastController.extend({

  index: function () {
    var list = this.model("Article").where("status", 1).order("id DESC").page(1).select();
    this.assign("list", list);
    this.display("Article/index");
  }

});`;

export default function Home() {
  return (
    <Layout title="FastAsp" description="跑在经典 ASP（JScript）上的现代化 MVC 框架，单入口多应用、模型视图分层、常用能力开箱即用">
      {/* Hero */}
      <header className={clsx('hero', styles.heroBanner)}>
        <div className="container">
          <div className={styles.badges}>
            <span className={styles.badge}>Classic ASP</span>
            <span className={styles.badge}>JScript 5.8</span>
            <span className={styles.badge}>MVC 分层</span>
            <span className={styles.badge}>零第三方依赖</span>
          </div>
          <Heading as="h1" className={styles.title}>
            FastAsp
          </Heading>
          <p className={styles.subtitle}>
            跑在经典 ASP 上的现代化 MVC 框架
          </p>
          <p className={styles.desc}>
            沿用熟悉的 JScript 写法，把控制器、模型、视图拆开；Request / Response、验证、上传、
            数据库、缓存、权限等常用能力开箱即用，是老 ASP 团队理解现代 MVC 的过渡桥梁。
          </p>
          <div className={styles.buttons}>
            <Link className="button button--primary button--lg" to="/docs/intro">
              快速开始
            </Link>
            <Link
              className="button button--secondary button--lg"
              href="https://github.com/adiljant/FastAsp/archive/refs/heads/main.zip"
            >
              下载框架
            </Link>
            <Link
              className="button button--secondary button--lg"
              href="https://github.com/adiljant/FastAsp/tree/main/fastasp-vscode"
            >
              VS Code 扩展
            </Link>
            <Link
              className="button button--secondary button--lg"
              to="/about"
            >
              关于
            </Link>
            <Link
              className="button button--secondary button--lg"
              href="https://github.com/adiljant/FastAsp"
            >
              GitHub 仓库
            </Link>
          </div>
        </div>
      </header>

      <main>
        {/* 特性卡片 */}
        <section className={styles.section}>
          <div className="container">
            <Heading as="h2" className={styles.sectionTitle}>
              框架能力
            </Heading>
            <div className={styles.grid}>
              {features.map((f) => (
                <div key={f.title} className={styles.card}>
                  <div className={styles.cardIcon}>{f.icon}</div>
                  <Heading as="h3" className={styles.cardTitle}>{f.title}</Heading>
                  <p className={styles.cardDesc}>{f.description}</p>
                  <Link className={styles.cardLink} to={f.to}>
                    查看文档 →
                  </Link>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* 能力速览 */}
        <section className={clsx(styles.section, styles.altSection)}>
          <div className="container">
            <Heading as="h2" className={styles.sectionTitle}>
              开箱即用
            </Heading>
            <div className={styles.chips}>
              {highlights.map((h) => (
                <span key={h} className={styles.chip}>{h}</span>
              ))}
            </div>
          </div>
        </section>

        {/* 快速上手 */}
        <section className={styles.section}>
          <div className="container">
            <div className={styles.quickRow}>
              <div className={styles.quickText}>
                <Heading as="h2" className={styles.sectionTitle}>
                  一个控制器长这样
                </Heading>
                <p>
                  继承 <code>FastController</code>，取值走封装好的 Request，数据走模型，
                  最后交给视图渲染。配置按 ThinkPHP 风格分组，未写出的项继承核心默认值。
                </p>
                <div className={styles.quickLinks}>
                  <Link className="button button--primary" to="/docs/controller">控制器</Link>
                  <Link className="button button--secondary" to="/docs/configuration">配置参考</Link>
                  <Link className="button button--secondary" to="/docs/helpers">助手函数</Link>
                </div>
              </div>
              <div className={styles.codePanel}>
                <pre><code>{quickCode}</code></pre>
              </div>
            </div>
          </div>
        </section>

        {/* 底部 CTA */}
        <section className={styles.ctaBand}>
          <div className="container">
            <Heading as="h2" className={styles.ctaTitle}>
              从老 ASP 平滑过渡到 MVC 思路
            </Heading>
            <p>
              适合老项目维护、内部工具、演示系统与教学示例；先用 FastAsp 理解分层，再迁移到 PHP / Node.js / ASP.NET。
            </p>
            <div className={styles.buttons}>
              <Link className="button button--primary button--lg" to="/docs/intro">
                阅读文档
              </Link>
              <Link className="button button--secondary button--lg" href="https://github.com/adiljant/FastAsp">
                Star on GitHub
              </Link>
            </div>
          </div>
        </section>
      </main>
    </Layout>
  );
}
