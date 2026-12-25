// @ts-check
import { themes as prismThemes } from 'prism-react-renderer';

/** @type {import('@docusaurus/types').Config} */
const config = {
  title: 'FastAsp',
  tagline: '经典 ASP（JScript）上的现代化 MVC 框架',
  favicon: 'img/favicon.ico',

  url: 'https://adiljant.github.io',
  baseUrl: '/FastAsp/',
  organizationName: 'adiljant',
  projectName: 'FastAsp',

  onBrokenLinks: 'throw',

  markdown: {
    hooks: {
      onBrokenMarkdownLinks: 'warn',
    },
  },

  i18n: {
    defaultLocale: 'zh-CN',
    locales: ['zh-CN'],
  },

  presets: [
    [
      'classic',
      /** @type {import('@docusaurus/preset-classic').Options} */
      ({
        docs: {
          sidebarPath: './sidebars.js',
          editUrl: 'https://github.com/adiljant/FastAsp/tree/main/doc-FastAsp/',
        },
        blog: false,
        theme: {
          customCss: './src/css/custom.css',
        },
      }),
    ],
  ],

  themeConfig:
    /** @type {import('@docusaurus/preset-classic').ThemeConfig} */
    ({
      navbar: {
        title: 'FastAsp',
        items: [
          {
            type: 'docSidebar',
            sidebarId: 'docs',
            position: 'left',
            label: '文档',
          },
          {
            to: '/docs/download',
            position: 'left',
            label: '下载与扩展',
          },
          {
            to: '/about',
            position: 'left',
            label: '关于',
          },
          {
            href: 'https://github.com/adiljant/FastAsp',
            label: 'GitHub',
            position: 'right',
          },
        ],
      },
      footer: {
        style: 'dark',
        links: [
          {
            title: '文档',
            items: [
              { label: '快速开始', to: '/docs/intro' },
              { label: '路由', to: '/docs/routing' },
            ],
          },
          {
            title: '仓库',
            items: [
              { label: 'GitHub', href: 'https://github.com/adiljant/FastAsp' },
              { label: '下载框架 ZIP', href: 'https://github.com/adiljant/FastAsp/archive/refs/heads/main.zip' },
              { label: 'VS Code 扩展', href: 'https://github.com/adiljant/FastAsp/tree/main/fastasp-vscode' },
            ],
          },
        ],
        copyright: `Copyright © ${new Date().getFullYear()} FastAsp. MIT License.`,
      },
      prism: {
        theme: prismThemes.github,
        darkTheme: prismThemes.dracula,
        additionalLanguages: ['aspnet', 'javascript'],
      },
    }),
};

export default config;
