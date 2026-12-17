<script setup lang="ts">
import type { BreadcrumbItem } from "@nuxt/ui";
import { mockProducts } from "~/mocks/products";
import type { ProductCategory } from "~/types/product";

const route = useRoute();
const toast = useToast();
const cart = useCartStore();

const categoryLabels: Record<ProductCategory, string> = {
  bluzy: "Bluzy",
  "t-shirty": "T-shirty",
  spodnie: "Spodnie",
  kurtki: "Kurtki",
  buty: "Buty",
  akcesoria: "Akcesoria",
};

const sku = computed(() => String(route.params.sku ?? ""));

const product = computed(() =>
  mockProducts.find((p) => p.sku.toLowerCase() === sku.value.toLowerCase()),
);

const selectedSize = ref<string>("");
const quantity = ref(1);

watch(
  product,
  (p) => {
    selectedSize.value = p?.sizes[0] ?? "";
    quantity.value = 1;
  },
  { immediate: true },
);

const discountPercent = computed(() => {
  if (!product.value?.oldPrice) return null;
  return Math.round((1 - product.value.price / product.value.oldPrice) * 100);
});

const breadcrumbs = computed<BreadcrumbItem[]>(() => {
  if (!product.value) return [{ label: "Produkty", to: "/products" }];
  return [
    { label: "Sklep", to: "/" },
    { label: "Produkty", to: "/products" },
    {
      label: categoryLabels[product.value.category],
      to: `/products?category=${product.value.category}`,
    },
    { label: product.value.name },
  ];
});

const relatedProducts = computed(() => {
  if (!product.value) return [];
  return mockProducts
    .filter((p) => p.category === product.value?.category && p.id !== product.value?.id)
    .slice(0, 3);
});

function decrementQuantity() {
  if (quantity.value > 1) quantity.value -= 1;
}

function incrementQuantity() {
  if (product.value && quantity.value < product.value.stock) {
    quantity.value += 1;
  }
}

function addToCart() {
  if (!product.value || product.value.stock === 0) return;

  cart.addItem(product.value, selectedSize.value, quantity.value);

  toast.add({
    title: "Dodano do koszyka",
    description: `${product.value.name} (${selectedSize.value}) × ${quantity.value}`,
    icon: "i-lucide-shopping-cart",
    color: "success",
  });
}
</script>

<template>
  <div v-if="product" class="space-y-12">
    <UBreadcrumb :items="breadcrumbs" />

    <div class="grid grid-cols-2 gap-12 items-start">
      <div class="relative overflow-hidden rounded-xl border border-default bg-elevated">
        <img :src="product.imageUrl" :alt="product.name" class="w-full aspect-4/5 object-cover">
        <UBadge
          v-if="discountPercent"
          :label="`-${discountPercent}%`"
          color="error"
          size="lg"
          class="absolute top-4 left-4"
        />
      </div>

      <div class="flex flex-col gap-6">
        <div class="space-y-2">
          <div class="flex items-center gap-3">
            <UBadge variant="subtle" :label="categoryLabels[product.category]" />
            <span class="text-xs font-mono text-muted">SKU: {{ product.sku }}</span>
          </div>

          <h1 class="text-3xl font-bold tracking-tight">{{ product.name }}</h1>

          <div class="flex items-baseline gap-3 pt-1">
            <span class="text-2xl font-bold">{{ product.price.toFixed(2) }} zł</span>
            <span v-if="product.oldPrice" class="text-base text-muted line-through">
              {{ product.oldPrice.toFixed(2) }} zł
            </span>
          </div>
        </div>

        <p class="text-muted leading-relaxed">
          {{ product.description }}
        </p>

        <div class="flex items-center gap-2 text-sm">
          <span class="text-muted">Kolor:</span>
          <span class="font-medium">{{ product.color }}</span>
        </div>

        <div class="space-y-2">
          <span class="text-sm font-medium">Rozmiar</span>
          <div class="flex flex-wrap gap-2">
            <UButton
              v-for="size in product.sizes"
              :key="size"
              :label="size"
              :variant="selectedSize === size ? 'solid' : 'outline'"
              :color="selectedSize === size ? 'primary' : 'neutral'"
              size="md"
              class="min-w-12 justify-center"
              @click="selectedSize = size"
            />
          </div>
        </div>

        <div class="flex items-center gap-4 pt-2">
          <div class="flex items-center rounded-md border border-default">
            <UButton
              icon="i-lucide-minus"
              variant="ghost"
              color="neutral"
              :disabled="quantity <= 1 || product.stock === 0"
              @click="decrementQuantity"
            />
            <span class="w-10 text-center text-sm font-medium">{{ quantity }}</span>
            <UButton
              icon="i-lucide-plus"
              variant="ghost"
              color="neutral"
              :disabled="quantity >= product.stock || product.stock === 0"
              @click="incrementQuantity"
            />
          </div>

          <UButton
            size="xl"
            block
            icon="i-lucide-shopping-cart"
            :disabled="product.stock === 0"
            :label="product.stock === 0 ? 'Brak w magazynie' : 'Dodaj do koszyka'"
            @click="addToCart"
          />
        </div>

        <div class="flex items-center gap-2 text-sm">
          <UBadge v-if="product.stock === 0" color="error" variant="subtle" label="Wyprzedane" />
          <UBadge
            v-else-if="product.stock <= 5"
            color="warning"
            variant="subtle"
            :label="`Ostatnie sztuki (${product.stock} szt.)`"
          />
          <UBadge
            v-else
            color="success"
            variant="subtle"
            :label="`Dostępny w magazynie (${product.stock} szt.)`"
          />
        </div>

        <div class="grid grid-cols-3 gap-3 border-t border-default pt-6 text-xs text-muted">
          <div class="flex items-center gap-2">
            <UIcon name="i-lucide-truck" class="size-4 shrink-0" />
            <span>Wysyłka w 24h</span>
          </div>
          <div class="flex items-center gap-2">
            <UIcon name="i-lucide-rotate-ccw" class="size-4 shrink-0" />
            <span>30 dni na zwrot</span>
          </div>
          <div class="flex items-center gap-2">
            <UIcon name="i-lucide-shield-check" class="size-4 shrink-0" />
            <span>Płatność PayU</span>
          </div>
        </div>
      </div>
    </div>

    <section v-if="relatedProducts.length > 0" class="space-y-5 border-t border-default pt-10">
      <div class="flex items-center justify-between">
        <h2 class="text-xl font-bold tracking-tight">Podobne produkty</h2>
        <UButton
          :to="`/products?category=${product.category}`"
          variant="ghost"
          color="neutral"
          trailing-icon="i-lucide-arrow-right"
          label="Zobacz kategorię"
        />
      </div>

      <div class="grid grid-cols-3 gap-5">
        <ProductCard v-for="item in relatedProducts" :key="item.id" :product="item" />
      </div>
    </section>
  </div>

  <div v-else class="flex flex-col items-center justify-center gap-4 py-24 text-center">
    <h1 class="text-2xl font-bold">Nie znaleziono produktu</h1>
    <p class="text-sm text-muted">
      Produkt o kodzie SKU <span class="font-mono">{{ sku }}</span> nie istnieje.
    </p>
    <UButton to="/products" label="Wróć do katalogu" icon="i-lucide-arrow-left" />
  </div>
</template>
