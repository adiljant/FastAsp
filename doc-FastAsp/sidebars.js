/** @type {import('@docusaurus/plugin-content-docs').SidebarsConfig} */
const sidebars = {
  docs: [
    {
      type: 'category',
      label: '入门',
      items: ['intro', 'installation', 'download', 'structure', 'configuration'],
    },
    {
      type: 'category',
      label: '核心',
      items: [
        'routing',
        'controller',
        'access',
        'request',
        'response',
        'database',
        'model',
        'view',
      ],
    },
    {
      type: 'category',
      label: '组件',
      items: ['validation', 'upload', 'security', 'captcha', 'cache', 'helpers'],
    },
    {
      type: 'category',
      label: '工程',
      items: ['error-log', 'debug', 'extend', 'testing', 'multi-app'],
    },
    {
      type: 'category',
      label: '附录',
      items: ['faq'],
    },
  ],
};

export default sidebars;
