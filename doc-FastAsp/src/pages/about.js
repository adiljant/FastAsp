import clsx from 'clsx';
import Link from '@docusaurus/Link';
import Layout from '@theme/Layout';
import Heading from '@theme/Heading';
import styles from './about.module.css';

const stats = [
  { label: '版本', value: '1.3.0' },
  { label: '运行环境', value: 'IIS + JScript' },
  { label: '语法标准', value: 'ECMAScript 3' },
  { label: '第三方依赖', value: '零' },
];

const components = [
  {
    icon: '🧩',
    title: 'FastAsp 框架',
    description: 'Classic ASP + JScript 实现的 MVC 框架，单入口多应用，含 home / admin / api 三个示例应用。',
    to: '/docs/intro',
  },
  {
    icon: '📚',
    title: '文档站',
    description: '基于 Docusaurus 构建，覆盖安装、配置、开发、部署与安全等完整主题。',
    to: '/docs/installation',
  },
  {
    icon: '✏️',
    title: 'VS Code 扩展',
    description: 'FastAsp 语法高亮与代码片段，纯 TextMate 语法包，开箱即用。',
    href: 'https://github.com/adiljant/FastAsp/tree/main/fastasp-vscode',
  },
];

const capabilities = [
  '单入口多应用',
  'Request / Response 封装',
  '模型与查询构造器',
  '模板视图与布局',
  '表单验证',
  'multipart 上传',
  '文件 / 内存缓存',
  '权限与限流',
  '口令加盐哈希',
  'CSRF 防护',
  '纯 SVG 验证码',
  '分页助手',
];

const links = [
  { label: 'GitHub 仓库', href: 'https://github.com/adiljant/FastAsp' },
  { label: '下载框架 ZIP', href: 'https://github.com/adiljant/FastAsp/archive/refs/heads/main.zip' },
  { label: 'VS Code 扩展', href: 'https://github.com/adiljant/FastAsp/tree/main/fastasp-vscode' },
  { label: '快速开始', to: '/docs/intro' },
];

export default function About() {
  return (
    <Layout
      title="关于 FastAsp"
      description="FastAsp 项目概览：版本、组件、能力、安全与许可，跑在经典 ASP（JScript）上的现代化 MVC 框架。">
      <header className={clsx('hero', styles.heroBanner)}>
        <div className="container">
          <div className={styles.badges}>
            <span className={styles.badge}>Classic ASP</span>
            <span className={styles.badge}>JScript 5.8</span>
            <span className={styles.badge}>MVC</span>
            <span className={styles.badge}>v1.3.0</span>
          </div>
          <Heading as="h1" className={styles.title}>关于 FastAsp</Heading>
          <p className={styles.desc}>
            FastAsp 是一个跑在经典 ASP（JScript）上的现代化 MVC 框架。它沿用熟悉的 JScript 写法，
            把控制器、模型、视图拆开，补齐请求响应、验证、上传、数据库、缓存、权限等常用能力，
            是老 ASP 团队理解现代 MVC 分层思路的过渡桥梁。
          </p>
        </div>
      </header>

      <main>
        {/* 概览数据 */}
        <section className={styles.section}>
          <div className="container">
            <Heading as="h2" className={styles.sectionTitle}>项目概览</Heading>
            <div className={styles.stats}>
              {stats.map((s) => (
                <div key={s.label} className={styles.stat}>
                  <div className={styles.statValue}>{s.value}</div>
                  <div className={styles.statLabel}>{s.label}</div>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* 组件 */}
        <section className={clsx(styles.section, styles.altSection)}>
          <div className="container">
            <Heading as="h2" className={styles.sectionTitle}>仓库组件</Heading>
            <div className={styles.grid}>
              {components.map((c) => (
                <div key={c.title} className={styles.card}>
                  <div className={styles.cardIcon}>{c.icon}</div>
                  <Heading as="h3" className={styles.cardTitle}>{c.title}</Heading>
                  <p className={styles.cardDesc}>{c.description}</p>
                  {c.to
                    ? <Link className={styles.cardLink} to={c.to}>查看文档 →</Link>
                    : <Link className={styles.cardLink} href={c.href}>前往 →</Link>}
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* 能力 */}
        <section className={styles.section}>
          <div className="container">
            <Heading as="h2" className={styles.sectionTitle}>核心能力</Heading>
            <div className={styles.chips}>
              {capabilities.map((h) => (
                <span key={h} className={styles.chip}>{h}</span>
              ))}
            </div>
          </div>
        </section>

        {/* 安全说明 */}
        <section className={clsx(styles.section, styles.altSection)}>
          <div className="container">
            <div className={styles.notice}>
              <Heading as="h2" className={styles.noticeTitle}>⚠️ 使用注意</Heading>
              <p>
                经典 ASP（JScript 5.8）早已停止维护。FastAsp 内置的安全防护（XSS / SQL 转义、CSRF、
                口令哈希、动作黑名单、IP 黑白名单、限流、Cookie 加固等）是<strong>基础防护</strong>，
                框架<strong>不建议直接承载公网高并发或强安全要求的业务</strong>。生产部署前请自行评估并加固，
                语法遵循 ECMAScript 3，不支持箭头函数、`let` / `const`、模板字符串等现代语法。
              </p>
            </div>
          </div>
        </section>

        {/* 链接 */}
        <section className={styles.section}>
          <div className="container">
            <Heading as="h2" className={styles.sectionTitle}>相关链接</Heading>
            <div className={styles.buttons}>
              {links.map((l) => (
                l.to
                  ? <Link key={l.label} className="button button--secondary button--lg" to={l.to}>{l.label}</Link>
                  : <Link key={l.label} className="button button--secondary button--lg" href={l.href}>{l.label}</Link>
              ))}
            </div>
          </div>
        </section>

        {/* 许可 */}
        <section className={clsx(styles.section, styles.ctaBand)}>
          <div className="container">
            <Heading as="h2" className={styles.ctaTitle}>许可</Heading>
            <p>FastAsp 采用 <strong>MIT License</strong> 开源，可自由用于学习与商业项目。</p>
          </div>
        </section>
      </main>
    </Layout>
  );
}
