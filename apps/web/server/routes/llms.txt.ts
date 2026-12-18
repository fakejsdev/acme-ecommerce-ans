import { flattenRepoNodes, overviewTabs } from "../../app/utils/repoDocs";

export default defineEventHandler((event) => {
  setHeader(event, "Content-Type", "text/plain; charset=utf-8");

  const sections: string[] = [
    "# ACME E-Commerce (P071 / 21947) - Full Documentation (llms.txt)",
    "Live: https://ans.fakejs.dev",
    "PDF text version: https://ans.fakejs.dev/llms-pdf.txt",
    "Repository: https://github.com/fakejsdev/acme-ecommerce-ans",
    "",
  ];

  for (const tab of overviewTabs) {
    sections.push(`---\n<!-- ${tab.path} -->\n\n${tab.doc}\n`);
  }

  sections.push("---\n# Struktura plików projektu\n");

  for (const node of flattenRepoNodes()) {
    sections.push(`---\n<!-- ${node.path} -->\n\n${node.doc}\n`);
  }

  return sections.join("\n");
});
