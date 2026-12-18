<script setup lang="ts">
export interface SubmittedOrder {
  id: number;
  orderNumber: string;
  email: string;
  total: number;
  itemsCount: number;
  shippingLabel: string;
  paymentLabel: string;
  status: "pending_payment" | "paid" | "timed_out";
}

defineProps<{
  order: SubmittedOrder;
  isSimulatingPayment: boolean;
  isSimulatingTimeout: boolean;
}>();

const emit = defineEmits<{
  pay: [];
  timeout: [];
}>();
</script>

<template>
  <div class="my-auto mx-auto w-full max-w-xl py-8">
    <UCard :ui="{ body: 'p-6 sm:p-8 space-y-6' }">
      <div class="flex flex-col items-center text-center gap-3">
        <div
          class="flex h-12 w-12 items-center justify-center rounded-full"
          :class="
            order.status === 'paid'
              ? 'bg-success/10 text-success'
              : order.status === 'timed_out'
                ? 'bg-error/10 text-error'
                : 'bg-warning/10 text-warning'
          "
        >
          <UIcon
            :name="
              order.status === 'paid'
                ? 'i-lucide-check'
                : order.status === 'timed_out'
                  ? 'i-lucide-timer-off'
                  : 'i-lucide-clock'
            "
            class="size-6"
          />
        </div>

        <div class="space-y-1">
          <h1 class="text-2xl font-bold tracking-tight">
            {{
              order.status === "paid"
                ? "Płatność potwierdzona!"
                : order.status === "timed_out"
                  ? "Płatność wygasła (timeout)"
                  : "Oczekiwanie na płatność"
            }}
          </h1>
          <p class="text-sm text-muted">
            Zamówienie
            <span class="font-mono font-semibold text-default">
              {{ order.orderNumber }}
            </span>
          </p>
        </div>

        <UBadge
          :color="
            order.status === 'paid' ? 'success' : order.status === 'timed_out' ? 'error' : 'warning'
          "
          variant="subtle"
          size="lg"
          :label="
            order.status === 'paid'
              ? 'Status: Opłacone — w realizacji'
              : order.status === 'timed_out'
                ? 'Status: Anulowane (timeout płatności)'
                : 'Status: Oczekuje na płatność PayU'
          "
        />
      </div>

      <div
        class="grid grid-cols-3 gap-3 rounded-lg border border-default bg-elevated p-4 text-center text-xs"
      >
        <div class="flex flex-col items-center gap-1.5 text-success font-medium">
          <UIcon name="i-lucide-check-circle" class="size-4" />
          <span>1. Złożone</span>
        </div>
        <div
          class="flex flex-col items-center gap-1.5 font-medium"
          :class="
            order.status === 'paid'
              ? 'text-success'
              : order.status === 'timed_out'
                ? 'text-error'
                : 'text-warning'
          "
        >
          <UIcon
            :name="
              order.status === 'paid'
                ? 'i-lucide-check-circle'
                : order.status === 'timed_out'
                  ? 'i-lucide-x-circle'
                  : 'i-lucide-clock'
            "
            class="size-4"
          />
          <span>2. Płatność PayU</span>
        </div>
        <div class="flex flex-col items-center gap-1.5 text-muted">
          <UIcon name="i-lucide-package" class="size-4" />
          <span>3. Wysyłka</span>
        </div>
      </div>

      <div class="overflow-hidden rounded-lg border border-default text-sm">
        <div class="divide-y divide-default">
          <div class="flex items-center justify-between gap-4 px-4 py-3">
            <span class="text-muted">Potwierdzenie wysłano na</span>
            <span class="font-medium">{{ order.email }}</span>
          </div>
          <div class="flex items-center justify-between gap-4 px-4 py-3">
            <span class="text-muted">Produkty</span>
            <span class="font-medium">{{ order.itemsCount }} szt.</span>
          </div>
          <div class="flex items-center justify-between gap-4 px-4 py-3">
            <span class="text-muted">Dostawa</span>
            <span class="font-medium">{{ order.shippingLabel }}</span>
          </div>
          <div class="flex items-center justify-between gap-4 px-4 py-3">
            <span class="text-muted">Płatność</span>
            <span class="font-medium">{{ order.paymentLabel }}</span>
          </div>
        </div>
        <div
          class="flex items-center justify-between gap-4 border-t border-default bg-elevated px-4 py-3 text-base font-bold"
        >
          <span>Kwota do zapłaty</span>
          <span>{{ order.total.toFixed(2) }} zł</span>
        </div>
      </div>

      <div class="flex flex-col gap-2 pt-1">
        <UButton
          v-if="order.status === 'pending_payment'"
          size="lg"
          block
          icon="i-lucide-credit-card"
          label="Symuluj opłacenie PayU"
          :loading="isSimulatingPayment"
          :disabled="isSimulatingTimeout"
          @click="emit('pay')"
        />
        <UButton
          v-if="order.status === 'pending_payment'"
          size="md"
          variant="outline"
          color="error"
          block
          icon="i-lucide-timer-off"
          label="Symuluj timeout płatności (15 min)"
          :loading="isSimulatingTimeout"
          :disabled="isSimulatingPayment"
          @click="emit('timeout')"
        />
        <div class="grid grid-cols-2 gap-2">
          <UButton to="/orders" variant="outline" color="neutral" block label="Moje zamówienia" />
          <UButton to="/products" variant="ghost" color="neutral" block label="Kontynuuj zakupy" />
        </div>
      </div>
    </UCard>
  </div>
</template>
