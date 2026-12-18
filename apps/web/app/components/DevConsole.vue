<script setup lang="ts">
import type { ConsoleLevel, ConsoleSource } from "~/stores/console";

const consoleStore = useConsoleStore();
const config = useRuntimeConfig();
const scrollContainerRef = ref<HTMLElement | null>(null);
const selectedSource = ref<ConsoleSource | "ALL">("ALL");
const isConnected = ref(false);

let eventSource: EventSource | null = null;

onMounted(() => {
  eventSource = new EventSource(`${config.public.apiBase}/api/trace/stream`);

  eventSource.onopen = () => {
    isConnected.value = true;
  };

  eventSource.onerror = () => {
    isConnected.value = false;
  };

  eventSource.onmessage = (event) => {
    try {
      const data = JSON.parse(event.data) as {
        source: ConsoleSource;
        message: string;
        level?: ConsoleLevel;
        detail?: string;
      };
      consoleStore.log(data.source, data.message, {
        level: data.level,
        detail: data.detail,
      });
    } catch {}
  };
});

onBeforeUnmount(() => {
  eventSource?.close();
});

const filterSources: (ConsoleSource | "ALL")[] = [
  "ALL",
  "CORE",
  "SQL",
  "REDIS",
  "OUTBOX",
  "SAGA",
  "WORKER",
  "PAYU",
  "SES",
];

const sourceBadgeClass: Record<ConsoleSource, string> = {
  CORE: "bg-blue-500/20 text-blue-300 border-blue-500/30",
  SQL: "bg-cyan-500/20 text-cyan-300 border-cyan-500/30",
  REDIS: "bg-rose-500/20 text-rose-300 border-rose-500/30",
  OUTBOX: "bg-amber-500/20 text-amber-300 border-amber-500/30",
  SAGA: "bg-violet-500/20 text-violet-300 border-violet-500/30",
  WORKER: "bg-emerald-500/20 text-emerald-300 border-emerald-500/30",
  PAYU: "bg-sky-500/20 text-sky-300 border-sky-500/30",
  SES: "bg-pink-500/20 text-pink-300 border-pink-500/30",
  HTTP: "bg-zinc-500/20 text-zinc-300 border-zinc-500/30",
};

const levelTextClass: Record<ConsoleLevel, string> = {
  info: "text-zinc-200",
  success: "text-emerald-300",
  warn: "text-amber-300",
  error: "text-rose-400",
};

const filteredEntries = computed(() => {
  if (selectedSource.value === "ALL") return consoleStore.entries;
  return consoleStore.entries.filter((e) => e.source === selectedSource.value);
});

watch(
  () => [filteredEntries.value.length, consoleStore.isOpen],
  async () => {
    if (!consoleStore.isOpen) return;
    await nextTick();
    if (scrollContainerRef.value) {
      scrollContainerRef.value.scrollTop = scrollContainerRef.value.scrollHeight;
    }
  },
);
</script>

<template>
  <div class="fixed bottom-4 left-4 z-50">
    <button
      v-if="!consoleStore.isOpen"
      type="button"
      class="flex cursor-pointer items-center gap-2.5 rounded-full border border-zinc-800 bg-zinc-950 px-4 py-2 font-mono text-xs text-zinc-100 shadow-lg transition hover:border-zinc-700 hover:bg-zinc-900"
      @click="consoleStore.toggleOpen()"
    >
      <span class="relative flex h-2 w-2">
        <span
          v-if="isConnected"
          class="absolute inline-flex h-full w-full animate-ping rounded-full bg-emerald-400 opacity-75"
        />
        <span
          class="relative inline-flex h-2 w-2 rounded-full"
          :class="isConnected ? 'bg-emerald-500' : 'bg-amber-500'"
        />
      </span>
      <span>ACME Trace</span>
      <span class="rounded-full bg-zinc-800 px-1.5 py-0.5 text-[10px] text-zinc-300">
        {{ consoleStore.entries.length }}
      </span>
    </button>

    <div
      v-else
      class="flex flex-col overflow-hidden rounded-xl border border-zinc-800 bg-zinc-950 text-zinc-100 shadow-2xl transition-all"
      :class="consoleStore.isExpanded ? 'h-115 w-180' : 'h-80 w-130'"
    >
      <div
        class="flex items-center justify-between border-b border-zinc-800 bg-zinc-900/90 px-3 py-2"
      >
        <div class="flex items-center gap-2 font-mono text-xs font-semibold">
          <span
            class="h-2 w-2 rounded-full"
            :class="isConnected ? 'bg-emerald-500' : 'bg-amber-500'"
          />
          <span>ACME Backend Trace</span>
          <span class="text-[10px] font-normal text-zinc-400">
            {{ isConnected ? "SSE live" : "offline" }} • ({{ filteredEntries.length }}/{{
              consoleStore.entries.length
            }})
          </span>
        </div>

        <div class="flex items-center gap-1">
          <button
            type="button"
            class="cursor-pointer rounded px-2 py-1 font-mono text-[11px] text-zinc-400 transition hover:bg-zinc-800 hover:text-zinc-100"
            title="Wyczyść logi"
            @click="consoleStore.clear()"
          >
            Clear
          </button>
          <button
            type="button"
            class="cursor-pointer rounded p-1 text-zinc-400 transition hover:bg-zinc-800 hover:text-zinc-100"
            :title="consoleStore.isExpanded ? 'Zmniejsz' : 'Powiększ'"
            @click="consoleStore.toggleExpanded()"
          >
            <UIcon
              :name="consoleStore.isExpanded ? 'i-lucide-minimize-2' : 'i-lucide-maximize-2'"
              class="size-3.5"
            />
          </button>
          <button
            type="button"
            class="cursor-pointer rounded p-1 text-zinc-400 transition hover:bg-zinc-800 hover:text-zinc-100"
            title="Zwiń konsolę"
            @click="consoleStore.toggleOpen()"
          >
            <UIcon name="i-lucide-minus" class="size-3.5" />
          </button>
        </div>
      </div>

      <div
        class="flex items-center gap-1 overflow-x-auto border-b border-zinc-800/80 bg-zinc-900/40 px-2.5 py-1.5"
      >
        <button
          v-for="src in filterSources"
          :key="src"
          type="button"
          class="cursor-pointer rounded px-1.5 py-0.5 font-mono text-[10px] transition shrink-0"
          :class="
            selectedSource === src
              ? 'bg-zinc-100 text-zinc-950 font-semibold'
              : 'text-zinc-400 hover:bg-zinc-800 hover:text-zinc-200'
          "
          @click="selectedSource = src"
        >
          {{ src }}
        </button>
      </div>

      <div
        ref="scrollContainerRef"
        class="flex-1 overflow-y-auto p-3 font-mono text-xs space-y-1.5"
      >
        <div
          v-if="filteredEntries.length === 0"
          class="flex h-full items-center justify-center text-zinc-500"
        >
          Brak logów — wykonaj akcję w sklepie (np. dodaj do koszyka lub złóż zamówienie).
        </div>

        <div
          v-for="entry in filteredEntries"
          :key="entry.id"
          class="flex items-start gap-2 leading-relaxed"
        >
          <span class="shrink-0 text-[10px] text-zinc-500 mt-0.5">{{ entry.timestamp }}</span>
          <span
            class="shrink-0 rounded border px-1.5 py-0 text-[10px] font-semibold"
            :class="sourceBadgeClass[entry.source]"
          >
            {{ entry.source }}
          </span>
          <div class="min-w-0 flex-1">
            <p class="wrap-break-word" :class="levelTextClass[entry.level]">
              {{ entry.message }}
            </p>
            <p v-if="entry.detail" class="break-all text-[11px] text-zinc-500">
              {{ entry.detail }}
            </p>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>
