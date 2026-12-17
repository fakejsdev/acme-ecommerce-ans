export type OrderStatus = "pending_payment" | "paid" | "processing" | "shipped" | "cancelled";

export interface OrderItem {
  sku: string;
  name: string;
  size: string;
  quantity: number;
  unitPrice: number;
  imageUrl: string;
}

export interface OrderAddress {
  firstName: string;
  lastName: string;
  email: string;
  phone: string;
  street: string;
  postalCode: string;
  city: string;
}

export interface Order {
  orderNumber: string;
  createdAt: string;
  status: OrderStatus;
  items: OrderItem[];
  address: OrderAddress;
  shippingLabel: string;
  shippingCost: number;
  paymentLabel: string;
  subtotal: number;
  total: number;
}
