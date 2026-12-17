<script setup lang="ts">
import type { OrderStatus } from "~/types/order";

const orderStore = useOrderStore();
const consoleStore = useConsoleStore();
const toast = useToast();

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

        <template #footer>
          <div class="flex items-center justify-between gap-4">
            <div class="flex flex-wrap items-center gap-x-5 gap-y-1 text-xs text-muted">
              <span>Dostawa: <strong class="text-default">{{ order.shippingLabel }}</strong></span>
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

              <span class="text-base font-bold">{{ order.total.toFixed(2) }} zł</span>
            </div>
          </div>
        </template>
      </UCard>
    </div>
  </div>
</template>
