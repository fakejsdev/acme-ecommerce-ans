import type { CartItem } from "~/types/cart";
import type { Product } from "~/types/product";

export const useCartStore = defineStore("cart", () => {
  const config = useRuntimeConfig();
  const apiBase = config.public.apiBase;

  const items = ref<CartItem[]>([]);
  const isOpen = ref(false);
  const isLoading = ref(false);

  const totalCount = computed(() => items.value.reduce((sum, item) => sum + item.quantity, 0));

  const totalPrice = computed(() =>
    items.value.reduce((sum, item) => sum + item.product.price * item.quantity, 0),
  );

  function cloneSnapshot(): CartItem[] {
    return items.value.map((i) => ({ ...i }));
  }

  async function load() {
    if (!import.meta.client) return;
    isLoading.value = true;
    try {
      const data = await $fetch<CartItem[]>(`${apiBase}/api/cart`, {
        credentials: "include",
      });
      items.value = data;
    } catch {
    } finally {
      isLoading.value = false;
    }
  }

  async function addItem(product: Product, size: string, quantity = 1) {
    const snapshot = cloneSnapshot();

    const existing = items.value.find((i) => i.product.sku === product.sku && i.size === size);
    if (existing) {
      existing.quantity = Math.min(existing.quantity + quantity, product.stock);
    } else {
      items.value.push({
        product,
        size,
        quantity: Math.min(quantity, product.stock),
      });
    }

    try {
      await $fetch(`${apiBase}/api/cart/items`, {
        method: "POST",
        credentials: "include",
        body: { sku: product.sku, quantity },
      });
    } catch {
      items.value = snapshot;
      useToast().add({
        title: "Błąd zapisu koszyka",
        description: "Cofnięto zmianę (rollback). Sprawdź połączenie z ACME.Core.",
        color: "error",
      });
    }
  }

  async function updateQuantity(sku: string, size: string, quantity: number) {
    if (quantity <= 0) {
      await removeItem(sku, size);
      return;
    }

    const item = items.value.find((i) => i.product.sku === sku && i.size === size);
    if (!item) return;

    const snapshot = cloneSnapshot();
    const clamped = Math.min(quantity, item.product.stock);
    item.quantity = clamped;

    try {
      await $fetch(`${apiBase}/api/cart/items/${encodeURIComponent(sku)}`, {
        method: "PUT",
        credentials: "include",
        body: { quantity: clamped },
      });
    } catch {
      items.value = snapshot;
    }
  }

  async function removeItem(sku: string, size: string) {
    const snapshot = cloneSnapshot();
    items.value = items.value.filter((i) => !(i.product.sku === sku && i.size === size));

    try {
      await $fetch(`${apiBase}/api/cart/items/${encodeURIComponent(sku)}`, {
        method: "DELETE",
        credentials: "include",
      });
    } catch {
      items.value = snapshot;
    }
  }

  async function clear() {
    const snapshot = cloneSnapshot();
    items.value = [];

    try {
      await $fetch(`${apiBase}/api/cart`, {
        method: "DELETE",
        credentials: "include",
      });
    } catch {
      items.value = snapshot;
    }
  }

  return {
    items,
    isOpen,
    isLoading,
    totalCount,
    totalPrice,
    load,
    addItem,
    updateQuantity,
    removeItem,
    clear,
  };
});
