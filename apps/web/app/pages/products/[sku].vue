<script setup lang="ts">
import type { BreadcrumbItem } from "@nuxt/ui";
import { mockProducts } from "~/mocks/products";
import type { ProductCategory } from "~/types/product";

const route = useRoute();
const toast = useToast();
const cart = useCartStore();
const auth = useAuthStore();
const reviewStore = useReviewStore();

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

const productReviews = computed(() =>
  product.value ? reviewStore.getByProductId(product.value.id) : [],
);

const averageRating = computed(() =>
  product.value ? reviewStore.getAverageRating(product.value.id) : null,
);

const reviewRating = ref(5);
const reviewContent = ref("");
const reviewError = ref<string | null>(null);

function formatReviewDate(iso: string) {
  return new Intl.DateTimeFormat("pl-PL", { dateStyle: "medium" }).format(new Date(iso));
}

function submitReview() {
  reviewError.value = null;
  if (!product.value || !auth.user) return;

  if (reviewContent.value.trim().length < 5) {
    reviewError.value = "Napisz co najmniej 5 znaków opinii.";
    return;
  }

  reviewStore.addReview({
    productId: product.value.id,
    authorName: auth.fullName,
    authorEmail: auth.user.email,
    rating: reviewRating.value,
    content: reviewContent.value,
  });

  reviewContent.value = "";
  reviewRating.value = 5;

  toast.add({
    title: "Opinia dodana",
    description: "Dziękujemy za ocenę produktu!",
    icon: "i-lucide-star",
    color: "success",
  });
}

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
              ({{ productReviews.length }}
              {{ productReviews.length === 1 ? "opinia" : "opinii" }})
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

    <section id="opinie" class="space-y-6 border-t border-default pt-10">
      <div class="flex items-center justify-between">
        <div class="flex items-center gap-3">
          <h2 class="text-xl font-bold tracking-tight">Opinie klientów</h2>
          <UBadge variant="subtle" size="md" :label="`${productReviews.length}`" />
        </div>
        <div v-if="averageRating" class="flex items-center gap-2 text-sm">
          <span class="font-semibold">{{ averageRating }} / 5</span>
          <span class="text-muted">średnia ocena</span>
        </div>
      </div>

      <div class="grid grid-cols-12 items-start gap-8">
        <div class="col-span-5">
          <UCard :ui="{ header: 'px-5 py-3.5', body: 'p-5' }">
            <template #header>
              <h3 class="text-sm font-semibold">Dodaj swoją opinię</h3>
            </template>

            <div v-if="!auth.isAuthenticated" class="space-y-3 text-sm">
              <p class="text-muted">
                Zaloguj się na swoje konto, aby wystawić ocenę i opinię o tym produkcie.
              </p>
              <UButton to="/login" size="sm" icon="i-lucide-log-in" label="Zaloguj się" />
            </div>

            <form v-else class="space-y-4" @submit.prevent="submitReview">
              <div class="space-y-1.5">
                <span class="text-sm font-medium">Ocena</span>
                <div class="flex items-center gap-1">
                  <button
                    v-for="star in 5"
                    :key="star"
                    type="button"
                    class="cursor-pointer p-0.5 transition hover:scale-110"
                    @click="reviewRating = star"
                  >
                    <UIcon
                      name="i-lucide-star"
                      class="size-6"
                      :class="
                        star <= reviewRating ? 'text-amber-500 fill-amber-500' : 'text-zinc-300'
                      "
                    />
                  </button>
                  <span class="ml-2 text-xs text-muted">{{ reviewRating }} / 5</span>
                </div>
              </div>

              <UFormField label="Treść opinii" required>
                <UTextarea
                  v-model="reviewContent"
                  :rows="3"
                  placeholder="Jak oceniasz jakość materiału, krój i rozmiarówkę?"
                  class="w-full"
                />
              </UFormField>

              <UAlert
                v-if="reviewError"
                color="error"
                variant="subtle"
                icon="i-lucide-alert-circle"
                :title="reviewError"
              />

              <UButton type="submit" block icon="i-lucide-send" label="Opublikuj opinię" />
            </form>
          </UCard>
        </div>

        <div class="col-span-7 space-y-3">
          <div
            v-if="productReviews.length === 0"
            class="rounded-xl border border-dashed border-default p-10 text-center text-sm text-muted"
          >
            Ten produkt nie ma jeszcze opinii. Bądź pierwszą osobą, która go oceni!
          </div>

          <UCard v-for="review in productReviews" :key="review.id" :ui="{ body: 'p-4 space-y-2' }">
            <div class="flex items-center justify-between gap-2">
              <div class="flex items-center gap-2">
                <span class="text-sm font-semibold">{{ review.authorName }}</span>
                <span class="text-xs text-muted">• {{ formatReviewDate(review.createdAt) }}</span>
              </div>

              <div class="flex items-center gap-0.5 text-amber-500">
                <UIcon
                  v-for="star in 5"
                  :key="star"
                  name="i-lucide-star"
                  class="size-3.5"
                  :class="star <= review.rating ? 'fill-current' : 'text-zinc-300'"
                />
              </div>
            </div>

            <p class="text-sm text-muted leading-relaxed">{{ review.content }}</p>
          </UCard>
        </div>
      </div>
    </section>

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
