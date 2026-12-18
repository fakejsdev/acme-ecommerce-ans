import type { AuthUser, RegisterPayload, UserRole } from "~/types/auth";

export const useAuthStore = defineStore("auth", () => {
  const config = useRuntimeConfig();
  const apiBase = config.public.apiBase;

  const user = ref<AuthUser | null>(null);

  const isAuthenticated = computed(() => user.value !== null);
  const isAdmin = computed(() => user.value?.role === "Admin");
  const fullName = computed(() =>
    user.value ? `${user.value.firstName} ${user.value.lastName}` : "",
  );

  async function load() {
    if (!import.meta.client) return;
    try {
      user.value = await $fetch<AuthUser>(`${apiBase}/api/auth/me`, {
        credentials: "include",
      });
    } catch {
      user.value = null;
    }
  }

  async function login(
    email: string,
    password: string,
  ): Promise<{ ok: true; user: AuthUser } | { ok: false; error: string }> {
    try {
      const loggedIn = await $fetch<AuthUser>(`${apiBase}/api/auth/login`, {
        method: "POST",
        credentials: "include",
        body: { email, password },
      });
      user.value = loggedIn;
      await Promise.all([useCartStore().load(), useOrderStore().load()]);
      return { ok: true, user: loggedIn };
    } catch (err: unknown) {
      const msg =
        (err as { data?: { message?: string } })?.data?.message ?? "Nieprawidłowy email lub hasło.";
      return { ok: false, error: msg };
    }
  }

  async function register(
    payload: RegisterPayload,
  ): Promise<{ ok: true; user: AuthUser } | { ok: false; error: string }> {
    try {
      const created = await $fetch<AuthUser>(`${apiBase}/api/auth/register`, {
        method: "POST",
        credentials: "include",
        body: payload,
      });
      user.value = created;
      await Promise.all([useCartStore().load(), useOrderStore().load()]);
      return { ok: true, user: created };
    } catch (err: unknown) {
      const msg =
        (err as { data?: { message?: string } })?.data?.message ?? "Nie udało się utworzyć konta.";
      return { ok: false, error: msg };
    }
  }

  async function loginAsDemo(role: UserRole) {
    const email = role === "Admin" ? "admin@acme.test" : "klient@acme.test";
    return await login(email, "password123");
  }

  async function logout() {
    try {
      await $fetch(`${apiBase}/api/auth/logout`, {
        method: "POST",
        credentials: "include",
      });
    } catch {}
    user.value = null;
    await Promise.all([useCartStore().load(), useOrderStore().load()]);
  }

  return {
    user,
    isAuthenticated,
    isAdmin,
    fullName,
    load,
    login,
    register,
    loginAsDemo,
    logout,
  };
});
