<script setup lang="ts">
import type { Product } from "~/types/product";

const config = useRuntimeConfig();
const { data: products, status } = useLazyFetch<Product[]>(
  `${config.public.apiBase}/api/products/featured`,
  {
    server: false,
  },
);

console.log(products);
</script>

<template>
  <div class="flex flex-col">
    <section
      class="min-h-[calc(100dvh-4rem)] flex flex-col items-center justify-center text-center pb-16 gap-6"
    >
      <UBadge label="Nowa kolekcja" variant="subtle" size="lg" />

      <h1 class="text-6xl font-bold leading-tight tracking-tight max-w-3xl">
        Minimalistyczny streetwear na każdy dzień
      </h1>

      <p class="text-lg text-muted max-w-xl">
        Gruba bawełna, dopracowane kroje i ponadczasowe kolory. Sprawdź nową linię bluz, spodni i
        dodatków zaprojektowanych z myślą o komforcie.
      </p>

      <div class="flex items-center gap-3 pt-2">
        <UButton size="xl" label="Zobacz kolekcję" icon="i-lucide-arrow-down" to="#produkty" />
        <UButton
          size="xl"
          variant="outline"
          color="neutral"
          label="Promocje"
          to="/products?promo=true"
        />
      </div>
    </section>

    <section id="produkty" class="py-12 space-y-5">
      <div v-if="status === 'pending' || status === 'idle'" class="grid grid-cols-3 gap-5">
        <UCard v-for="n in 6" :key="n" :ui="{ body: 'space-y-3' }">
          <USkeleton class="w-full aspect-4/5 rounded-md" />
          <USkeleton class="h-5 w-3/4" />
          <USkeleton class="h-4 w-full" />
          <div class="flex justify-between pt-2">
            <USkeleton class="h-5 w-20" />
            <USkeleton class="h-8 w-24" />
          </div>
        </UCard>
      </div>

      <div v-else class="grid grid-cols-3 gap-5">
        <ProductCard v-for="product in products" :key="product.id" :product="product" />
      </div>
      <UButton to="/products" variant="outline" size="xl" block label="Zobacz Wszystkie Produkty" />
    </section>
  </div>
</template>
