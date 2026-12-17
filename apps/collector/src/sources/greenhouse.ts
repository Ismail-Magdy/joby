import { decodeEntities, htmlToText } from "../text.ts";
import type { Adapter } from "./index.ts";
import { list, parseJson, record, text } from "./json.ts";

/** Greenhouse's public job board API. */
export const greenhouse: Adapter = {
  url(source) {
    const url = new URL(source.url);
    url.searchParams.set("content", "true");
    return url.href;
  },
  parse(body, source) {
    return list(record(parseJson(body)).jobs).map((item) => {
      const job = record(item);
      const location = text(record(job.location).name);
      return {
        title: text(job.title),
        companyName: source.companyName || text(job.company_name) || source.name,
        url: text(job.absolute_url),
        applyUrl: text(job.absolute_url),
        // The content arrives as escaped HTML.
        description: htmlToText(decodeEntities(text(job.content))),
        location,
        hints: list(job.departments).map((department) => text(record(department).name)).join(" "),
        remote: /remote/i.test(location),
      };
    });
  },
};
