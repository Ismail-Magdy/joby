import { htmlToText, tidy } from "../text.ts";
import type { Adapter } from "./index.ts";
import { list, parseJson, record, text } from "./json.ts";

/** Lever's public postings API. */
export const lever: Adapter = {
  url(source) {
    const url = new URL(source.url);
    url.searchParams.set("mode", "json");
    return url.href;
  },
  parse(body, source) {
    return list(parseJson(body)).map((item) => {
      const job = record(item);
      const categories = record(job.categories);
      const sections = list(job.lists).map((value) => {
        const section = record(value);
        return `## ${text(section.text)}\n${htmlToText(text(section.content))}`;
      });
      return {
        title: text(job.text),
        companyName: source.companyName || source.name,
        url: text(job.hostedUrl),
        applyUrl: text(job.applyUrl) || text(job.hostedUrl),
        description: tidy([text(job.descriptionPlain) || htmlToText(text(job.description)), ...sections].join("\n\n")),
        location: text(categories.location),
        hints: [categories.commitment, categories.team, categories.department].map(text).join(" "),
        remote: text(job.workplaceType) === "remote",
      };
    });
  },
};
