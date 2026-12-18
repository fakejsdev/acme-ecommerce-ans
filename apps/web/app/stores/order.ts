import type { CreateOrderPayload, Order, OrderRma } from "~/types/order";

export const useOrderStore = defineStore("order", () => {
  const config = useRuntimeConfig();
  const apiBase = config.public.apiBase;

  const orders = ref<Order[]>([]);
  const isLoading = ref(false);

  async function load() {
    if (!import.meta.client) return;
    isLoading.value = true;
    try {
      orders.value = await $fetch<Order[]>(`${apiBase}/api/orders`, {
        credentials: "include",
      });
    } catch {
      orders.value = [];
    } finally {
      isLoading.value = false;
    }
  }

  async function createOrder(payload: CreateOrderPayload): Promise<Order> {
    const created = await $fetch<Order>(`${apiBase}/api/orders`, {
      method: "POST",
      credentials: "include",
      body: payload,
    });
    orders.value.unshift(created);
    await useCartStore().load();
    return created;
  }

  async function payOrder(id: number) {
    await $fetch(`${apiBase}/api/orders/${id}/pay`, {
      method: "POST",
      credentials: "include",
    });
    const order = orders.value.find((o) => o.id === id);
    if (order) order.status = "Oplacone";
    setTimeout(() => {
      load();
    }, 2500);
  }

  async function cancelOrder(id: number) {
    await $fetch(`${apiBase}/api/orders/${id}/cancel`, {
      method: "POST",
      credentials: "include",
    });
    const order = orders.value.find((o) => o.id === id);
    if (order) order.status = "Anulowane";
    setTimeout(() => {
      load();
    }, 2500);
  }

  async function timeoutOrder(id: number) {
    await $fetch(`${apiBase}/api/orders/${id}/timeout`, {
      method: "POST",
      credentials: "include",
    });
    const order = orders.value.find((o) => o.id === id);
    if (order) order.status = "Anulowane";
    setTimeout(() => {
      load();
    }, 2500);
  }

  async function requestReturn(id: number, reason: string) {
    const rma = await $fetch<OrderRma>(`${apiBase}/api/orders/${id}/rma`, {
      method: "POST",
      credentials: "include",
      body: { reason },
    });
    const order = orders.value.find((o) => o.id === id);
    if (order) order.rma = rma;
  }

  async function approveReturn(id: number) {
    const rma = await $fetch<OrderRma>(`${apiBase}/api/orders/${id}/rma/approve`, {
      method: "POST",
      credentials: "include",
    });
    const order = orders.value.find((o) => o.id === id);
    if (order) {
      order.rma = rma;
      order.status = "Zwrocone";
    }
  }

  return {
    orders,
    isLoading,
    load,
    createOrder,
    payOrder,
    cancelOrder,
    timeoutOrder,
    requestReturn,
    approveReturn,
  };
});
