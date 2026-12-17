<script setup lang="ts">
import type { NavigationMenuItem } from "@nuxt/ui";

const cart = useCartStore();

const items: NavigationMenuItem[] = [
  {
    label: "Kolekcja",
    icon: "i-lucide-shirt",
    to: "/products",
    children: [
      {
        label: "Bluzy",
        description: "Hoodie, crewnecki i modele oversize",
        icon: "i-lucide-layers",
        to: "/products?category=bluzy",
      },
      {
        label: "T-shirty",
        description: "Bawełniane basic i koszulki z nadrukiem",
        icon: "i-lucide-shirt",
        to: "/products?category=t-shirty",
      },
      {
        label: "Spodnie",
        description: "Jeansy, joggery i spodnie cargo",
        icon: "i-lucide-tag",
        to: "/products?category=spodnie",
      },
      {
        label: "Kurtki",
        description: "Przejściowe, zimowe i bezrękawniki",
        icon: "i-lucide-wind",
        to: "/products?category=kurtki",
      },
      {
        label: "Buty",
        description: "Sneakersy i obuwie na co dzień",
        icon: "i-lucide-footprints",
        to: "/products?category=buty",
      },
      {
        label: "Akcesoria",
        description: "Czapki, torby, paski i skarpetki",
        icon: "i-lucide-watch",
        to: "/products?category=akcesoria",
      },
    ],
  },
  {
    label: "Promocje",
    icon: "i-lucide-percent",
    to: "/products?promo=true",
  },
  {
    label: "Zamówienia",
    icon: "i-lucide-receipt",
    to: "/orders",
  },
];
</script>

<template>
  <UContainer class="h-16 flex items-center justify-between gap-6">
    <NuxtLink to="/" class="text-xl font-bold tracking-tight text-nowrap"> ACME INC.</NuxtLink>
    <UNavigationMenu :items="items" />
    <UButton to="/checkout" icon="i-lucide-shopping-cart" :label="`Koszyk (${cart.totalCount})`" />
  </UContainer>
</template>
