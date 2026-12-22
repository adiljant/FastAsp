import clsx from 'clsx';
import Link from '@docusaurus/Link';
import Layout from '@theme/Layout';
import Heading from '@theme/Heading';
import styles from './index.module.css';

const features = [
  {
    title: '多应用 / 多入口',
    description: 'apps 目录下按应用隔离控制器、模型、视图；多个入口 .asp 分别绑定不同应用。',
  },
  {
    title: 'Request / Response 封装',
    description: '参数读取、Cookie、Header、JSON 响应、跳转、文件下载，统一 API 风格。',
  },
  {
    title: '验证 + 上传 + 安全',
    description: '规则驱动的表单验证、multipart 上传类、XSS 清洗、SQL 转义与 CSRF Token。',
  },
];

export default function Home() {
  return (
    <Layout title="FastAsp" description="经典 ASP（JScript）上的现代化 MVC 框架">
      <header className={clsx('hero', styles.heroBanner)}>
        <div className="container">
          <Heading as="h1" className="hero__title">FastAsp</Heading>
          <p className="hero__subtitle">
            跑在经典 ASP（JScript）上的现代化 MVC 框架
          </p>
          <div className={styles.buttons}>
            <Link className="button button--primary button--lg" to="/docs/intro">
              快速开始
            </Link>
            <Link
              className="button button--secondary button--lg"
              href="https://github.com/adiljant/FastAsp"
            >
              GitHub
            </Link>
          </div>
        </div>
      </header>
      <main>
        <div className="container padding-horiz--md">
          <div className="row">
            {features.map((f) => (
              <div key={f.title} className="col col--4">
                <div className="padding--md">
                  <Heading as="h3">{f.title}</Heading>
                  <p>{f.description}</p>
                </div>
              </div>
            ))}
          </div>
        </div>
      </main>
    </Layout>
  );
}
