import type { AuthUser, RegisterPayload, UserRole } from "~/types/auth";

const SESSION_STORAGE_KEY = "21947_ANS_AUTH";
const USERS_STORAGE_KEY = "21947_ANS_USERS";

interface StoredUser extends AuthUser {
  password: string;
}

const DEMO_USERS: StoredUser[] = [
  {
    id: 1,
    email: "klient@acme.test",
    firstName: "Jan",
    lastName: "Kowalski",
    role: "Klient",
    password: "password123",
  },
  {
    id: 2,
    email: "admin@acme.test",
    firstName: "Anna",
    lastName: "Nowak",
    role: "Admin",
    password: "password123",
  },
];

export const useAuthStore = defineStore("auth", () => {
  const user = ref<AuthUser | null>(null);

  const isAuthenticated = computed(() => user.value !== null);
  const isAdmin = computed(() => user.value?.role === "Admin");
  const fullName = computed(() =>
    user.value ? `${user.value.firstName} ${user.value.lastName}` : "",
  );

  function getStoredUsers(): StoredUser[] {
    if (!import.meta.client) return DEMO_USERS;
    const raw = localStorage.getItem(USERS_STORAGE_KEY);
    if (!raw) return DEMO_USERS;
    try {
      const parsed = JSON.parse(raw) as StoredUser[];
      return [...DEMO_USERS, ...parsed];
    } catch {
      return DEMO_USERS;
    }
  }

  function saveCustomUser(newUser: StoredUser) {
    if (!import.meta.client) return;
    const raw = localStorage.getItem(USERS_STORAGE_KEY);
    const existing: StoredUser[] = raw ? (JSON.parse(raw) as StoredUser[]) : [];
    existing.push(newUser);
    localStorage.setItem(USERS_STORAGE_KEY, JSON.stringify(existing));
  }

  function saveSession(authUser: AuthUser | null) {
    if (!import.meta.client) return;
    if (authUser) {
      localStorage.setItem(SESSION_STORAGE_KEY, JSON.stringify(authUser));
    } else {
      localStorage.removeItem(SESSION_STORAGE_KEY);
    }
  }

  function load() {
    if (!import.meta.client) return;
    const raw = localStorage.getItem(SESSION_STORAGE_KEY);
    if (!raw) return;
    try {
      user.value = JSON.parse(raw) as AuthUser;
    } catch {
      user.value = null;
    }
  }

  function login(
    email: string,
    password: string,
  ): { ok: true; user: AuthUser } | { ok: false; error: string } {
    const consoleStore = useConsoleStore();
    const normalizedEmail = email.trim().toLowerCase();
    const found = getStoredUsers().find((u) => u.email.toLowerCase() === normalizedEmail);

    if (!found || found.password !== password) {
      consoleStore.log("CORE", `POST /api/auth/login (${normalizedEmail}) → 401 Unauthorized`, {
        level: "error",
      });
      return { ok: false, error: "Nieprawidłowy email lub hasło." };
    }

    const { password: _, ...safeUser } = found;
    user.value = safeUser;
    saveSession(safeUser);

    consoleStore.log("SQL", `SELECT Uzytkownik + Rola WHERE email = '${safeUser.email}'`, {
      level: "success",
      detail: `Rola: ${safeUser.role} (id=${safeUser.id})`,
    });
    consoleStore.log("REDIS", `SET session:ssid → user:${safeUser.id} (EX 86400)`, {
      detail: `Merge koszyka gościa → cart:user:${safeUser.id}`,
    });

    return { ok: true, user: safeUser };
  }

  function register(
    payload: RegisterPayload,
  ): { ok: true; user: AuthUser } | { ok: false; error: string } {
    const consoleStore = useConsoleStore();
    const normalizedEmail = payload.email.trim().toLowerCase();
    const exists = getStoredUsers().some((u) => u.email.toLowerCase() === normalizedEmail);

    if (exists) {
      consoleStore.log("SQL", `INSERT Uzytkownik (${normalizedEmail}) → UNIQUE constraint failed`, {
        level: "error",
      });
      return { ok: false, error: "Konto z tym adresem email już istnieje." };
    }

    const newStored: StoredUser = {
      id: Date.now(),
      email: normalizedEmail,
      firstName: payload.firstName.trim(),
      lastName: payload.lastName.trim(),
      role: "Klient",
      password: payload.password,
    };

    saveCustomUser(newStored);

    const { password: _, ...safeUser } = newStored;
    user.value = safeUser;
    saveSession(safeUser);

    consoleStore.log("SQL", `INSERT INTO Uzytkownik (email='${safeUser.email}', Rola='Klient')`, {
      level: "success",
      detail: "Hasło zahashowane (PBKDF2 / BCrypt)",
    });
    consoleStore.log("REDIS", `SET session:ssid → user:${safeUser.id} (EX 86400)`);

    return { ok: true, user: safeUser };
  }

  function loginAsDemo(role: UserRole) {
    const demo = DEMO_USERS.find((u) => u.role === role) ?? DEMO_USERS[0];
    if (!demo) return { ok: false as const, error: "Brak konta demo." };
    return login(demo.email, demo.password);
  }

  function logout() {
    const consoleStore = useConsoleStore();
    const prevEmail = user.value?.email;
    user.value = null;
    saveSession(null);

    if (prevEmail) {
      consoleStore.log("REDIS", `DEL session:ssid (${prevEmail})`, { level: "warn" });
    }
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
