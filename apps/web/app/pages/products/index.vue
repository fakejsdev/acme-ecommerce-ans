<script setup lang="ts">
import { mockProducts } from '~/mocks/products';
import type { ProductCategory } from '~/types/product';

const MAX_PRICE = Math.ceil(Math.max(...mockProducts.map((p) => p.price)) / 50) * 50;

const route = useRoute();
const router = useRouter();

const sortBy = ref<'default' | 'price-asc' | 'price-desc'>('default');
const priceRange = ref<[number, number]>([0, MAX_PRICE]);

// todo: impl real db nie mockup

const categoryOptions: { label: string; value: ProductCategory | 'all' }[] = [
  { label: 'Wszystkie', value: 'all' },
  { label: 'Bluzy', value: 'bluzy' },
  { label: 'T-shirty', value: 't-shirty' },
  { label: 'Spodnie', value: 'spodnie' },
  { label: 'Kurtki', value: 'kurtki' },
  { label: 'Buty', value: 'buty' },
  { label: 'Akcesoria', value: 'akcesoria' },
];

const categoryLabels: Record<ProductCategory, string> = {
  bluzy: 'Bluzy',
  't-shirty': 'T-shirty',
  spodnie: 'Spodnie',
  kurtki: 'Kurtki',
  buty: 'Buty',
  akcesoria: 'Akcesoria',
};

const activeCategory = computed<ProductCategory | 'all'>(() => {
  const cat = route.query.category as ProductCategory | undefined;
  return cat && cat in categoryLabels ? cat : 'all';
});

const onlyPromo = computed(() => route.query.promo === 'true');

const hasActiveFilters = computed(
  () =>
    activeCategory.value !== 'all' ||
    onlyPromo.value ||
    priceRange.value[0] > 0 ||
    priceRange.value[1] < MAX_PRICE,
);

const pageTitle = computed(() => {
  if (activeCategory.value !== 'all') {
    return onlyPromo.value
      ? `${categoryLabels[activeCategory.value]} — Promocje`
      : categoryLabels[activeCategory.value];
  }
  if (onlyPromo.value) return 'Promocje';
  return 'Wszystkie produkty';
});

const sortOptions = [
  { label: 'Polecane', value: 'default' },
  { label: 'Cena: rosnąco', value: 'price-asc' },
  { label: 'Cena: malejąco', value: 'price-desc' },
];

function selectCategory(category: ProductCategory | 'all') {
  const query: Record<string, string> = {};
  if (category !== 'all') query.category = category;
  if (onlyPromo.value) query.promo = 'true';
  router.push({ path: '/products', query });
}

function togglePromo() {
  const query: Record<string, string> = {};
  if (activeCategory.value !== 'all') query.category = activeCategory.value;
  if (!onlyPromo.value) query.promo = 'true';
  router.push({ path: '/products', query });
}

function resetFilters() {
  priceRange.value = [0, MAX_PRICE];
  sortBy.value = 'default';
  router.push({ path: '/products' });
}

const filteredProducts = computed(() => {
  const [minPrice, maxPrice] = priceRange.value;

  const list = mockProducts.filter((p) => {
    if (activeCategory.value !== 'all' && p.category !== activeCategory.value) return false;
    if (onlyPromo.value && !p.oldPrice) return false;
    if (p.price < minPrice || p.price > maxPrice) return false;
    return true;
  });

  if (sortBy.value === 'price-asc') return [...list].sort((a, b) => a.price - b.price);
  if (sortBy.value === 'price-desc') return [...list].sort((a, b) => b.price - a.price);
  return list;
});
</script>

<template>
  <div class="space-y-6">
    <div class="flex items-center justify-between gap-4">
      <div class="flex items-center gap-3">
        <h1 class="text-3xl font-bold tracking-tight">{{ pageTitle }}</h1>
        <UBadge variant="subtle" size="lg" :label="`${filteredProducts.length} szt.`" />
      </div>

      <div class="flex items-center gap-3">
        <UButton
          v-if="hasActiveFilters"
          variant="ghost"
          color="neutral"
          size="sm"
          icon="i-lucide-rotate-ccw"
          label="Wyczyść filtry"
          @click="resetFilters"
        />
        <USelect v-model="sortBy" :items="sortOptions" class="w-48" />
      </div>
    </div>

    <div class="flex items-center justify-between gap-6 border-y border-default py-4">
      <div class="flex flex-wrap items-center gap-2" role="radiogroup" aria-label="Kategorie">
        <UButton
          v-for="cat in categoryOptions"
          :key="cat.value"
          size="sm"
          :variant="activeCategory === cat.value ? 'solid' : 'subtle'"
          :color="activeCategory === cat.value ? 'primary' : 'neutral'"
          :label="cat.label"
          class="rounded-full"
          @click="selectCategory(cat.value)"
        />

        <span class="mx-1 h-5 w-px bg-accented" />

        <UButton
          size="sm"
          icon="i-lucide-percent"
          :variant="onlyPromo ? 'solid' : 'outline'"
          :color="onlyPromo ? 'primary' : 'neutral'"
          label="Promocje"
          class="rounded-full"
          @click="togglePromo"
        />
      </div>

      <div class="flex items-center gap-4 shrink-0 w-72">
        <span class="text-sm text-muted text-nowrap">
          {{ priceRange[0] }} – {{ priceRange[1] }} zł
        </span>
        <USlider v-model="priceRange" :min="0" :max="MAX_PRICE" :step="10" class="flex-1" />
      </div>
    </div>

    <div v-if="filteredProducts.length > 0" class="grid grid-cols-3 gap-5">
      <ProductCard v-for="product in filteredProducts" :key="product.id" :product="product" />
    </div>

    <div
      v-else
      class="flex flex-col items-center justify-center gap-3 rounded-lg border border-dashed border-default py-16 text-center"
    >
      <p class="text-lg font-medium">Brak produktów dla wybranych filtrów</p>
      <p class="text-sm text-muted">Spróbuj zmienić kategorię albo rozszerzyć zakres cenowy.</p>
      <UButton variant="outline" color="neutral" label="Wyczyść filtry" @click="resetFilters" />
    </div>
  </div>
</template>
