function escapeHtml(text: string): string {
  return text
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function renderInline(text: string): string {
  let out = escapeHtml(text);

  out = out.replace(
    /`([^`]+)`/g,
    '<code class="rounded bg-elevated px-1.5 py-0.5 font-mono text-[0.85em] border border-default">$1</code>',
  );
  out = out.replace(/\*\*([^*]+)\*\*/g, '<strong class="font-semibold text-default">$1</strong>');
  out = out.replace(/\*([^*]+)\*/g, '<em class="italic">$1</em>');
  out = out.replace(
    /\[([^\]]+)\]\(([^)]+)\)/g,
    '<a href="$2" class="text-primary underline underline-offset-2 hover:opacity-80">$1</a>',
  );

  return out;
}

function parseTable(lines: string[], startIndex: number): { html: string; nextIndex: number } {
  const headerCells = lines[startIndex]
    .trim()
    .replace(/^\||\|$/g, "")
    .split("|")
    .map((c) => c.trim());

  let i = startIndex + 2;
  const rows: string[][] = [];

  while (i < lines.length && lines[i].trim().startsWith("|")) {
    const cells = lines[i]
      .trim()
      .replace(/^\||\|$/g, "")
      .split("|")
      .map((c) => c.trim());
    rows.push(cells);
    i += 1;
  }

  const headHtml = headerCells
    .map(
      (cell) =>
        `<th class="px-4 py-2.5 text-left font-semibold text-default">${renderInline(cell)}</th>`,
    )
    .join("");

  const bodyHtml = rows
    .map(
      (row) =>
        `<tr class="border-t border-default">${row
          .map((cell) => `<td class="px-4 py-2.5 text-muted align-top">${renderInline(cell)}</td>`)
          .join("")}</tr>`,
    )
    .join("");

  const html = `<div class="my-4 overflow-x-auto rounded-lg border border-default"><table class="w-full border-collapse text-sm"><thead class="bg-elevated"><tr>${headHtml}</tr></thead><tbody>${bodyHtml}</tbody></table></div>`;

  return { html, nextIndex: i };
}

export function renderMarkdown(source: string): string {
  const lines = source.replaceAll("\r\n", "\n").split("\n");
  const blocks: string[] = [];
  let i = 0;

  while (i < lines.length) {
    const line = lines[i];
    const trimmed = line.trim();

    if (!trimmed) {
      i += 1;
      continue;
    }

    if (trimmed.startsWith("```")) {
      const lang = trimmed.slice(3).trim().toLowerCase();
      const codeLines: string[] = [];
      i += 1;
      while (i < lines.length && !lines[i].trim().startsWith("```")) {
        codeLines.push(lines[i]);
        i += 1;
      }
      i += 1;
      if (lang === "mermaid") {
        blocks.push(
          `<div class="mermaid my-5 flex justify-center overflow-x-auto rounded-lg border border-default bg-elevated/40 p-4 text-xs">${escapeHtml(codeLines.join("\n"))}</div>`,
        );
      } else {
        blocks.push(
          `<pre class="my-4 overflow-x-auto rounded-lg border border-default bg-zinc-950 p-4 font-mono text-xs leading-relaxed text-zinc-100"><code>${escapeHtml(codeLines.join("\n"))}</code></pre>`,
        );
      }
      continue;
    }

    if (trimmed.startsWith("### ")) {
      blocks.push(
        `<h3 class="mt-6 mb-2 text-base font-semibold tracking-tight">${renderInline(trimmed.slice(4))}</h3>`,
      );
      i += 1;
      continue;
    }

    if (trimmed.startsWith("## ")) {
      blocks.push(
        `<h2 class="mt-8 mb-3 border-b border-default pb-2 text-xl font-bold tracking-tight">${renderInline(trimmed.slice(3))}</h2>`,
      );
      i += 1;
      continue;
    }

    if (trimmed.startsWith("# ")) {
      blocks.push(
        `<h1 class="mb-4 text-3xl font-bold tracking-tight">${renderInline(trimmed.slice(2))}</h1>`,
      );
      i += 1;
      continue;
    }

    if (trimmed === "---") {
      blocks.push('<hr class="my-6 border-default" />');
      i += 1;
      continue;
    }

    if (
      trimmed.startsWith("|") &&
      i + 1 < lines.length &&
      /^\|?[\s:-]+\|[\s|:-]+$/.test(lines[i + 1].trim())
    ) {
      const table = parseTable(lines, i);
      blocks.push(table.html);
      i = table.nextIndex;
      continue;
    }

    if (trimmed.startsWith("- ")) {
      const items: string[] = [];
      while (i < lines.length && lines[i].trim().startsWith("- ")) {
        items.push(`<li class="leading-relaxed">${renderInline(lines[i].trim().slice(2))}</li>`);
        i += 1;
      }
      blocks.push(
        `<ul class="my-3 list-disc space-y-1.5 pl-6 text-sm text-muted">${items.join("")}</ul>`,
      );
      continue;
    }

    if (/^\d+\.\s+/.test(trimmed)) {
      const items: string[] = [];
      while (i < lines.length && /^\d+\.\s+/.test(lines[i].trim())) {
        const text = lines[i].trim().replace(/^\d+\.\s+/, "");
        items.push(`<li class="leading-relaxed">${renderInline(text)}</li>`);
        i += 1;
      }
      blocks.push(
        `<ol class="my-3 list-decimal space-y-1.5 pl-6 text-sm text-muted">${items.join("")}</ol>`,
      );
      continue;
    }

    const paraLines: string[] = [];
    while (
      i < lines.length &&
      lines[i].trim() !== "" &&
      !lines[i].trim().startsWith("#") &&
      !lines[i].trim().startsWith("```") &&
      !lines[i].trim().startsWith("- ") &&
      !lines[i].trim().startsWith("|") &&
      !/^\d+\.\s+/.test(lines[i].trim())
    ) {
      paraLines.push(lines[i].trim());
      i += 1;
    }
    blocks.push(
      `<p class="my-3 text-sm leading-relaxed text-muted">${renderInline(paraLines.join(" "))}</p>`,
    );
  }

  return blocks.join("\n");
}
