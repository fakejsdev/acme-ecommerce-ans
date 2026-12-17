<script setup lang="ts">
const auth = useAuthStore();
const toast = useToast();

const form = reactive({
  firstName: "",
  lastName: "",
  email: "",
  password: "",
  confirmPassword: "",
});

const error = ref<string | null>(null);
const isSubmitting = ref(false);

async function handleSubmit() {
  error.value = null;

  if (!form.firstName.trim() || !form.lastName.trim() || !form.email.trim() || !form.password) {
    error.value = "Uzupełnij wszystkie wymagane pola.";
    return;
  }

  if (form.password.length < 6) {
    error.value = "Hasło musi mieć co najmniej 6 znaków.";
    return;
  }

  if (form.password !== form.confirmPassword) {
    error.value = "Hasła nie są identyczne.";
    return;
  }

  isSubmitting.value = true;
  await new Promise((resolve) => setTimeout(resolve, 250));

  const res = auth.register({
    firstName: form.firstName,
    lastName: form.lastName,
    email: form.email,
    password: form.password,
  });

  isSubmitting.value = false;

  if (!res.ok) {
    error.value = res.error;
    return;
  }

  toast.add({
    title: "Konto utworzone",
    description: `Witaj w ACME INC., ${res.user.firstName}!`,
    icon: "i-lucide-user-check",
    color: "success",
  });

  await navigateTo("/");
}
</script>

<template>
  <div class="my-auto mx-auto w-full max-w-md py-8">
    <UCard :ui="{ body: 'p-6 sm:p-8 space-y-6' }">
      <div class="space-y-1 text-center">
        <h1 class="text-2xl font-bold tracking-tight">Utwórz konto</h1>
        <p class="text-sm text-muted">Zapisuj ulubione produkty i śledź swoje zamówienia.</p>
      </div>

      <form class="space-y-4" @submit.prevent="handleSubmit">
        <div class="grid grid-cols-2 gap-3">
          <UFormField label="Imię" required>
            <UInput v-model="form.firstName" placeholder="Jan" class="w-full" />
          </UFormField>

          <UFormField label="Nazwisko" required>
            <UInput v-model="form.lastName" placeholder="Kowalski" class="w-full" />
          </UFormField>
        </div>

        <UFormField label="Email" required>
          <UInput
            v-model="form.email"
            type="email"
            icon="i-lucide-mail"
            placeholder="jan@example.com"
            class="w-full"
          />
        </UFormField>

        <UFormField label="Hasło" required>
          <UInput
            v-model="form.password"
            type="password"
            icon="i-lucide-lock"
            placeholder="Min. 6 znaków"
            class="w-full"
          />
        </UFormField>

        <UFormField label="Powtórz hasło" required>
          <UInput
            v-model="form.confirmPassword"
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
          label="Zarejestruj się"
          icon="i-lucide-user-plus"
          :loading="isSubmitting"
        />
      </form>

      <p class="text-center text-sm text-muted">
        Masz już konto?
        <NuxtLink to="/login" class="font-medium text-default underline hover:no-underline">
          Zaloguj się
        </NuxtLink>
      </p>
    </UCard>
  </div>
</template>
