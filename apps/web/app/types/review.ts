export interface ProductReview {
  id: number;
  productId: number;
  authorName: string;
  authorEmail: string;
  rating: number;
  content: string;
  createdAt: string;
}
