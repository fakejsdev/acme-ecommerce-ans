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
    "/api/products/**": {
      proxy: `${process.env.INTERNAL_API_BASE || "http://localhost:5000"}/api/products/**`,
    },
    "/api/cart/**": {
      proxy: `${process.env.INTERNAL_API_BASE || "http://localhost:5000"}/api/cart/**`,
    },
    "/api/auth/**": {
      proxy: `${process.env.INTERNAL_API_BASE || "http://localhost:5000"}/api/auth/**`,
    },
    "/api/orders/**": {
      proxy: `${process.env.INTERNAL_API_BASE || "http://localhost:5000"}/api/orders/**`,
    },
    "/api/trace/**": {
      proxy: `${process.env.INTERNAL_API_BASE || "http://localhost:5000"}/api/trace/**`,
    },
  },
  compatibilityDate: "2025-07-15",
  devtools: { enabled: true },
});
