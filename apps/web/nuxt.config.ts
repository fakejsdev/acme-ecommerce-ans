// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  modules: ["@nuxt/ui", "@pinia/nuxt"],
  css: ["~/assets/css/main.css"],
  ui: {
    colorMode: false,
  },
  runtimeConfig: {
    public: {
      apiBase: process.env.NODE_ENV === "production" ? "" : "http://localhost:5000",
    },
  },
  routeRules: {
    "/api/**": {
      proxy: `${process.env.INTERNAL_API_BASE || "http://localhost:5000"}/api/**`,
    },
  },
  compatibilityDate: "2025-07-15",
  devtools: { enabled: true },
});
