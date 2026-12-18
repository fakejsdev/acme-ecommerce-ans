<script setup lang="ts">
const orderStore = useOrderStore();
const auth = useAuthStore();
const toast = useToast();

const rmaModalOpen = ref(false);
const rmaTargetOrderId = ref<number | null>(null);
const rmaTargetOrderNumber = ref<string | null>(null);

onMounted(() => {
  orderStore.load();
});

function openRmaModal(orderId: number, orderNumber: string) {
  rmaTargetOrderId.value = orderId;
  rmaTargetOrderNumber.value = orderNumber;
  rmaModalOpen.value = true;
}

async function handleApproveRma(orderId: number) {
  await orderStore.approveReturn(orderId);
  toast.add({
    title: "Zwrot zaakceptowany",
    description: "Trigger SQL przywrócił stan magazynowy produktów.",
    icon: "i-lucide-check-circle",
    color: "success",
  });
}

async function handlePay(orderId: number, orderNumber: string) {
  await orderStore.payOrder(orderId);
  toast.add({
    title: "Płatność potwierdzona",
    description: `Zamówienie ${orderNumber} zmieniło status na Opłacone.`,
    icon: "i-lucide-badge-check",
    color: "success",
  });
}

async function handleCancel(orderId: number, orderNumber: string) {
  await orderStore.cancelOrder(orderId);
  toast.add({
    title: "Zamówienie anulowane",
    description: `Zamówienie ${orderNumber} zostało anulowane.`,
    icon: "i-lucide-x-circle",
    color: "neutral",
  });
}
</script>

<template>
  <div class="flex-1 flex flex-col space-y-6">
    <div class="flex items-center justify-between border-b border-default pb-4">
      <div class="flex items-center gap-3">
        <h1 class="text-2xl font-bold tracking-tight">Moje zamówienia</h1>
        <UBadge variant="subtle" size="md" :label="`${orderStore.orders.length} szt.`" />
      </div>
    </div>

    <div
      v-if="!auth.isAuthenticated"
      class="my-auto flex flex-col items-center justify-center gap-3 rounded-xl border border-dashed border-default py-20 text-center"
    >
      <UIcon name="i-lucide-lock" class="size-10 text-muted" />
      <h2 class="text-xl font-bold">Zaloguj się, aby zobaczyć swoje zamówienia</h2>
      <p class="text-sm text-muted">
        Historia zamówień jest powiązana z Twoim kontem w bazie ACME_Shop.
      </p>
      <UButton to="/login" size="lg" label="Zaloguj się" icon="i-lucide-log-in" class="mt-2" />
    </div>

    <div
      v-else-if="orderStore.orders.length === 0"
      class="my-auto flex flex-col items-center justify-center gap-3 rounded-xl border border-dashed border-default py-20 text-center"
    >
      <UIcon name="i-lucide-receipt" class="size-10 text-muted" />
      <h2 class="text-xl font-bold">Brak zamówień</h2>
      <p class="text-sm text-muted">
        Nie złożyłeś jeszcze żadnego zamówienia. Sprawdź naszą kolekcję!
      </p>
      <UButton
        to="/products"
        size="lg"
        label="Przejdź do katalogu"
        icon="i-lucide-arrow-right"
        class="mt-2"
      />
    </div>

    <div v-else class="space-y-4">
      <OrderCard
        v-for="order in orderStore.orders"
        :key="order.id"
        :order="order"
        @pay="handlePay"
        @cancel="handleCancel"
        @request-rma="openRmaModal"
        @approve-rma="handleApproveRma"
      />
    </div>

    <OrderRmaModal
      v-model:open="rmaModalOpen"
      :order-id="rmaTargetOrderId"
      :order-number="rmaTargetOrderNumber"
    />
  </div>
</template>
