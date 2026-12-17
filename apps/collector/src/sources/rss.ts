import { XMLParser } from "fast-xml-parser";

import { htmlToText } from "../text.ts";
import type { Adapter } from "./index.ts";
import { record, text } from "./json.ts";

const parser = new XMLParser({ ignoreAttributes: false, attributeNamePrefix: "@", parseTagValue: false, trimValues: true });
const many = (value: unknown): unknown[] => (value === undefined ? [] : Array.isArray(value) ? value : [value]);
const value = (node: unknown) => text(node) || text(record(node)["#text"]);

/** RSS 2.0 and Atom feeds. */
export const rss: Adapter = {
  url: (source) => source.url,
  parse(body, source) {
    const root = record(parser.parse(body));
    const items = [...many(record(record(root.rss).channel).item), ...many(record(root.feed).entry)];
    if (!root.rss && !root.feed) throw new Error("The feed is neither RSS nor Atom");
    return items.map((item) => {
      const entry = record(item);
      const links = many(entry.link);
      const href = links.map((link) => (typeof link === "string" ? link : record(link).rel === "self" ? "" : text(record(link)["@href"]))).find(Boolean) ?? "";
      const location = value(entry.location) || value(entry["job:location"]);
      return {
        title: htmlToText(value(entry.title)),
        companyName: source.companyName || source.name,
        url: href,
        applyUrl: href,
        description: htmlToText(value(entry["content:encoded"]) || value(entry.content) || value(entry.description) || value(entry.summary)),
        location,
        hints: many(entry.category).map(value).join(" "),
        remote: /remote/i.test(`${location} ${value(entry.title)}`),
      };
    });
  },
};
