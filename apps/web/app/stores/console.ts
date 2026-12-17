export type ConsoleSource =
  "CORE" | "SQL" | "REDIS" | "OUTBOX" | "SAGA" | "WORKER" | "PAYU" | "SES" | "HTTP";

export type ConsoleLevel = "info" | "success" | "warn" | "error";

export interface ConsoleEntry {
  id: number;
  timestamp: string;
  source: ConsoleSource;
  level: ConsoleLevel;
  message: string;
  detail?: string;
}

const MAX_ENTRIES = 200;

function formatTimestamp() {
  const now = new Date();
  const hh = String(now.getHours()).padStart(2, "0");
  const mm = String(now.getMinutes()).padStart(2, "0");
  const ss = String(now.getSeconds()).padStart(2, "0");
  const ms = String(now.getMilliseconds()).padStart(3, "0");
  return `${hh}:${mm}:${ss}.${ms}`;
}

export const useConsoleStore = defineStore("console", () => {
  let nextId = 1;

  const entries = ref<ConsoleEntry[]>([]);
  const isOpen = ref(false);
  const isExpanded = ref(false);

  function log(
    source: ConsoleSource,
    message: string,
    options?: { level?: ConsoleLevel; detail?: string },
  ) {
    entries.value.push({
      id: nextId++,
      timestamp: formatTimestamp(),
      source,
      level: options?.level ?? "info",
      message,
      detail: options?.detail,
    });

    if (entries.value.length > MAX_ENTRIES) {
      entries.value.splice(0, entries.value.length - MAX_ENTRIES);
    }
  }

  function clear() {
    entries.value = [];
  }

  function toggleOpen() {
    isOpen.value = !isOpen.value;
  }

  function toggleExpanded() {
    isExpanded.value = !isExpanded.value;
  }

  return {
    entries,
    isOpen,
    isExpanded,
    log,
    clear,
    toggleOpen,
    toggleExpanded,
  };
});
