<script setup lang="ts">
const open = defineModel<boolean>("open", { required: true });

const props = defineProps<{
  orderId: number | null;
  orderNumber: string | null;
}>();

const orderStore = useOrderStore();
const toast = useToast();

const reason = ref("");
const error = ref<string | null>(null);

const rmaPresets = [
  "Nietrafiony rozmiar",
  "Produkt niezgodny z oczekiwaniami",
  "Wada fabryczna / uszkodzenie",
];

watch(open, (isOpen) => {
  if (isOpen) {
    reason.value = "";
    error.value = null;
  }
});

async function submitRma() {
  error.value = null;
  if (!props.orderId) return;
  if (reason.value.trim().length < 5) {
    error.value = "Podaj powód zwrotu (min. 5 znaków).";
    return;
  }

  try {
    await orderStore.requestReturn(props.orderId, reason.value);
    toast.add({
      title: "Zgłoszenie RMA przyjęte",
      description: `Zamówienie ${props.orderNumber} zostało oznaczone do zwrotu.`,
      icon: "i-lucide-rotate-ccw",
      color: "warning",
    });
    open.value = false;
  } catch {
    error.value = "Nie udało się wysłać zgłoszenia RMA.";
  }
}
</script>

<template>
  <UModal
    v-model:open="open"
    title="Zgłoszenie zwrotu (RMA)"
    :description="orderNumber ? `Zamówienie ${orderNumber}` : ''"
  >
    <template #body>
      <form class="space-y-4" @submit.prevent="submitRma">
        <div class="flex flex-wrap gap-1.5">
          <UButton
            v-for="preset in rmaPresets"
            :key="preset"
            type="button"
            size="xs"
            variant="subtle"
            color="neutral"
            :label="preset"
            @click="reason = preset"
          />
        </div>

        <UFormField label="Powód zwrotu" required>
          <UTextarea
            v-model="reason"
            :rows="3"
            placeholder="Opisz powód zwrotu produktu..."
            class="w-full"
          />
        </UFormField>

        <UAlert
          v-if="error"
          color="error"
          variant="subtle"
          icon="i-lucide-alert-circle"
          :title="error"
        />

        <div class="flex justify-end gap-2 pt-2">
          <UButton
            type="button"
            variant="ghost"
            color="neutral"
            label="Anuluj"
            @click="open = false"
          />
          <UButton type="submit" icon="i-lucide-rotate-ccw" label="Wyślij zgłoszenie RMA" />
        </div>
      </form>
    </template>
  </UModal>
</template>
