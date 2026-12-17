import { htmlToText, tidy } from "../text.ts";
import type { Adapter } from "./index.ts";
import { list, parseJson, record, text } from "./json.ts";

/** Ashby's public job posting API. */
export const ashby: Adapter = {
  url: (source) => source.url,
  parse(body, source) {
    return list(record(parseJson(body)).jobs)
      .map(record)
      .filter((job) => job.isListed !== false)
      .map((job) => ({
        title: text(job.title),
        companyName: source.companyName || source.name,
        url: text(job.jobUrl),
        applyUrl: text(job.applyUrl) || text(job.jobUrl),
        description: text(job.descriptionHtml) ? htmlToText(text(job.descriptionHtml)) : tidy(text(job.descriptionPlain)),
        location: text(job.location),
        hints: [job.employmentType, job.department, job.team].map(text).join(" "),
        remote: job.isRemote === true,
      }));
  },
};
