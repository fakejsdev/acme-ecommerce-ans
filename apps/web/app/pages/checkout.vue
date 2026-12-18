<script setup lang="ts">
import type { SubmittedOrder } from "~/components/CheckoutOrderConfirmation.vue";

const cart = useCartStore();
const orderStore = useOrderStore();
const toast = useToast();

const FREE_SHIPPING_THRESHOLD = 300;

const shippingMethods = [
  { id: "inpost", label: "Paczkomat InPost 24/7", eta: "1–2 dni robocze", price: 12 },
  { id: "dpd", label: "Kurier DPD", eta: "1–2 dni robocze", price: 15 },
  { id: "pickup", label: "Odbiór osobisty (Showroom)", eta: "Gotowe w 24h", price: 0 },
] as const;

type ShippingId = (typeof shippingMethods)[number]["id"];

const paymentMethods = [
  {
    id: "payu-blik",
    label: "PayU — BLIK",
    description: "Kod z aplikacji bankowej",
    icon: "i-lucide-smartphone",
  },
  {
    id: "payu-card",
    label: "PayU — Karta płatnicza",
    description: "Visa, Mastercard, Apple Pay",
    icon: "i-lucide-credit-card",
  },
  {
    id: "payu-transfer",
    label: "PayU — Szybki przelew",
    description: "Natychmiastowy przelew online",
    icon: "i-lucide-landmark",
  },
] as const;

type PaymentId = (typeof paymentMethods)[number]["id"];

const selectedShipping = ref<ShippingId>("inpost");
const selectedPayment = ref<PaymentId>("payu-blik");
const isSubmitting = ref(false);
const isSimulatingPayment = ref(false);
const isSimulatingTimeout = ref(false);
const submittedOrder = ref<SubmittedOrder | null>(null);
const formError = ref<string | null>(null);

const form = reactive({
  firstName: "",
  lastName: "",
  email: "",
  phone: "",
  street: "",
  postalCode: "",
  city: "",
});

const currentShipping = computed(
  () => shippingMethods.find((m) => m.id === selectedShipping.value) ?? shippingMethods[0],
);

const currentPayment = computed(
  () => paymentMethods.find((m) => m.id === selectedPayment.value) ?? paymentMethods[0],
);

const shippingCost = computed(() => {
  if (currentShipping.value.price === 0) return 0;
  if (cart.totalPrice >= FREE_SHIPPING_THRESHOLD) return 0;
  return currentShipping.value.price;
});

const grandTotal = computed(() => cart.totalPrice + shippingCost.value);

function fillMockData() {
  form.firstName = "Jan";
  form.lastName = "Kowalski";
  form.email = "jan.kowalski@acme.test";
  form.phone = "+48 600 123 456";
  form.street = "ul. Przykładowa 12/4";
  form.postalCode = "00-001";
  form.city = "Warszawa";
  formError.value = null;
}

async function submitOrder() {
  formError.value = null;

  if (
    !form.firstName.trim() ||
    !form.lastName.trim() ||
    !form.email.trim() ||
    !form.street.trim() ||
    !form.postalCode.trim() ||
    !form.city.trim()
  ) {
    formError.value = "Uzupełnij wszystkie wymagane pola dostawy.";
    return;
  }

  isSubmitting.value = true;
  const itemsCountSnapshot = cart.totalCount;

  try {
    const created = await orderStore.createOrder({
      email: form.email.trim(),
      street: form.street.trim(),
      postalCode: form.postalCode.trim(),
      city: form.city.trim(),
      shippingMethod: selectedShipping.value,
      paymentMethod: selectedPayment.value,
    });

    submittedOrder.value = {
      id: created.id,
      orderNumber: created.orderNumber,
      email: form.email.trim(),
      total: created.total,
      itemsCount: itemsCountSnapshot,
      shippingLabel: currentShipping.value.label,
      paymentLabel: currentPayment.value.label,
      status: "pending_payment",
    };

    toast.add({
      title: "Zamówienie utworzone",
      description: `Numer zamówienia: ${created.orderNumber}`,
      icon: "i-lucide-check-circle",
      color: "success",
    });
  } catch (err: unknown) {
    formError.value =
      (err as { data?: { message?: string } })?.data?.message ??
      "Nie udało się utworzyć zamówienia. Sprawdź czy ACME.Core działa.";
  } finally {
    isSubmitting.value = false;
  }
}

async function simulatePayuWebhook() {
  if (submittedOrder.value?.status !== "pending_payment") return;

  isSimulatingPayment.value = true;
  try {
    await orderStore.payOrder(submittedOrder.value.id);
    submittedOrder.value.status = "paid";

    toast.add({
      title: "Płatność potwierdzona",
      description: "Zamówienie zostało opłacone i przekazane do realizacji.",
      icon: "i-lucide-badge-check",
      color: "success",
    });
  } catch {
    toast.add({
      title: "Błąd płatności",
      description: "Nie udało się potwierdzić płatności.",
      color: "error",
    });
  } finally {
    isSimulatingPayment.value = false;
  }
}

async function simulatePaymentTimeout() {
  if (submittedOrder.value?.status !== "pending_payment") return;

  isSimulatingTimeout.value = true;
  try {
    await orderStore.timeoutOrder(submittedOrder.value.id);
    submittedOrder.value.status = "timed_out";

    toast.add({
      title: "Timeout płatności",
      description: "Przekroczono limit 15 min. Zamówienie zostało anulowane.",
      icon: "i-lucide-timer-off",
      color: "error",
    });
  } catch {
    toast.add({
      title: "Błąd",
      description: "Nie udało się zasymulować timeoutu płatności.",
      color: "error",
    });
  } finally {
    isSimulatingTimeout.value = false;
  }
}
</script>

<template>
  <div class="flex-1 flex flex-col">
    <CheckoutOrderConfirmation
      v-if="submittedOrder"
      :order="submittedOrder"
      :is-simulating-payment="isSimulatingPayment"
      :is-simulating-timeout="isSimulatingTimeout"
      @pay="simulatePayuWebhook"
      @timeout="simulatePaymentTimeout"
    />

    <div
      v-else-if="cart.items.length === 0"
      class="my-auto flex flex-col items-center justify-center gap-3 rounded-xl border border-dashed border-default py-20 text-center"
    >
      <UIcon name="i-lucide-shopping-cart" class="size-10 text-muted" />
      <h1 class="text-2xl font-bold">Twój koszyk jest pusty</h1>
      <p class="text-sm text-muted">
        Dodaj produkty z katalogu, aby przejść do realizacji zamówienia.
      </p>
      <UButton
        to="/products"
        size="lg"
        label="Przejdź do katalogu"
        icon="i-lucide-arrow-right"
        class="mt-2"
      />
    </div>

    <div v-else class="space-y-6">
      <div class="flex items-center justify-between border-b border-default pb-4">
        <div class="flex items-center gap-3">
          <h1 class="text-2xl font-bold tracking-tight">Koszyk i zamówienie</h1>
          <UBadge variant="subtle" size="md" :label="`${cart.totalCount} szt.`" />
        </div>

        <UButton
          variant="ghost"
          color="error"
          size="sm"
          icon="i-lucide-trash-2"
          label="Wyczyść koszyk"
          @click="cart.clear()"
        />
      </div>

      <div class="grid grid-cols-12 items-start gap-6">
        <div class="col-span-8 space-y-5">
          <CheckoutCartItems />

          <UCard :ui="{ header: 'px-5 py-3.5', body: 'p-5' }">
            <template #header>
              <div class="flex items-center justify-between gap-2">
                <h2 class="text-sm font-semibold">Dane odbiorcy i adres dostawy</h2>
                <UButton
                  size="xs"
                  variant="subtle"
                  color="neutral"
                  icon="i-lucide-sparkles"
                  label="Uzupełnij danymi mock"
                  @click="fillMockData"
                />
              </div>
            </template>

            <div class="grid grid-cols-2 gap-3.5">
              <UFormField label="Imię" required>
                <UInput v-model="form.firstName" placeholder="Jan" class="w-full" />
              </UFormField>

              <UFormField label="Nazwisko" required>
                <UInput v-model="form.lastName" placeholder="Kowalski" class="w-full" />
              </UFormField>

              <UFormField label="Email" required>
                <UInput
                  v-model="form.email"
                  type="email"
                  placeholder="jan@example.com"
                  class="w-full"
                />
              </UFormField>

              <UFormField label="Telefon">
                <UInput
                  v-model="form.phone"
                  type="tel"
                  placeholder="+48 600 000 000"
                  class="w-full"
                />
              </UFormField>

              <UFormField label="Ulica i numer" required class="col-span-2">
                <UInput v-model="form.street" placeholder="ul. Przykładowa 12/4" class="w-full" />
              </UFormField>

              <UFormField label="Kod pocztowy" required>
                <UInput v-model="form.postalCode" placeholder="00-001" class="w-full" />
              </UFormField>

              <UFormField label="Miasto" required>
                <UInput v-model="form.city" placeholder="Warszawa" class="w-full" />
              </UFormField>
            </div>
          </UCard>

          <div class="grid grid-cols-2 gap-5">
            <UCard :ui="{ header: 'px-5 py-3.5', body: 'p-5' }">
              <template #header>
                <h2 class="text-sm font-semibold">Dostawa</h2>
              </template>

              <div class="space-y-2">
                <button
                  v-for="method in shippingMethods"
                  :key="method.id"
                  type="button"
                  class="flex w-full cursor-pointer items-center justify-between gap-3 rounded-lg border p-3.5 text-left transition"
                  :class="
                    selectedShipping === method.id
                      ? 'border-primary bg-primary/5'
                      : 'border-default hover:border-accented'
                  "
                  @click="selectedShipping = method.id"
                >
                  <div class="flex flex-col items-start gap-0.5 text-left">
                    <p class="text-sm font-medium">{{ method.label }}</p>
                    <p class="text-xs text-muted">{{ method.eta }}</p>
                  </div>
                  <span class="shrink-0 text-sm font-semibold">
                    {{
                      method.price === 0 || cart.totalPrice >= FREE_SHIPPING_THRESHOLD
                        ? "0.00 zł"
                        : `${method.price.toFixed(2)} zł`
                    }}
                  </span>
                </button>
              </div>
            </UCard>

            <UCard :ui="{ header: 'px-5 py-3.5', body: 'p-5' }">
              <template #header>
                <h2 class="text-sm font-semibold">Płatność</h2>
              </template>

              <div class="space-y-2">
                <button
                  v-for="method in paymentMethods"
                  :key="method.id"
                  type="button"
                  class="flex w-full cursor-pointer items-center gap-3 rounded-lg border p-3.5 text-left transition"
                  :class="
                    selectedPayment === method.id
                      ? 'border-primary bg-primary/5'
                      : 'border-default hover:border-accented'
                  "
                  @click="selectedPayment = method.id"
                >
                  <UIcon :name="method.icon" class="size-5 shrink-0" />
                  <div class="flex flex-col items-start gap-0.5 text-left">
                    <p class="text-sm font-medium">{{ method.label }}</p>
                    <p class="text-xs text-muted">{{ method.description }}</p>
                  </div>
                </button>
              </div>
            </UCard>
          </div>
        </div>

        <CheckoutSummary
          :subtotal="cart.totalPrice"
          :shipping-cost="shippingCost"
          :free-shipping-threshold="FREE_SHIPPING_THRESHOLD"
          :grand-total="grandTotal"
          :form-error="formError"
          :is-submitting="isSubmitting"
          @submit="submitOrder"
        />
      </div>
    </div>
  </div>
</template>
