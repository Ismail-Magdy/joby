const named: Record<string, string> = {
  amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: " ", ndash: "–", mdash: "—",
  rsquo: "’", lsquo: "‘", rdquo: "”", ldquo: "“", hellip: "…", bull: "•", middot: "·",
};

export function decodeEntities(value: string): string {
  return value.replace(/&(#x[0-9a-f]+|#\d+|[a-z]+);/gi, (whole, code: string) => {
    if (code[0] !== "#") return named[code.toLowerCase()] ?? whole;
    const number = code[1]?.toLowerCase() === "x" ? Number.parseInt(code.slice(2), 16) : Number(code.slice(1));
    return Number.isInteger(number) && number > 0 && number <= 0x10ffff ? String.fromCodePoint(number) : whole;
  });
}

/**
 * Reduces feed HTML to the site's small markup. Every tag is dropped, so nothing
 * from a feed is ever treated as HTML later.
 */
export function htmlToText(html: string): string {
  const marked = html
    .replace(/<(script|style)\b[^>]*>[\s\S]*?<\/\1>/gi, " ")
    .replace(/<h[1-6]\b[^>]*>/gi, "\n## ")
    .replace(/<li\b[^>]*>\s*(<p\b[^>]*>)?/gi, "\n- ")
    .replace(/<(strong|b)\b[^>]*>\s*/gi, "**")
    .replace(/\s*<\/(strong|b)>/gi, "**")
    .replace(/<(br|\/p|\/div|\/h[1-6]|\/ul|\/ol|p|div)\b[^>]*>/gi, "\n")
    .replace(/<[^>]*>/g, "");
  return tidy(decodeEntities(marked));
}

export function tidy(text: string): string {
  return text
    .replace(/\r\n?/g, "\n")
    .split("\n")
    .map((line) => line.replace(/[\t\u00a0 ]+/g, " ").trim())
    // Headings that are only bold text, and empty bold or bullets, add noise.
    .map((line) => line.replace(/^## \*\*(.*)\*\*$/, "## $1").replace(/\*\*\s*\*\*/g, ""))
    .filter((line) => line !== "-" && line !== "##")
    .join("\n")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
}

/** Cuts at a line break when possible. */
export function truncate(text: string, max: number): string {
  if (text.length <= max) return text;
  const cut = text.slice(0, max - 1);
  const line = cut.lastIndexOf("\n");
  return `${(line > max * 0.6 ? cut.slice(0, line) : cut).trimEnd()}…`;
}

const requirementHeading = /^(## |\*\*)\s*(requirements|qualifications|minimum qualifications|what you.?ll need|what we.?re looking for|who you are|must have)\b/i;
const anyHeading = /^(## .+|\*\*[^*]+\*\*:?)$/;

/** Moves a "Requirements" section out of the description, when there is one. */
export function splitRequirements(text: string): { description: string; requirements: string } {
  const lines = text.split("\n");
  const start = lines.findIndex((line) => requirementHeading.test(line));
  if (start < 0) return { description: text, requirements: "" };
  let end = start + 1;
  while (end < lines.length && !anyHeading.test(lines[end]!)) end++;
  const requirements = tidy(lines.slice(start + 1, end).join("\n"));
  const description = tidy([...lines.slice(0, start), ...lines.slice(end)].join("\n"));
  return requirements && description ? { description, requirements } : { description: text, requirements: "" };
}
