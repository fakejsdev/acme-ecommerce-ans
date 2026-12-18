export type ProductCategory = "bluzy" | "t-shirty" | "spodnie" | "kurtki" | "buty" | "akcesoria";

export interface Product {
  id: number;
  sku: string;
  slug: string;
  name: string;
  description: string;
  category: ProductCategory;
  price: number;
  oldPrice?: number;
  color: string;
  size: string;
  stock: number;
  featured?: boolean;
  imageUrl: string;
  variants?: ProductVariant[];
}

export interface ProductVariant {
  sku: string;
  size: string;
  color: string;
  price: number;
  stock: number;
}
