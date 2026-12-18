<script setup lang="ts">
import type { BreadcrumbItem } from "@nuxt/ui";
import type { ApiReview } from "~/components/ProductReviews.vue";
import type { Product, ProductCategory } from "~/types/product";

const route = useRoute();
const config = useRuntimeConfig();
const toast = useToast();
const cart = useCartStore();

const apiBase = config.public.apiBase;

const categoryLabels: Record<ProductCategory, string> = {
  bluzy: "Bluzy",
  "t-shirty": "T-shirty",
  spodnie: "Spodnie",
  kurtki: "Kurtki",
  buty: "Buty",
  akcesoria: "Akcesoria",
};

const sku = computed(() => String(route.params.sku ?? ""));

const { data: product, pending } = await useFetch<Product>(
  () => `${apiBase}/api/products/${sku.value}`,
);

const { data: reviews, refresh: refreshReviews } = await useFetch<ApiReview[]>(
  () => `${apiBase}/api/products/${sku.value}/reviews`,
  { default: () => [] },
);

const { data: categoryProducts } = await useFetch<Product[]>(
  () => `${apiBase}/api/products?category=${product.value?.category ?? ""}`,
  {
    default: () => [],
    watch: [() => product.value?.category],
  },
);

const quantity = ref(1);

watch(sku, () => {
  quantity.value = 1;
});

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
      label: categoryLabels[product.value.category] ?? product.value.category,
      to: `/products?category=${product.value.category}`,
    },
    { label: product.value.name },
  ];
});

const relatedProducts = computed(() => {
  if (!product.value) return [];
  return categoryProducts.value.filter((p) => p.sku !== product.value?.sku).slice(0, 3);
});

const averageRating = computed(() => {
  if (reviews.value.length === 0) return null;
  const sum = reviews.value.reduce((acc, r) => acc + r.rating, 0);
  return Number((sum / reviews.value.length).toFixed(1));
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

  cart.addItem(product.value, product.value.size, quantity.value);

  toast.add({
    title: "Dodano do koszyka",
    description: `${product.value.name} (${product.value.size}) × ${quantity.value}`,
    icon: "i-lucide-shopping-cart",
    color: "success",
  });
}
</script>

<template>
  <div v-if="pending" class="py-24 text-center text-sm text-muted">Ładowanie produktu...</div>

  <div v-else-if="product" class="space-y-12">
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
            <UBadge
              variant="subtle"
              :label="categoryLabels[product.category] ?? product.category"
            />
            <span class="text-xs font-mono text-muted">SKU: {{ product.sku }}</span>
          </div>

          <h1 class="text-3xl font-bold tracking-tight">{{ product.name }}</h1>

          <div v-if="averageRating" class="flex items-center gap-2 text-sm">
            <div class="flex items-center gap-0.5 text-amber-500">
              <UIcon
                v-for="star in 5"
                :key="star"
                name="i-lucide-star"
                class="size-4"
                :class="star <= Math.round(averageRating) ? 'fill-current' : 'text-zinc-300'"
              />
            </div>
            <span class="font-medium">{{ averageRating }}</span>
            <a href="#opinie" class="text-muted hover:underline">
              ({{ reviews.length }} {{ reviews.length === 1 ? "opinia" : "opinii" }})
            </a>
          </div>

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
          <span class="text-sm font-medium">Dostępne warianty / rozmiary</span>
          <div class="flex flex-wrap gap-2">
            <template v-if="product.variants && product.variants.length > 0">
              <UButton
                v-for="variant in product.variants"
                :key="variant.sku"
                :to="`/products/${variant.sku}`"
                :label="
                  variant.size === 'ONE SIZE'
                    ? `${variant.color} • ${variant.price.toFixed(0)} zł`
                    : `${variant.size} • ${variant.color}`
                "
                :disabled="variant.stock === 0"
                :variant="variant.sku === product.sku ? 'solid' : 'outline'"
                :color="variant.sku === product.sku ? 'primary' : 'neutral'"
                size="md"
                class="min-w-12 justify-center"
              />
            </template>
            <UButton v-else :label="product.size" variant="solid" color="primary" size="md" />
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

    <ProductReviews
      :sku="product.sku"
      :reviews="reviews"
      :average-rating="averageRating"
      @submitted="refreshReviews()"
    />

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
