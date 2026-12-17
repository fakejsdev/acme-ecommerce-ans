<script setup lang="ts">
import type { UserRole } from "~/types/auth";

const auth = useAuthStore();
const toast = useToast();

const form = reactive({
  email: "",
  password: "",
});

const error = ref<string | null>(null);
const isSubmitting = ref(false);

async function handleSubmit() {
  error.value = null;

  if (!form.email.trim() || !form.password) {
    error.value = "Podaj adres email i hasło.";
    return;
  }

  isSubmitting.value = true;
  await new Promise((resolve) => setTimeout(resolve, 250));

  const res = auth.login(form.email, form.password);
  isSubmitting.value = false;

  if (!res.ok) {
    error.value = res.error;
    return;
  }

  toast.add({
    title: `Witaj, ${res.user.firstName}!`,
    description: `Zalogowano jako ${res.user.role}.`,
    icon: "i-lucide-log-in",
    color: "success",
  });

  await navigateTo("/");
}

async function handleDemoLogin(role: UserRole) {
  const res = auth.loginAsDemo(role);
  if (!res.ok) return;

  toast.add({
    title: `Zalogowano (Demo ${role})`,
    description: res.user.email,
    icon: "i-lucide-sparkles",
    color: "success",
  });

  await navigateTo("/");
}
</script>

<template>
  <div class="my-auto mx-auto w-full max-w-md py-8">
    <UCard :ui="{ body: 'p-6 sm:p-8 space-y-6' }">
      <div class="space-y-1 text-center">
        <h1 class="text-2xl font-bold tracking-tight">Zaloguj się</h1>
        <p class="text-sm text-muted">
          Uzyskaj dostęp do zamówień, wishlisty i zapisanego koszyka.
        </p>
      </div>

      <form class="space-y-4" @submit.prevent="handleSubmit">
        <UFormField label="Email" required>
          <UInput
            v-model="form.email"
            type="email"
            icon="i-lucide-mail"
            placeholder="klient@acme.test"
            class="w-full"
          />
        </UFormField>

        <UFormField label="Hasło" required>
          <UInput
            v-model="form.password"
            type="password"
            icon="i-lucide-lock"
            placeholder="••••••••"
            class="w-full"
          />
        </UFormField>

        <UAlert
          v-if="error"
          color="error"
          variant="subtle"
          icon="i-lucide-alert-circle"
          :title="error"
        />

        <UButton
          type="submit"
          size="lg"
          block
          label="Zaloguj się"
          icon="i-lucide-log-in"
          :loading="isSubmitting"
        />
      </form>

      <div class="space-y-2.5 border-t border-default pt-5">
        <p class="text-center text-xs text-muted">Szybkie logowanie demo (hasło: password123)</p>
        <div class="grid grid-cols-2 gap-2">
          <UButton
            size="sm"
            variant="subtle"
            color="neutral"
            block
            icon="i-lucide-user"
            label="Demo Klient"
            @click="handleDemoLogin('Klient')"
          />
          <UButton
            size="sm"
            variant="subtle"
            color="neutral"
            block
            icon="i-lucide-shield"
            label="Demo Admin"
            @click="handleDemoLogin('Admin')"
          />
        </div>
      </div>

      <p class="text-center text-sm text-muted">
        Nie masz jeszcze konta?
        <NuxtLink to="/register" class="font-medium text-default underline hover:no-underline">
          Zarejestruj się
        </NuxtLink>
      </p>
    </UCard>
  </div>
</template>
