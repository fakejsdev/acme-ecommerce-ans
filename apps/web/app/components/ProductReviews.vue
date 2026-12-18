<script setup lang="ts">
export interface ApiReview {
  id: number;
  productId: number;
  authorEmail: string;
  rating: number;
  content: string | null;
}

const props = defineProps<{
  sku: string;
  reviews: ApiReview[];
  averageRating: number | null;
}>();

const emit = defineEmits<{
  submitted: [];
}>();

const config = useRuntimeConfig();
const auth = useAuthStore();
const toast = useToast();

const reviewRating = ref(5);
const reviewContent = ref("");
const reviewError = ref<string | null>(null);
const isSubmitting = ref(false);

async function submitReview() {
  reviewError.value = null;
  if (!auth.user) return;

  if (reviewContent.value.trim().length < 5) {
    reviewError.value = "Napisz co najmniej 5 znaków opinii.";
    return;
  }

  isSubmitting.value = true;
  try {
    await $fetch(`${config.public.apiBase}/api/products/${props.sku}/reviews`, {
      method: "POST",
      body: {
        rating: reviewRating.value,
        content: reviewContent.value.trim(),
        userId: auth.user.id,
      },
    });

    reviewContent.value = "";
    reviewRating.value = 5;
    emit("submitted");

    toast.add({
      title: "Opinia dodana",
      description: "Zapisano w bazie ACME_Shop!",
      icon: "i-lucide-star",
      color: "success",
    });
  } catch {
    reviewError.value = "Nie udało się zapisać opinii. Sprawdź czy ACME.Core działa.";
  } finally {
    isSubmitting.value = false;
  }
}
</script>

<template>
  <section id="opinie" class="space-y-6 border-t border-default pt-10">
    <div class="flex items-center justify-between">
      <div class="flex items-center gap-3">
        <h2 class="text-xl font-bold tracking-tight">Opinie klientów</h2>
        <UBadge variant="subtle" size="md" :label="`${reviews.length}`" />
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

            <UButton
              type="submit"
              block
              icon="i-lucide-send"
              label="Opublikuj opinię"
              :loading="isSubmitting"
            />
          </form>
        </UCard>
      </div>

      <div class="col-span-7 space-y-3">
        <div
          v-if="reviews.length === 0"
          class="rounded-xl border border-dashed border-default p-10 text-center text-sm text-muted"
        >
          Ten produkt nie ma jeszcze opinii. Bądź pierwszą osobą, która go oceni!
        </div>

        <UCard v-for="review in reviews" :key="review.id" :ui="{ body: 'p-4 space-y-2' }">
          <div class="flex items-center justify-between gap-2">
            <span class="text-sm font-semibold">{{ review.authorEmail }}</span>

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

          <p v-if="review.content" class="text-sm text-muted leading-relaxed">
            {{ review.content }}
          </p>
        </UCard>
      </div>
    </div>
  </section>
</template>
