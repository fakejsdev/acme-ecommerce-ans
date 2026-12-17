<script setup lang="ts">
const cart = useCartStore();
const orderStore = useOrderStore();
const auth = useAuthStore();
const reviewStore = useReviewStore();

onMounted(() => {
  cart.load();
  orderStore.load();
  auth.load();
  reviewStore.load();
});
</script>

<template>
  <div class="min-h-screen flex flex-col bg-default text-default">
    <header class="sticky top-0 z-40 border-b border-default bg-default/90 backdrop-blur">
      <Navbar />
    </header>

    <main class="flex-1 flex flex-col py-8">
      <UContainer class="flex-1 flex flex-col">
        <slot />
      </UContainer>
    </main>

    <footer class="border-t border-default py-6 text-sm text-muted">
      <Footer />
    </footer>

    <DevConsole />
  </div>
</template>
