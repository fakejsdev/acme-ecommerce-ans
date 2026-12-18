<script setup lang="ts">
defineProps<{
  subtotal: number;
  shippingCost: number;
  freeShippingThreshold: number;
  grandTotal: number;
  formError: string | null;
  isSubmitting: boolean;
}>();

const emit = defineEmits<{
  submit: [];
}>();
</script>

<template>
  <UCard class="col-span-4 sticky top-24" :ui="{ header: 'px-5 py-3.5', body: 'p-5' }">
    <template #header>
      <h2 class="text-sm font-semibold">Podsumowanie</h2>
    </template>

    <div class="space-y-3 text-sm">
      <div class="flex justify-between">
        <span class="text-muted">Wartość produktów</span>
        <span>{{ subtotal.toFixed(2) }} zł</span>
      </div>

      <div class="flex items-center justify-between">
        <span class="text-muted">Dostawa</span>
        <span v-if="shippingCost === 0" class="flex items-center gap-1.5">
          <UBadge color="success" variant="subtle" size="sm" label="Darmowa" />
          <span>0.00 zł</span>
        </span>
        <span v-else>{{ shippingCost.toFixed(2) }} zł</span>
      </div>

      <p v-if="shippingCost > 0" class="text-xs text-muted">
        Brakuje {{ (freeShippingThreshold - subtotal).toFixed(2) }} zł do darmowej dostawy.
      </p>

      <div
        class="flex items-baseline justify-between border-t border-default pt-3 text-base font-bold"
      >
        <span>Razem do zapłaty</span>
        <span class="text-xl">{{ grandTotal.toFixed(2) }} zł</span>
      </div>

      <UAlert
        v-if="formError"
        color="error"
        variant="subtle"
        icon="i-lucide-alert-circle"
        :title="formError"
      />

      <UButton
        size="lg"
        block
        icon="i-lucide-lock"
        label="Zamawiam i płacę"
        :loading="isSubmitting"
        class="mt-2"
        @click="emit('submit')"
      />

      <p class="text-center text-xs text-muted">
        Bezpieczna płatność przez PayU. Realizacja rusza automatycznie po zaksięgowaniu wpłaty.
      </p>
    </div>
  </UCard>
</template>
