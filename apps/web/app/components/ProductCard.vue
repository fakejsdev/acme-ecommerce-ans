<script setup lang="ts">
import type { Product } from "~/types/product";

const props = defineProps<{
  product: Product;
}>();

const cart = useCartStore();
const toast = useToast();

function handleAddToCart() {
  if (props.product.stock === 0) return;

  const defaultSize = props.product.sizes[0] ?? "ONE SIZE";
  cart.addItem(props.product, defaultSize, 1);

  toast.add({
    title: "Dodano do koszyka",
    description: `${props.product.name} (${defaultSize})`,
    icon: "i-lucide-shopping-cart",
    color: "success",
  });
}
</script>

<template>
  <UCard class="h-full flex flex-col" :ui="{ body: 'flex-1 flex flex-col gap-3' }">
    <NuxtLink :to="`/products/${product.sku}`" class="block overflow-hidden rounded-md">
      <img
        :src="product.imageUrl"
        :alt="product.name"
        class="w-full aspect-4/5 object-cover transition-transform duration-300 hover:scale-105"
      >
    </NuxtLink>

    <div class="flex flex-col gap-1">
      <NuxtLink :to="`/products/${product.sku}`" class="font-semibold line-clamp-1 hover:underline">
        {{ product.name }}
      </NuxtLink>
      <p class="text-sm text-muted line-clamp-2">
        {{ product.description }}
      </p>
    </div>

    <div class="mt-auto pt-3 flex items-center justify-between gap-2">
      <div class="flex items-baseline gap-2">
        <span class="font-bold">{{ product.price.toFixed(2) }} zł</span>
        <span v-if="product.oldPrice" class="text-xs text-muted line-through">
          {{ product.oldPrice.toFixed(2) }} zł
        </span>
      </div>

      <UButton
        size="sm"
        icon="i-lucide-shopping-cart"
        :disabled="product.stock === 0"
        :label="product.stock === 0 ? 'Brak' : 'Dodaj'"
        @click="handleAddToCart"
      />
    </div>
  </UCard>
</template>
