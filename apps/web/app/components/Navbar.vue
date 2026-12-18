<script setup lang="ts">
import type { DropdownMenuItem, NavigationMenuItem } from "@nuxt/ui";

const cart = useCartStore();
const auth = useAuthStore();
const toast = useToast();

const userMenuItems = computed<DropdownMenuItem[][]>(() => [
  [
    {
      label: auth.user?.email ?? "",
      slot: "account",
      disabled: true,
    },
  ],
  [
    {
      label: "Moje zamówienia",
      icon: "i-lucide-receipt",
      to: "/orders",
    },
  ],
  [
    {
      label: "Wyloguj się",
      icon: "i-lucide-log-out",
      color: "error",
      onSelect: async () => {
        await auth.logout();
        toast.add({
          title: "Wylogowano",
          icon: "i-lucide-log-out",
          color: "neutral",
        });
      },
    },
  ],
]);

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
  {
    label: "Dokumentacja",
    icon: "i-lucide-book-open",
    to: "/docs",
  },
];
</script>

<template>
  <UContainer class="h-16 flex items-center justify-between gap-6">
    <NuxtLink to="/" class="text-xl font-bold tracking-tight text-nowrap"> ACME INC.</NuxtLink>
    <UNavigationMenu :items="items" />
    <div class="flex items-center gap-2">
      <UDropdownMenu v-if="auth.isAuthenticated" :items="userMenuItems">
        <UButton
          variant="ghost"
          color="neutral"
          icon="i-lucide-user"
          trailing-icon="i-lucide-chevron-down"
          :label="auth.user?.firstName"
        />
      </UDropdownMenu>

      <UButton
        v-else
        to="/login"
        variant="ghost"
        color="neutral"
        icon="i-lucide-user"
        label="Zaloguj"
      />

      <UButton
        to="/checkout"
        icon="i-lucide-shopping-cart"
        :label="`Koszyk (${cart.totalCount})`"
      />
    </div>
  </UContainer>
</template>
