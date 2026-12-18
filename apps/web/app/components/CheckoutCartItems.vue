<script setup lang="ts">
const cart = useCartStore();
</script>

<template>
  <UCard :ui="{ header: 'px-5 py-3.5', body: 'p-5' }">
    <template #header>
      <h2 class="text-sm font-semibold">Produkty w koszyku</h2>
    </template>

    <div class="divide-y divide-default">
      <div
        v-for="item in cart.items"
        :key="`${item.product.sku}-${item.size}`"
        class="flex items-center gap-4 py-3 first:pt-0 last:pb-0"
      >
        <NuxtLink
          :to="`/products/${item.product.sku}`"
          class="block h-16 w-14 shrink-0 overflow-hidden rounded-md border border-default bg-elevated"
        >
          <img
            :src="item.product.imageUrl"
            :alt="item.product.name"
            width="56"
            height="64"
            class="h-full w-full object-cover"
          >
        </NuxtLink>

        <div class="min-w-0 flex-1">
          <NuxtLink
            :to="`/products/${item.product.sku}`"
            class="text-sm font-medium hover:underline line-clamp-1"
          >
            {{ item.product.name }}
          </NuxtLink>
          <div class="mt-1 flex items-center gap-2 text-xs text-muted">
            <UBadge variant="subtle" color="neutral" size="sm" :label="`Rozmiar: ${item.size}`" />
            <span class="font-mono">{{ item.product.sku }}</span>
          </div>
        </div>

        <div class="flex items-center rounded-md border border-default">
          <UButton
            icon="i-lucide-minus"
            size="xs"
            variant="ghost"
            color="neutral"
            @click="cart.updateQuantity(item.product.sku, item.size, item.quantity - 1)"
          />
          <span class="w-7 text-center text-sm font-medium">{{ item.quantity }}</span>
          <UButton
            icon="i-lucide-plus"
            size="xs"
            variant="ghost"
            color="neutral"
            :disabled="item.quantity >= item.product.stock"
            @click="cart.updateQuantity(item.product.sku, item.size, item.quantity + 1)"
          />
        </div>

        <div class="w-24 text-right text-sm font-semibold">
          {{ (item.product.price * item.quantity).toFixed(2) }} zł
        </div>

        <UButton
          icon="i-lucide-x"
          size="xs"
          variant="ghost"
          color="neutral"
          aria-label="Usuń produkt"
          @click="cart.removeItem(item.product.sku, item.size)"
        />
      </div>
    </div>
  </UCard>
</template>
