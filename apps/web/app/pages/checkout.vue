<script setup lang="ts">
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

interface SubmittedOrder {
  id: number;
  orderNumber: string;
  email: string;
  total: number;
  itemsCount: number;
  shippingLabel: string;
  paymentLabel: string;
  status: "pending_payment" | "paid" | "timed_out";
}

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
  if (!submittedOrder.value || submittedOrder.value.status !== "pending_payment") return;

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
  if (!submittedOrder.value || submittedOrder.value.status !== "pending_payment") return;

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
    <div v-if="submittedOrder" class="my-auto mx-auto w-full max-w-xl py-8">
      <UCard :ui="{ body: 'p-6 sm:p-8 space-y-6' }">
        <div class="flex flex-col items-center text-center gap-3">
          <div
            class="flex h-12 w-12 items-center justify-center rounded-full"
            :class="
              submittedOrder.status === 'paid'
                ? 'bg-success/10 text-success'
                : submittedOrder.status === 'timed_out'
                  ? 'bg-error/10 text-error'
                  : 'bg-warning/10 text-warning'
            "
          >
            <UIcon
              :name="
                submittedOrder.status === 'paid'
                  ? 'i-lucide-check'
                  : submittedOrder.status === 'timed_out'
                    ? 'i-lucide-timer-off'
                    : 'i-lucide-clock'
              "
              class="size-6"
            />
          </div>

          <div class="space-y-1">
            <h1 class="text-2xl font-bold tracking-tight">
              {{
                submittedOrder.status === "paid"
                  ? "Płatność potwierdzona!"
                  : submittedOrder.status === "timed_out"
                    ? "Płatność wygasła (timeout)"
                    : "Oczekiwanie na płatność"
              }}
            </h1>
            <p class="text-sm text-muted">
              Zamówienie
              <span class="font-mono font-semibold text-default">
                {{ submittedOrder.orderNumber }}
              </span>
            </p>
          </div>

          <UBadge
            :color="
              submittedOrder.status === 'paid'
                ? 'success'
                : submittedOrder.status === 'timed_out'
                  ? 'error'
                  : 'warning'
            "
            variant="subtle"
            size="lg"
            :label="
              submittedOrder.status === 'paid'
                ? 'Status: Opłacone — w realizacji'
                : submittedOrder.status === 'timed_out'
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
              submittedOrder.status === 'paid'
                ? 'text-success'
                : submittedOrder.status === 'timed_out'
                  ? 'text-error'
                  : 'text-warning'
            "
          >
            <UIcon
              :name="
                submittedOrder.status === 'paid'
                  ? 'i-lucide-check-circle'
                  : submittedOrder.status === 'timed_out'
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
              <span class="font-medium">{{ submittedOrder.email }}</span>
            </div>
            <div class="flex items-center justify-between gap-4 px-4 py-3">
              <span class="text-muted">Produkty</span>
              <span class="font-medium">{{ submittedOrder.itemsCount }} szt.</span>
            </div>
            <div class="flex items-center justify-between gap-4 px-4 py-3">
              <span class="text-muted">Dostawa</span>
              <span class="font-medium">{{ submittedOrder.shippingLabel }}</span>
            </div>
            <div class="flex items-center justify-between gap-4 px-4 py-3">
              <span class="text-muted">Płatność</span>
              <span class="font-medium">{{ submittedOrder.paymentLabel }}</span>
            </div>
          </div>
          <div
            class="flex items-center justify-between gap-4 border-t border-default bg-elevated px-4 py-3 text-base font-bold"
          >
            <span>Kwota do zapłaty</span>
            <span>{{ submittedOrder.total.toFixed(2) }} zł</span>
          </div>
        </div>

        <div class="flex flex-col gap-2 pt-1">
          <UButton
            v-if="submittedOrder.status === 'pending_payment'"
            size="lg"
            block
            icon="i-lucide-credit-card"
            label="Symuluj opłacenie PayU"
            :loading="isSimulatingPayment"
            :disabled="isSimulatingTimeout"
            @click="simulatePayuWebhook"
          />
          <UButton
            v-if="submittedOrder.status === 'pending_payment'"
            size="md"
            variant="outline"
            color="error"
            block
            icon="i-lucide-timer-off"
            label="Symuluj timeout płatności (15 min)"
            :loading="isSimulatingTimeout"
            :disabled="isSimulatingPayment"
            @click="simulatePaymentTimeout"
          />
          <div class="grid grid-cols-2 gap-2">
            <UButton to="/orders" variant="outline" color="neutral" block label="Moje zamówienia" />
            <UButton
              to="/products"
              variant="ghost"
              color="neutral"
              block
              label="Kontynuuj zakupy"
            />
          </div>
        </div>
      </UCard>
    </div>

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
          <UCard :ui="{ header: 'px-5 py-3.5', body: 'p-5' }">
            <template #header>
              <h2 class="text-sm font-semibold">Produkty w koszyku</h2>
            </template>

            <div class="divide-y divide-default">
              <div
                v-for="item in cart.items"
                :key="`${item.product.sku}-${item.size}`"
                class="flex items-center gap-4 py-3 first:pt-0 last:pb-0"
              >
                <NuxtLink
                  :to="`/products/${item.product.sku}`"
                  class="block h-16 w-14 shrink-0 overflow-hidden rounded-md border border-default bg-elevated"
                >
                  <img
                    :src="item.product.imageUrl"
                    :alt="item.product.name"
                    width="56"
                    height="64"
                    class="h-full w-full object-cover"
                  >
                </NuxtLink>

                <div class="min-w-0 flex-1">
                  <NuxtLink
                    :to="`/products/${item.product.sku}`"
                    class="text-sm font-medium hover:underline line-clamp-1"
                  >
                    {{ item.product.name }}
                  </NuxtLink>
                  <div class="mt-1 flex items-center gap-2 text-xs text-muted">
                    <UBadge
                      variant="subtle"
                      color="neutral"
                      size="sm"
                      :label="`Rozmiar: ${item.size}`"
                    />
                    <span class="font-mono">{{ item.product.sku }}</span>
                  </div>
                </div>

                <div class="flex items-center rounded-md border border-default">
                  <UButton
                    icon="i-lucide-minus"
                    size="xs"
                    variant="ghost"
                    color="neutral"
                    @click="cart.updateQuantity(item.product.sku, item.size, item.quantity - 1)"
                  />
                  <span class="w-7 text-center text-sm font-medium">{{ item.quantity }}</span>
                  <UButton
                    icon="i-lucide-plus"
                    size="xs"
                    variant="ghost"
                    color="neutral"
                    :disabled="item.quantity >= item.product.stock"
                    @click="cart.updateQuantity(item.product.sku, item.size, item.quantity + 1)"
                  />
                </div>

                <div class="w-24 text-right text-sm font-semibold">
                  {{ (item.product.price * item.quantity).toFixed(2) }} zł
                </div>

                <UButton
                  icon="i-lucide-x"
                  size="xs"
                  variant="ghost"
                  color="neutral"
                  aria-label="Usuń produkt"
                  @click="cart.removeItem(item.product.sku, item.size)"
                />
              </div>
            </div>
          </UCard>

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
                  `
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

        <UCard class="col-span-4 sticky top-24" :ui="{ header: 'px-5 py-3.5', body: 'p-5' }">
          <template #header>
            <h2 class="text-sm font-semibold">Podsumowanie</h2>
          </template>

          <div class="space-y-3 text-sm">
            <div class="flex justify-between">
              <span class="text-muted">Wartość produktów</span>
              <span>{{ cart.totalPrice.toFixed(2) }} zł</span>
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
              Brakuje {{ (FREE_SHIPPING_THRESHOLD - cart.totalPrice).toFixed(2) }} zł do darmowej
              dostawy.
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
              @click="submitOrder"
            />

            <p class="text-center text-xs text-muted">
              Bezpieczna płatność przez PayU. Realizacja rusza automatycznie po zaksięgowaniu
              wpłaty.
            </p>
          </div>
        </UCard>
      </div>
    </div>
  </div>
</template>
