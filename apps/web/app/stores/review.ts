import type { ProductReview } from "~/types/review";

const STORAGE_KEY = "21947_ANS_REVIEWS";

const SEED_REVIEWS: ProductReview[] = [
  {
    id: 1,
    productId: 1,
    authorName: "Michał W.",
    authorEmail: "michal@example.com",
    rating: 5,
    content: "Gramatura 480 gsm robi robotę — gruba, mięsista i świetnie trzyma fason po praniu.",
    createdAt: "2026-12-08T14:20:00.000Z",
  },
  {
    id: 2,
    productId: 1,
    authorName: "Karolina K.",
    authorEmail: "karolina@example.com",
    rating: 4,
    content: "Super krój boxy, bardzo wygodna. Warto brać swój standardowy rozmiar.",
    createdAt: "2026-12-11T09:45:00.000Z",
  },
  {
    id: 3,
    productId: 6,
    authorName: "Tomasz N.",
    authorEmail: "tomasz@example.com",
    rating: 5,
    content:
      "Najlepszy biały basic jaki miałem, nic nie prześwituje i kołnierzyk się nie rozciąga.",
    createdAt: "2026-12-10T18:10:00.000Z",
  },
  {
    id: 4,
    productId: 11,
    authorName: "Piotr Z.",
    authorEmail: "piotr@example.com",
    rating: 5,
    content: "Porządny surowy denim, nogawka układa się idealnie na sneakersach.",
    createdAt: "2026-12-12T16:30:00.000Z",
  },
  {
    id: 5,
    productId: 21,
    authorName: "Aleksandra M.",
    authorEmail: "ola@example.com",
    rating: 5,
    content: "Mega wygodne od pierwszego założenia, zamsz bardzo dobrej jakości.",
    createdAt: "2026-12-14T11:15:00.000Z",
  },
];

export const useReviewStore = defineStore("review", () => {
  const customReviews = ref<ProductReview[]>([]);

  const allReviews = computed(() => [...customReviews.value, ...SEED_REVIEWS]);

  function save() {
    if (!import.meta.client) return;
    localStorage.setItem(STORAGE_KEY, JSON.stringify(customReviews.value));
  }

  function load() {
    if (!import.meta.client) return;
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return;
    try {
      customReviews.value = JSON.parse(raw) as ProductReview[];
    } catch {
      customReviews.value = [];
    }
  }

  function getByProductId(productId: number) {
    return allReviews.value.filter((r) => r.productId === productId);
  }

  function getAverageRating(productId: number) {
    const list = getByProductId(productId);
    if (list.length === 0) return null;
    const sum = list.reduce((acc, r) => acc + r.rating, 0);
    return Number((sum / list.length).toFixed(1));
  }

  function addReview(payload: {
    productId: number;
    authorName: string;
    authorEmail: string;
    rating: number;
    content: string;
  }) {
    const review: ProductReview = {
      id: Date.now(),
      productId: payload.productId,
      authorName: payload.authorName,
      authorEmail: payload.authorEmail,
      rating: Math.min(5, Math.max(1, payload.rating)),
      content: payload.content.trim(),
      createdAt: new Date().toISOString(),
    };

    customReviews.value.unshift(review);
    save();

    useConsoleStore().log(
      "SQL",
      `INSERT INTO Opinia (Produkt_id=${review.productId}, ocena=${review.rating})`,
      {
        level: "success",
        detail: `Autor: ${review.authorEmail} • CHECK (ocena BETWEEN 1 AND 5) OK`,
      },
    );

    return review;
  }

  return {
    allReviews,
    load,
    getByProductId,
    getAverageRating,
    addReview,
  };
});
