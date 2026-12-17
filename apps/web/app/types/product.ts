// needed for dotnet & mockups, (swagger/openapi  hehexd)
// todo: wciagnac te typy do c# core
export type ProductCategory = 'bluzy' | 't-shirty' | 'spodnie' | 'kurtki' | 'buty' | 'akcesoria';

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
  sizes: string[];
  stock: number;
  featured?: boolean;
  imageUrl: string;
}
