import type { TextBlock } from "./job.ts";

/**
 * The description format written in the admin editor: `## ` starts a heading,
 * `- ` a bullet and `**text**` is bold. It is parsed into data, never into HTML.
 */
export function parseDescription(source: string): TextBlock[] {
  const blocks: TextBlock[] = [];
  for (const raw of source.split("\n")) {
    const line = raw.trim();
    if (!line) continue;
    if (line.startsWith("## ")) {
      blocks.push({ type: "heading", text: line.slice(3).trim() });
    } else if (line.startsWith("- ")) {
      const last = blocks.at(-1);
      const item = line.slice(2).trim();
      if (last?.type === "list") last.items.push(item);
      else blocks.push({ type: "list", items: [item] });
    } else {
      blocks.push({ type: "paragraph", text: line });
    }
  }
  return blocks;
}

/** Splits text into plain and bold runs. */
export function boldRuns(text: string): { text: string; bold: boolean }[] {
  return text
    .split(/\*\*(?=\S)([^\n]*?\S)\*\*/)
    .map((part, index) => ({ text: part, bold: index % 2 === 1 }))
    .filter((run) => run.text !== "");
}
