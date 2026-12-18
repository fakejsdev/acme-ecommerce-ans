<script setup lang="ts">
import type { Order, OrderStatus, RmaStatus } from "~/types/order";

defineProps<{
  order: Order;
}>();

const emit = defineEmits<{
  pay: [id: number, orderNumber: string];
  cancel: [id: number, orderNumber: string];
  requestRma: [id: number, orderNumber: string];
  approveRma: [id: number];
}>();

const statusMeta: Record<
  OrderStatus,
  { label: string; color: "warning" | "success" | "info" | "neutral" | "error" }
> = {
  Oczekuje_na_platnosc: { label: "Oczekuje na płatność", color: "warning" },
  Oplacone: { label: "Opłacone", color: "success" },
  W_realizacji: { label: "W realizacji", color: "info" },
  Wyslane: { label: "Wysłane", color: "success" },
  Dostarczone: { label: "Dostarczone", color: "success" },
  Anulowane: { label: "Anulowane", color: "error" },
  Zwrocone: { label: "Zwrócone", color: "neutral" },
};

const rmaStatusMeta: Record<
  RmaStatus,
  { label: string; color: "warning" | "success" | "error" | "info" }
> = {
  Zgloszony: { label: "Zwrot zgłoszony (RMA)", color: "warning" },
  W_weryfikacji: { label: "W weryfikacji", color: "info" },
  Zaakceptowany: { label: "Zwrot zaakceptowany", color: "success" },
  Odrzucony: { label: "Zwrot odrzucony", color: "error" },
};

function formatDate(iso: string) {
  return new Intl.DateTimeFormat("pl-PL", {
    dateStyle: "medium",
    timeStyle: "short",
  }).format(new Date(iso));
}
</script>

<template>
  <UCard :ui="{ header: 'px-5 py-3.5', body: 'p-5', footer: 'px-5 py-3.5' }">
    <template #header>
      <div class="flex items-center justify-between gap-4">
        <div class="flex items-center gap-3">
          <span class="font-mono text-sm font-bold">{{ order.orderNumber }}</span>
          <span class="text-xs text-muted">{{ formatDate(order.createdAt) }}</span>
        </div>

        <UBadge
          :color="statusMeta[order.status]?.color ?? 'neutral'"
          variant="subtle"
          size="md"
          :label="statusMeta[order.status]?.label ?? order.status"
        />
      </div>
    </template>

    <div class="divide-y divide-default">
      <div
        v-for="item in order.items"
        :key="`${order.id}-${item.sku}-${item.size}`"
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
            <UBadge variant="subtle" color="neutral" size="sm" :label="`Rozmiar: ${item.size}`" />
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
        <UBadge
          :color="rmaStatusMeta[order.rma.status]?.color ?? 'neutral'"
          variant="subtle"
          size="sm"
          :label="rmaStatusMeta[order.rma.status]?.label ?? order.rma.status"
        />
        <p class="text-muted">Powód: <span class="text-default">{{ order.rma.reason }}</span></p>
      </div>

      <UButton
        v-if="order.rma.status === 'Zgloszony'"
        size="xs"
        variant="subtle"
        color="success"
        icon="i-lucide-check"
        label="Symuluj akceptację RMA"
        @click="emit('approveRma', order.id)"
      />
    </div>

    <template #footer>
      <div class="flex items-center justify-between gap-4">
        <div class="flex flex-wrap items-center gap-x-5 gap-y-1 text-xs text-muted">
          <span>Dostawa: <strong class="text-default">{{ order.courier }}</strong></span>
          <span v-if="order.trackingNumber">
            Nr listu: <strong class="font-mono text-default">{{ order.trackingNumber }}</strong>
          </span>
          <span>
            Adres:
            <strong class="text-default">
              {{ order.street }}, {{ order.postalCode }} {{ order.city }}
            </strong>
          </span>
        </div>

        <div class="flex items-center gap-3 shrink-0">
          <template v-if="order.status === 'Oczekuje_na_platnosc'">
            <UButton
              size="sm"
              icon="i-lucide-credit-card"
              label="Opłać (PayU)"
              @click="emit('pay', order.id, order.orderNumber)"
            />
            <UButton
              size="sm"
              variant="ghost"
              color="error"
              label="Anuluj"
              @click="emit('cancel', order.id, order.orderNumber)"
            />
          </template>

          <UButton
            v-else-if="
              (order.status === 'Oplacone' ||
                order.status === 'Wyslane' ||
                order.status === 'Dostarczone') &&
              !order.rma
            "
            size="sm"
            variant="outline"
            color="neutral"
            icon="i-lucide-rotate-ccw"
            label="Zgłoś zwrot (RMA)"
            @click="emit('requestRma', order.id, order.orderNumber)"
          />

          <span class="text-base font-bold">{{ order.total.toFixed(2) }} zł</span>
        </div>
      </div>
    </template>
  </UCard>
</template>
