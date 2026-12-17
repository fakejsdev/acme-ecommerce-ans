import type { CartItem } from "~/types/cart";
import type { Product } from "~/types/product";

const STORAGE_KEY = "21947_ANS_CART";

export const useCartStore = defineStore("cart", () => {
  const items = ref<CartItem[]>([]);
  const isOpen = ref(false);

  const totalCount = computed(() => items.value.reduce((sum, item) => sum + item.quantity, 0));

  const totalPrice = computed(() =>
    items.value.reduce((sum, item) => sum + item.product.price * item.quantity, 0),
  );

  function save() {
    if (!import.meta.client) return;
    localStorage.setItem(STORAGE_KEY, JSON.stringify(items.value));
  }

  function load() {
    if (!import.meta.client) return;
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return;
    try {
      items.value = JSON.parse(raw) as CartItem[];
    } catch {
      items.value = [];
    }
  }

  function addItem(product: Product, size: string, quantity = 1) {
    const consoleStore = useConsoleStore();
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

    save();
    consoleStore.log("REDIS", `HSET cart:${STORAGE_KEY} ${product.sku}:${size} +${quantity}`, {
      detail: `TTL 7d • razem w koszyku: ${totalCount.value} szt. (${totalPrice.value.toFixed(2)} zł)`,
    });
  }

  function updateQuantity(sku: string, size: string, quantity: number) {
    if (quantity <= 0) {
      removeItem(sku, size);
      return;
    }

    const item = items.value.find((i) => i.product.sku === sku && i.size === size);
    if (!item) return;

    item.quantity = Math.min(quantity, item.product.stock);
    save();
    useConsoleStore().log("REDIS", `HSET cart:${STORAGE_KEY} ${sku}:${size} = ${item.quantity}`);
  }

  function removeItem(sku: string, size: string) {
    items.value = items.value.filter((i) => !(i.product.sku === sku && i.size === size));
    save();
    useConsoleStore().log("REDIS", `HDEL cart:${STORAGE_KEY} ${sku}:${size}`, { level: "warn" });
  }

  function clear() {
    items.value = [];
    save();
    useConsoleStore().log("REDIS", `DEL cart:${STORAGE_KEY}`, { level: "warn" });
  }

  return {
    items,
    isOpen,
    totalCount,
    totalPrice,
    load,
    addItem,
    updateQuantity,
    removeItem,
    clear,
  };
});
