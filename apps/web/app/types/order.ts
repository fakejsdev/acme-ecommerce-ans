export type OrderStatus =
  | "Oczekuje_na_platnosc"
  | "Oplacone"
  | "W_realizacji"
  | "Wyslane"
  | "Dostarczone"
  | "Anulowane"
  | "Zwrocone";

export type RmaStatus = "Zgloszony" | "W_weryfikacji" | "Zaakceptowany" | "Odrzucony";

export interface OrderRma {
  status: RmaStatus;
  reason: string;
}

export interface OrderItem {
  sku: string;
  name: string;
  size: string;
  quantity: number;
  unitPrice: number;
  imageUrl: string;
}

export interface Order {
  id: number;
  orderNumber: string;
  createdAt: string;
  status: OrderStatus;
  total: number;
  courier: string;
  trackingNumber?: string | null;
  street: string;
  postalCode: string;
  city: string;
  items: OrderItem[];
  rma?: OrderRma | null;
}

export interface CreateOrderPayload {
  email: string;
  street: string;
  postalCode: string;
  city: string;
  shippingMethod: string;
  paymentMethod: string;
}
