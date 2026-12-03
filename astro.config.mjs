import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';
import starlightImageZoom from 'starlight-image-zoom';

export default defineConfig({
  site: 'https://docs.uix.store',
  base: '/milano',
  trailingSlash: 'always',
  integrations: [
    starlight({
      title: 'Milano Docs',
      description: 'User documentation for the Milano WordPress theme by UIX Themes.',
      // Default share image for links posted on social media and chat apps.
      head: [
        {
          tag: 'meta',
          attrs: { property: 'og:image', content: 'https://docs.uix.store/milano/og-image.png' },
        },
        { tag: 'meta', attrs: { property: 'og:image:width', content: '1200' } },
        { tag: 'meta', attrs: { property: 'og:image:height', content: '630' } },
        {
          tag: 'meta',
          attrs: { name: 'twitter:image', content: 'https://docs.uix.store/milano/og-image.png' },
        },
      ],
      customCss: ['./src/styles/custom.css'],
      lastUpdated: true,
      plugins: [starlightImageZoom()],
      sidebar: [
        {
          label: 'Getting Started',
          items: [{ autogenerate: { directory: 'getting-started' } }],
        },
        {
          label: 'Theme Settings',
          items: [{ autogenerate: { directory: 'theme-settings' } }],
        },
        {
          label: 'Header',
          items: [{ autogenerate: { directory: 'header' } }],
        },
        {
          label: 'Footer',
          items: [{ autogenerate: { directory: 'footer' } }],
        },
        {
          label: 'Navigation',
          items: [{ autogenerate: { directory: 'navigation' } }],
        },
        {
          label: 'Shop',
          items: [{ autogenerate: { directory: 'shop' } }],
        },
        {
          label: 'Single Product',
          items: [{ autogenerate: { directory: 'single-product' } }],
        },
        {
          label: 'Cart & Checkout',
          items: [{ autogenerate: { directory: 'cart-checkout' } }],
        },
        { label: 'Blog', items: [{ autogenerate: { directory: 'blog' } }] },

        { label: 'Pages', items: [{ autogenerate: { directory: 'pages' } }] },

        {
          label: 'Theme Modules',
          items: [{ autogenerate: { directory: 'theme-modules' } }],
        },

        {
          label: 'Translation',
          items: [{ autogenerate: { directory: 'translation' } }],
        },

        {
          label: "How to's & Guides",
          items: [{ autogenerate: { directory: 'how-tos-guides' } }],
        },
        {
          label: 'Support & Updates',
          items: [{ autogenerate: { directory: 'support-updates' } }],
        },
      ],
    }),
  ],
});
