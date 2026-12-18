<script setup lang="ts">
import type { RepoDocNode } from "~/utils/repoDocs";

const props = defineProps<{
  nodes: RepoDocNode[];
  selectedId: string;
  expandedIds: Set<string>;
  depth?: number;
}>();

const emit = defineEmits<{
  select: [node: RepoDocNode];
  toggle: [id: string];
}>();

const level = computed(() => props.depth ?? 0);

function fileIcon(name: string): string {
  if (name.endsWith(".vue")) return "i-lucide-file-code-2";
  if (name.endsWith(".ts")) return "i-lucide-file-type";
  if (name.endsWith(".cs")) return "i-lucide-braces";
  if (name.endsWith(".sql")) return "i-lucide-database";
  if (name.endsWith(".yml") || name.endsWith(".yaml")) return "i-lucide-container";
  if (name === "Caddyfile") return "i-lucide-shield-check";
  return "i-lucide-file-text";
}

function handleClick(node: RepoDocNode) {
  if (node.kind === "folder") {
    emit("toggle", node.id);
  }
  emit("select", node);
}
</script>

<template>
  <ul class="space-y-0.5">
    <li v-for="node in nodes" :key="node.id">
      <button
        type="button"
        class="flex w-full cursor-pointer items-center gap-1.5 rounded-md px-2 py-1.5 text-left text-xs transition"
        :style="{ paddingLeft: `${level * 14 + 8}px` }"
        :class="
          node.id === selectedId
            ? 'bg-primary/10 font-semibold text-primary'
            : 'text-muted hover:bg-elevated hover:text-default'
        "
        @click="handleClick(node)"
      >
        <UIcon
          v-if="node.kind === 'folder'"
          :name="expandedIds.has(node.id) ? 'i-lucide-chevron-down' : 'i-lucide-chevron-right'"
          class="size-3.5 shrink-0 opacity-70"
        />
        <span v-else class="w-3.5 shrink-0" />

        <UIcon
          :name="
            node.kind === 'folder'
              ? expandedIds.has(node.id)
                ? 'i-lucide-folder-open'
                : 'i-lucide-folder'
              : fileIcon(node.name)
          "
          class="size-3.5 shrink-0"
          :class="node.kind === 'folder' ? 'text-amber-500' : ''"
        />

        <span class="min-w-0 flex-1 truncate font-mono">{{ node.name }}</span>

        <span
          v-if="node.tag"
          class="shrink-0 rounded bg-elevated px-1.5 py-0.5 text-[10px] font-sans font-medium text-muted border border-default"
        >
          {{ node.tag }}
        </span>
      </button>

      <DocsFileTree
        v-if="node.kind === 'folder' && node.children && expandedIds.has(node.id)"
        :nodes="node.children"
        :selected-id="selectedId"
        :expanded-ids="expandedIds"
        :depth="level + 1"
        @select="emit('select', $event)"
        @toggle="emit('toggle', $event)"
      />
    </li>
  </ul>
</template>
