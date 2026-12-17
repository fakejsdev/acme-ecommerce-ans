import type { CartItem } from "~/types/cart";
import type { Order, OrderAddress, OrderStatus } from "~/types/order";

const STORAGE_KEY = "21947_ANS_ORDERS";

export interface CreateOrderPayload {
  items: CartItem[];
  address: OrderAddress;
  shippingLabel: string;
  shippingCost: number;
  paymentLabel: string;
}

export const useOrderStore = defineStore("order", () => {
  const orders = ref<Order[]>([]);

  function save() {
    if (!import.meta.client) return;
    localStorage.setItem(STORAGE_KEY, JSON.stringify(orders.value));
  }

  function load() {
    if (!import.meta.client) return;
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return;
    try {
      orders.value = JSON.parse(raw) as Order[];
    } catch {
      orders.value = [];
    }
  }

  function createOrder(payload: CreateOrderPayload): Order {
    const randomSuffix = Math.floor(1000 + Math.random() * 9000);
    const subtotal = payload.items.reduce(
      (sum, item) => sum + item.product.price * item.quantity,
      0,
    );

    const order: Order = {
      orderNumber: `ACME-${new Date().getFullYear()}-${randomSuffix}`,
      createdAt: new Date().toISOString(),
      status: "pending_payment",
      items: payload.items.map((item) => ({
        sku: item.product.sku,
        name: item.product.name,
        size: item.size,
        quantity: item.quantity,
        unitPrice: item.product.price,
        imageUrl: item.product.imageUrl,
      })),
      address: { ...payload.address },
      shippingLabel: payload.shippingLabel,
      shippingCost: payload.shippingCost,
      paymentLabel: payload.paymentLabel,
      subtotal,
      total: subtotal + payload.shippingCost,
    };

    orders.value.unshift(order);
    save();
    return order;
  }

  function updateStatus(orderNumber: string, status: OrderStatus) {
    const order = orders.value.find((o) => o.orderNumber === orderNumber);
    if (!order) return;
    order.status = status;
    save();
  }

  function getByNumber(orderNumber: string) {
    return orders.value.find((o) => o.orderNumber === orderNumber);
  }

  function clear() {
    orders.value = [];
    save();
  }

  return {
    orders,
    load,
    createOrder,
    updateStatus,
    getByNumber,
    clear,
  };
});
