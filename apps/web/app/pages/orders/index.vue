<script setup lang="ts">
import type { OrderStatus, RmaStatus } from "~/types/order";

const orderStore = useOrderStore();
const consoleStore = useConsoleStore();
const toast = useToast();

const rmaModalOpen = ref(false);
const rmaTargetOrderNumber = ref<string | null>(null);
const rmaReason = ref("");
const rmaError = ref<string | null>(null);

const rmaPresets = [
  "Nietrafiony rozmiar",
  "Produkt niezgodny z oczekiwaniami",
  "Wada fabryczna / uszkodzenie",
];

const rmaStatusMeta: Record<RmaStatus, { label: string; color: "warning" | "success" | "error" }> =
  {
    reported: { label: "Zwrot zgłoszony (RMA)", color: "warning" },
    approved: { label: "Zwrot zaakceptowany", color: "success" },
    rejected: { label: "Zwrot odrzucony", color: "error" },
  };

function openRmaModal(orderNumber: string) {
  rmaTargetOrderNumber.value = orderNumber;
  rmaReason.value = "";
  rmaError.value = null;
  rmaModalOpen.value = true;
}

function submitRma() {
  rmaError.value = null;
  if (!rmaTargetOrderNumber.value) return;
  if (rmaReason.value.trim().length < 5) {
    rmaError.value = "Podaj powód zwrotu (min. 5 znaków).";
    return;
  }

  orderStore.requestReturn(rmaTargetOrderNumber.value, rmaReason.value);
  toast.add({
    title: "Zgłoszenie RMA przyjęte",
    description: `Zamówienie ${rmaTargetOrderNumber.value} zostało oznaczone do zwrotu.`,
    icon: "i-lucide-rotate-ccw",
    color: "warning",
  });

  rmaModalOpen.value = false;
  rmaTargetOrderNumber.value = null;
  rmaReason.value = "";
}

function handleApproveRma(orderNumber: string) {
  orderStore.approveReturn(orderNumber);
  toast.add({
    title: "Zwrot zaakceptowany",
    description: "Stan magazynowy produktów został przywrócony (trigger SQL).",
    icon: "i-lucide-check-circle",
    color: "success",
  });
}

const statusMeta: Record<
  OrderStatus,
  { label: string; color: "warning" | "success" | "info" | "neutral" | "error" }
> = {
  pending_payment: { label: "Oczekuje na płatność", color: "warning" },
  paid: { label: "Opłacone", color: "success" },
  processing: { label: "W realizacji", color: "info" },
  shipped: { label: "Wysłane", color: "success" },
  cancelled: { label: "Anulowane", color: "error" },
};

function formatDate(iso: string) {
  return new Intl.DateTimeFormat("pl-PL", {
    dateStyle: "medium",
    timeStyle: "short",
  }).format(new Date(iso));
}

function markAsPaid(orderNumber: string) {
  orderStore.updateStatus(orderNumber, "paid");
  consoleStore.log("PAYU", `POST /webhooks/payment (${orderNumber}) • status: COMPLETED`);
  consoleStore.log("SAGA", `OrderSagaState[${orderNumber}]: AwaitingPayment → Paid`, {
    level: "success",
  });
  consoleStore.log("SQL", `UPDATE Orders SET Status = 'Paid' WHERE OrderNumber = '${orderNumber}'`);
  toast.add({
    title: "Płatność potwierdzona",
    description: `Zamówienie ${orderNumber} zmieniło status na Opłacone.`,
    icon: "i-lucide-badge-check",
    color: "success",
  });
}

function cancelOrder(orderNumber: string) {
  orderStore.updateStatus(orderNumber, "cancelled");
  consoleStore.log("SAGA", `OrderSagaState[${orderNumber}]: AwaitingPayment → Cancelled`, {
    level: "warn",
  });
  consoleStore.log(
    "SQL",
    `UPDATE Orders SET Status = 'Cancelled' WHERE OrderNumber = '${orderNumber}'`,
    { level: "warn" },
  );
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

      <UButton
        v-if="orderStore.orders.length > 0"
        variant="ghost"
        color="error"
        size="sm"
        icon="i-lucide-trash-2"
        label="Wyczyść historię"
        @click="orderStore.clear()"
      />
    </div>

    <div
      v-if="orderStore.orders.length === 0"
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
      <UCard
        v-for="order in orderStore.orders"
        :key="order.orderNumber"
        :ui="{ header: 'px-5 py-3.5', body: 'p-5', footer: 'px-5 py-3.5' }"
      >
        <template #header>
          <div class="flex items-center justify-between gap-4">
            <div class="flex items-center gap-3">
              <span class="font-mono text-sm font-bold">{{ order.orderNumber }}</span>
              <span class="text-xs text-muted">{{ formatDate(order.createdAt) }}</span>
            </div>

            <UBadge
              :color="statusMeta[order.status].color"
              variant="subtle"
              size="md"
              :label="statusMeta[order.status].label"
            />
          </div>
        </template>

        <div class="divide-y divide-default">
          <div
            v-for="item in order.items"
            :key="`${order.orderNumber}-${item.sku}-${item.size}`"
            class="flex items-center gap-4 py-3 first:pt-0 last:pb-0"
          >
            <NuxtLink
              :to="`/products/${item.sku}`"
              class="block h-14 w-12 shrink-0 overflow-hidden rounded-md border border-default bg-elevated"
            >
              <img
                :src="item.imageUrl"
                :alt="item.name"
                width="48"
                height="56"
                class="h-full w-full object-cover"
              >
            </NuxtLink>

            <div class="min-w-0 flex-1">
              <NuxtLink
                :to="`/products/${item.sku}`"
                class="text-sm font-medium hover:underline line-clamp-1"
              >
                {{ item.name }}
              </NuxtLink>
              <div class="mt-1 flex items-center gap-2 text-xs text-muted">
                <UBadge
                  variant="subtle"
                  color="neutral"
                  size="sm"
                  :label="`Rozmiar: ${item.size}`"
                />
                <span>Ilość: {{ item.quantity }}</span>
                <span class="font-mono">{{ item.sku }}</span>
              </div>
            </div>

            <div class="text-right text-sm font-semibold">
              {{ (item.unitPrice * item.quantity).toFixed(2) }} zł
            </div>
          </div>
        </div>

        <div
          v-if="order.rma"
          class="mt-4 flex items-center justify-between gap-4 rounded-lg border border-default bg-elevated px-4 py-3 text-xs"
        >
          <div class="space-y-1">
            <div class="flex items-center gap-2">
              <UBadge
                :color="rmaStatusMeta[order.rma.status].color"
                variant="subtle"
                size="sm"
                :label="rmaStatusMeta[order.rma.status].label"
              />
              <span class="text-muted">{{ formatDate(order.rma.createdAt) }}</span>
            </div>
            <p class="text-muted">
              Powód: <span class="text-default">{{ order.rma.reason }}</span>
            </p>
          </div>

          <UButton
            v-if="order.rma.status === 'reported'"
            size="xs"
            variant="subtle"
            color="success"
            icon="i-lucide-check"
            label="Symuluj akceptację RMA"
            @click="handleApproveRma(order.orderNumber)"
          />
        </div>

        <template #footer>
          <div class="flex items-center justify-between gap-4">
            <div class="flex flex-wrap items-center gap-x-5 gap-y-1 text-xs text-muted">
              <span>Dostawa: <strong class="text-default">{{ order.shippingLabel }}</strong></span>
              <span v-if="order.trackingNumber">
                Nr listu: <strong class="font-mono text-default">{{ order.trackingNumber }}</strong>
              </span>
              <span>Płatność: <strong class="text-default">{{ order.paymentLabel }}</strong></span>
              <span>
                Adres:
                <strong class="text-default">
                  {{ order.address.street }}, {{ order.address.postalCode }}
                  {{ order.address.city }}
                </strong>
              </span>
            </div>

            <div class="flex items-center gap-3 shrink-0">
              <template v-if="order.status === 'pending_payment'">
                <UButton
                  size="sm"
                  icon="i-lucide-credit-card"
                  label="Opłać (PayU)"
                  @click="markAsPaid(order.orderNumber)"
                />
                <UButton
                  size="sm"
                  variant="ghost"
                  color="error"
                  label="Anuluj"
                  @click="cancelOrder(order.orderNumber)"
                />
              </template>

              <UButton
                v-else-if="(order.status === 'paid' || order.status === 'shipped') && !order.rma"
                size="sm"
                variant="outline"
                color="neutral"
                icon="i-lucide-rotate-ccw"
                label="Zgłoś zwrot (RMA)"
                @click="openRmaModal(order.orderNumber)"
              />

              <span class="text-base font-bold">{{ order.total.toFixed(2) }} zł</span>
            </div>
          </div>
        </template>
      </UCard>
    </div>

    <UModal
      v-model:open="rmaModalOpen"
      title="Zgłoszenie zwrotu (RMA)"
      :description="rmaTargetOrderNumber ? `Zamówienie ${rmaTargetOrderNumber}` : ''"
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
              @click="rmaReason = preset"
            />
          </div>

          <UFormField label="Powód zwrotu" required>
            <UTextarea
              v-model="rmaReason"
              :rows="3"
              placeholder="Opisz powód zwrotu produktu..."
              class="w-full"
            />
          </UFormField>

          <UAlert
            v-if="rmaError"
            color="error"
            variant="subtle"
            icon="i-lucide-alert-circle"
            :title="rmaError"
          />

          <div class="flex justify-end gap-2 pt-2">
            <UButton
              type="button"
              variant="ghost"
              color="neutral"
              label="Anuluj"
              @click="rmaModalOpen = false"
            />
            <UButton type="submit" icon="i-lucide-rotate-ccw" label="Wyślij zgłoszenie RMA" />
          </div>
        </form>
      </template>
    </UModal>
  </div>
</template>
