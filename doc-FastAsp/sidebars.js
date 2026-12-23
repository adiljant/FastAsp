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
      label: '工程',
      items: ['error-log', 'debug', 'validation', 'cache', 'extend', 'testing'],
    },
    {
      type: 'category',
      label: '杂项',
      items: ['upload', 'security', 'captcha', 'helpers', 'cache', 'multi-app'],
    },
    {
      type: 'category',
      label: '附录',
      items: ['faq'],
    },
  ],
};

export default sidebars;
