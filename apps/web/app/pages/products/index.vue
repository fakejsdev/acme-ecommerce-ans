<script setup lang="ts">
import type { Product, ProductCategory } from "~/types/product";

const MAX_PRICE = 650;

const config = useRuntimeConfig();
const route = useRoute();
const router = useRouter();

const apiBase = config.public.apiBase;

const sortBy = ref<"default" | "price-asc" | "price-desc">("default");
const priceRange = ref<[number, number]>([0, MAX_PRICE]);

const categoryOptions: { label: string; value: ProductCategory | "all" }[] = [
  { label: "Wszystkie", value: "all" },
  { label: "Bluzy", value: "bluzy" },
  { label: "T-shirty", value: "t-shirty" },
  { label: "Spodnie", value: "spodnie" },
  { label: "Kurtki", value: "kurtki" },
  { label: "Buty", value: "buty" },
  { label: "Akcesoria", value: "akcesoria" },
];

const categoryLabels: Record<ProductCategory, string> = {
  bluzy: "Bluzy",
  "t-shirty": "T-shirty",
  spodnie: "Spodnie",
  kurtki: "Kurtki",
  buty: "Buty",
  akcesoria: "Akcesoria",
};

const activeCategory = computed<ProductCategory | "all">(() => {
  const cat = route.query.category as ProductCategory | undefined;
  return cat && cat in categoryLabels ? cat : "all";
});

const hasActiveFilters = computed(
  () =>
    activeCategory.value !== "all" ||
    priceRange.value[0] > 0 ||
    priceRange.value[1] < MAX_PRICE ||
    sortBy.value !== "default",
);

const pageTitle = computed(() => {
  if (activeCategory.value !== "all") {
    return categoryLabels[activeCategory.value];
  }
  return "Wszystkie produkty";
});

const sortOptions = [
  { label: "Polecane", value: "default" },
  { label: "Cena: rosnąco", value: "price-asc" },
  { label: "Cena: malejąco", value: "price-desc" },
];

const queryParams = computed(() => {
  const params: Record<string, string | number> = {};
  if (activeCategory.value !== "all") params.category = activeCategory.value;
  if (priceRange.value[0] > 0) params.minPrice = priceRange.value[0];
  if (priceRange.value[1] < MAX_PRICE) params.maxPrice = priceRange.value[1];
  if (sortBy.value !== "default") params.sort = sortBy.value;
  return params;
});

const { data: products, status } = useLazyFetch<Product[]>(`${apiBase}/api/products`, {
  query: queryParams,
  server: false,
  default: () => [],
});

const isLoading = computed(() => status.value === "pending" || status.value === "idle");

function selectCategory(category: ProductCategory | "all") {
  const query: Record<string, string> = {};
  if (category !== "all") query.category = category;
  router.push({ path: "/products", query });
}

function resetFilters() {
  priceRange.value = [0, MAX_PRICE];
  sortBy.value = "default";
  router.push({ path: "/products" });
}
</script>

<template>
  <div class="space-y-6">
    <div class="flex items-center justify-between gap-4">
      <div class="flex items-center gap-3">
        <h1 class="text-3xl font-bold tracking-tight">{{ pageTitle }}</h1>
        <UBadge v-if="!isLoading" variant="subtle" size="lg" :label="`${products.length} szt.`" />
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
      </div>

      <div class="flex items-center gap-4 shrink-0 w-72">
        <span class="text-sm text-muted text-nowrap">
          {{ priceRange[0] }} – {{ priceRange[1] }} zł
        </span>
        <USlider v-model="priceRange" :min="0" :max="MAX_PRICE" :step="10" class="flex-1" />
      </div>
    </div>

    <div v-if="isLoading" class="grid grid-cols-3 gap-5">
      <UCard v-for="n in 9" :key="n" :ui="{ body: 'space-y-3' }">
        <USkeleton class="w-full aspect-4/5 rounded-md" />
        <USkeleton class="h-5 w-3/4" />
        <USkeleton class="h-4 w-full" />
        <div class="flex justify-between pt-2">
          <USkeleton class="h-5 w-20" />
          <USkeleton class="h-8 w-24" />
        </div>
      </UCard>
    </div>

    <div v-else-if="products.length > 0" class="grid grid-cols-3 gap-5">
      <ProductCard v-for="product in products" :key="product.id" :product="product" />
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
