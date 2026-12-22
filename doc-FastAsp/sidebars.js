/** @type {import('@docusaurus/plugin-content-docs').SidebarsConfig} */
const sidebars = {
  docs: [
    {
      type: 'category',
      label: '入门',
      items: [
        'intro',
        'installation',
        'structure',
        'configuration',
      ],
    },
    {
      type: 'category',
      label: '核心概念',
      items: [
        'routing',
        'controller',
        'request',
        'response',
        'view',
        'model',
      ],
    },
    {
      type: 'category',
      label: '常用功能',
      items: [
        'validation',
        'upload',
        'security',
        'multi-app',
      ],
    },
    {
      type: 'category',
      label: '附录',
      items: ['faq'],
    },
  ],
};

export default sidebars;
