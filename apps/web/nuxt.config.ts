// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  modules: ['@nuxt/ui', '@pinia/nuxt'],
  css: ['~/assets/css/main.css'],
  ui: {
    colorMode: false,
  },
  compatibilityDate: '2025-07-15',
  devtools: { enabled: true },
});
