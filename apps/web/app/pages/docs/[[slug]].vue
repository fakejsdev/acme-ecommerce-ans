<script setup lang="ts">
import type { OverviewTab, RepoDocNode } from "~/utils/repoDocs";

definePageMeta({
  key: "docs-explorer",
  scrollToTop: false,
});

const route = useRoute();
const router = useRouter();

const allNodes = flattenRepoNodes();
const allFolderIds = allNodes.filter((n) => n.kind === "folder").map((n) => n.id);

const expandedList = useState<string[]>("docs-expanded-folders", () => [...allFolderIds]);
const expandedIds = computed(() => new Set(expandedList.value));
const searchQuery = ref("");
const showRaw = ref(false);
const contentRef = ref<HTMLElement | null>(null);

interface MermaidApi {
  initialize: (cfg: Record<string, unknown>) => void;
  run: (opts: { nodes: HTMLElement[] }) => Promise<void>;
}

let mermaidLoader: Promise<MermaidApi> | null = null;

function loadMermaid(): Promise<MermaidApi> {
  if (!mermaidLoader) {
    const cdnUrl = "https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs";
    mermaidLoader = import(/* @vite-ignore */ cdnUrl).then((mod) => {
      const api = mod.default as MermaidApi;
      api.initialize({ startOnLoad: false, theme: "neutral", securityLevel: "loose" });
      return api;
    });
  }
  return mermaidLoader;
}

async function renderDiagrams() {
  if (!import.meta.client || showRaw.value) return;
  await nextTick();
  const root = contentRef.value;
  if (!root) return;
  const nodes = Array.from(root.querySelectorAll<HTMLElement>(".mermaid")).filter(
    (el) => !el.dataset.processed,
  );
  if (nodes.length === 0) return;

  try {
    const mermaid = await loadMermaid();
    await mermaid.run({ nodes });
  } catch {}
}

const activeId = computed(() => {
  const param = route.params.slug;
  const slug = Array.isArray(param) ? param[0] : param;
  return slug || overviewTabs[0]?.id || "apps";
});

const selectedOverview = computed<OverviewTab | undefined>(() => findOverviewTab(activeId.value));
const selectedNode = computed<RepoDocNode | undefined>(() =>
  selectedOverview.value ? undefined : findRepoNode(activeId.value),
);

const activeDoc = computed(() => selectedOverview.value?.doc ?? selectedNode.value?.doc ?? "");
const activePath = computed(() => selectedOverview.value?.path ?? selectedNode.value?.path ?? "");
const activeTag = computed(() => selectedOverview.value?.tag ?? selectedNode.value?.tag);
const renderedHtml = computed(() => renderMarkdown(activeDoc.value));
const pathSegments = computed(() => activePath.value.split("/").map((s) => s.trim()));

onMounted(renderDiagrams);
watch([renderedHtml, showRaw], renderDiagrams);

const filteredFlatNodes = computed(() => {
  const q = searchQuery.value.trim().toLowerCase();
  if (!q) return [];
  return allNodes.filter(
    (n) =>
      n.name.toLowerCase().includes(q) ||
      n.path.toLowerCase().includes(q) ||
      (n.tag?.toLowerCase().includes(q) ?? false),
  );
});

function selectId(id: string) {
  router.push(`/docs/${id}`);
}

function selectNode(node: RepoDocNode) {
  router.push(`/docs/${node.id}`);
}

function toggleFolder(id: string) {
  if (expandedList.value.includes(id)) {
    expandedList.value = expandedList.value.filter((item) => item !== id);
  } else {
    expandedList.value = [...expandedList.value, id];
  }
}

function expandAll() {
  expandedList.value = [...allFolderIds];
}

function collapseAll() {
  expandedList.value = [];
}
</script>

<template>
  <div class="grid grid-cols-12 items-start gap-6">
    <aside class="col-span-4 sticky top-20 flex max-h-[calc(100vh-7rem)] flex-col gap-3">
      <div class="rounded-xl border border-default bg-default p-3 space-y-2">
        <div class="flex items-center justify-between px-1">
          <div class="flex items-center gap-2">
            <UIcon name="i-lucide-book-open" class="size-4 text-primary" />
            <span class="text-xs font-semibold uppercase tracking-wider">Przegląd systemu</span>
          </div>
          <UBadge variant="subtle" color="neutral" size="xs" label="P071 • 21947" />
        </div>

        <div class="space-y-1">
          <button
            v-for="tab in overviewTabs"
            :key="tab.id"
            type="button"
            class="flex w-full cursor-pointer items-start gap-2.5 rounded-lg border px-3 py-2 text-left transition"
            :class="
              activeId === tab.id
                ? 'border-primary bg-primary/5 text-default'
                : 'border-transparent text-muted hover:border-default hover:bg-elevated hover:text-default'
            "
            @click="selectId(tab.id)"
          >
            <UIcon
              :name="tab.icon"
              class="mt-0.5 size-4 shrink-0"
              :class="activeId === tab.id ? 'text-primary' : ''"
            />
            <div class="min-w-0 flex-1">
              <div class="flex items-center justify-between gap-2">
                <span class="text-xs font-semibold truncate">{{ tab.title }}</span>
                <span
                  class="shrink-0 rounded border border-default bg-elevated px-1.5 py-0.5 text-[10px] font-medium text-muted"
                >
                  {{ tab.tag }}
                </span>
              </div>
              <p class="truncate text-[11px] text-muted">{{ tab.subtitle }}</p>
            </div>
          </button>
        </div>
      </div>

      <div class="flex min-h-0 flex-1 flex-col rounded-xl border border-default bg-default">
        <div class="space-y-2.5 border-b border-default p-3">
          <div class="flex items-center justify-between gap-2">
            <div class="flex items-center gap-2">
              <UIcon name="i-lucide-folder-tree" class="size-4 text-primary" />
              <span class="text-xs font-semibold uppercase tracking-wider">
                Struktura projektu
              </span>
            </div>

            <div class="flex items-center gap-1">
              <UButton
                size="xs"
                variant="ghost"
                color="neutral"
                icon="i-lucide-chevrons-down-up"
                title="Zwiń wszystko"
                @click="collapseAll"
              />
              <UButton
                size="xs"
                variant="ghost"
                color="neutral"
                icon="i-lucide-chevrons-up-down"
                title="Rozwiń wszystko"
                @click="expandAll"
              />
            </div>
          </div>

          <UInput
            v-model="searchQuery"
            size="xs"
            icon="i-lucide-search"
            placeholder="Szukaj pliku lub modułu..."
            class="w-full"
          />
        </div>

        <div class="flex-1 overflow-y-auto p-2">
          <template v-if="searchQuery.trim()">
            <div v-if="filteredFlatNodes.length === 0" class="p-4 text-center text-xs text-muted">
              Brak pasujących plików.
            </div>
            <ul v-else class="space-y-1">
              <li v-for="node in filteredFlatNodes" :key="node.id">
                <button
                  type="button"
                  class="flex w-full cursor-pointer flex-col gap-0.5 rounded-md px-2.5 py-1.5 text-left transition"
                  :class="
                    node.id === activeId
                      ? 'bg-primary/10 text-primary'
                      : 'hover:bg-elevated text-default'
                  "
                  @click="selectNode(node)"
                >
                  <span class="font-mono text-xs font-medium">{{ node.name }}</span>
                  <span class="truncate font-mono text-[10px] text-muted">{{ node.path }}</span>
                </button>
              </li>
            </ul>
          </template>

          <DocsFileTree
            v-else
            :nodes="repoDocTree"
            :selected-id="activeId"
            :expanded-ids="expandedIds"
            @select="selectNode"
            @toggle="toggleFolder"
          />
        </div>
      </div>
    </aside>

    <article class="col-span-8 min-w-0 space-y-5 rounded-xl border border-default bg-default p-6">
      <div class="flex items-center justify-between gap-4 border-b border-default pb-4">
        <div class="flex flex-wrap items-center gap-1.5 font-mono text-xs text-muted">
          <template v-for="(seg, idx) in pathSegments" :key="`${seg}-${idx}`">
            <span v-if="idx > 0" class="opacity-50">/</span>
            <span :class="idx === pathSegments.length - 1 ? 'font-semibold text-default' : ''">
              {{ seg }}
            </span>
          </template>
          <UBadge
            v-if="activeTag"
            size="xs"
            variant="subtle"
            :label="activeTag"
            class="ml-2 font-sans"
          />
        </div>

        <UButton
          size="xs"
          variant="subtle"
          color="neutral"
          :icon="showRaw ? 'i-lucide-eye' : 'i-lucide-file-code'"
          :label="showRaw ? 'Sformatowany' : 'Źródło .md'"
          @click="showRaw = !showRaw"
        />
      </div>

      <pre
        v-if="showRaw"
        class="overflow-x-auto whitespace-pre-wrap rounded-lg border border-default bg-elevated p-5 font-mono text-xs leading-relaxed text-default"
      >{{ activeDoc }}</pre>

      <div v-else ref="contentRef" class="min-w-0" v-html="renderedHtml" />

      <div
        v-if="selectedNode?.children && selectedNode.children.length > 0"
        class="space-y-2 border-t border-default pt-5"
      >
        <p class="text-xs font-semibold uppercase tracking-wider text-muted">Zawartość katalogu</p>
        <div class="grid grid-cols-2 gap-2">
          <button
            v-for="child in selectedNode.children"
            :key="child.id"
            type="button"
            class="flex cursor-pointer items-center justify-between gap-2 rounded-lg border border-default px-3 py-2 text-left text-xs transition hover:border-accented hover:bg-elevated"
            @click="selectNode(child)"
          >
            <div class="flex items-center gap-2 min-w-0">
              <UIcon
                :name="child.kind === 'folder' ? 'i-lucide-folder' : 'i-lucide-file-code-2'"
                class="size-3.5 shrink-0"
                :class="child.kind === 'folder' ? 'text-amber-500' : 'text-muted'"
              />
              <span class="truncate font-mono font-medium">{{ child.name }}</span>
            </div>
            <UBadge
              v-if="child.tag"
              size="xs"
              variant="subtle"
              color="neutral"
              :label="child.tag"
            />
          </button>
        </div>
      </div>
    </article>
  </div>
</template>
