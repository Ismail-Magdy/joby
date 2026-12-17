import { splitRequirements, truncate } from "./text.ts";
import type { Candidate, Named, Opening, Source } from "./types.ts";

/**
 * Plain keyword rules, so classification works without any model. The reviewer
 * sees and can change every value. First match wins: order matters.
 */
const categoryRules: [string, RegExp][] = [
  ["data-ai", /\b(data (scientist|analyst|engineer)|machine learning|ml engineer|ai engineer|analytics|business intelligence)\b/i],
  ["devops", /\b(devops|site reliability|sre|cloud|infrastructure|platform engineer|system administrator)\b/i],
  ["security", /\b(security|infosec|penetration)\b/i],
  ["qa", /\b(qa|quality assurance|test(er| engineer| automation))\b/i],
  ["design", /\b(designer|ux|ui\/ux|creative director|illustrator)\b/i],
  ["product", /\b(product (manager|owner)|project manager|program manager|scrum master)\b/i],
  ["software", /\b(software|developer|engineer(ing)? (back|front)|back[- ]?end|front[- ]?end|full[- ]?stack|mobile|flutter|android|ios|web)\b/i],
  ["marketing", /\b(marketing|content|seo|social media|copywriter|brand)\b/i],
  ["sales", /\b(sales|account (executive|manager)|business development|customer (success|support|service))\b/i],
  ["hr", /\b(human resources|recruit(er|ing|ment)|talent|people (operations|partner)|(head|director|vp) of people)\b/i],
  ["finance", /\b(finance|financial|account(ant|ing)|audit(or)?|controller|payroll)\b/i],
  ["legal", /\b(legal|counsel|lawyer|compliance|consultant)\b/i],
  ["healthcare", /\b(nurse|doctor|physician|clinical|medical|pharmac\w+)\b/i],
  ["education", /\b(teacher|instructor|trainer|curriculum|instructional)\b/i],
  ["architecture", /\b(architect(ure)?|interior)\b/i],
  ["operations", /\b(operations|supply chain|logistics|warehouse|procurement)\b/i],
  ["engineering", /\b(mechanical|electrical|civil|industrial|hardware)\b/i],
];

/** The title decides; the feed's department words only break a silence. */
export function categoryOf(title: string, hints: string, categories: Named[]): string | null {
  for (const text of [title, hints]) {
    for (const [id, rule] of categoryRules) {
      if (rule.test(text) && categories.some((category) => category.id === id)) return id;
    }
  }
  return null;
}

export function locationOf(location: string, locations: Named[]): string | null {
  const lower = location.toLowerCase();
  return locations.find((item) => lower.includes(item.name.toLowerCase()))?.id ?? null;
}

export function jobTypeOf(words: string): Candidate["jobType"] {
  if (/\bintern(ship)?\b/i.test(words)) return "internship";
  if (/part[- ]?time/i.test(words)) return "partTime";
  if (/\b(contract(or)?|temporary|freelance)\b/i.test(words)) return "contract";
  return "fullTime";
}

export function levelOf(title: string): Candidate["level"] {
  if (/\b(head|director|lead|principal|vp|chief)\b/i.test(title)) return "lead";
  if (/\b(senior|sr\.?|staff)\b/i.test(title)) return "senior";
  if (/\b(junior|jr\.?|intern(ship)?|graduate|entry[- ]level|trainee)\b/i.test(title)) return "junior";
  return "mid";
}

const isWebLink = (value: string) => {
  try {
    const url = new URL(value);
    return url.protocol === "https:" && !url.username && !url.password;
  } catch {
    return false;
  }
};

/** `null` when the feed did not give enough for a reviewer to work with. */
export function toCandidate(opening: Opening, source: Source, categories: Named[], locations: Named[]): Candidate | null {
  const title = truncate(opening.title.replace(/\s+/g, " ").trim(), 150);
  if (!title || !isWebLink(opening.url)) return null;
  const { description, requirements } = splitRequirements(opening.description);
  const words = `${opening.title} ${opening.hints}`;
  return {
    titleEn: title,
    titleAr: "",
    companyName: truncate(opening.companyName, 100),
    categoryId: categoryOf(opening.title, opening.hints, categories),
    locationId: locationOf(opening.location, locations),
    jobType: jobTypeOf(words),
    workMode: /hybrid/i.test(`${opening.location} ${words}`) ? "hybrid" : opening.remote ? "remote" : "onSite",
    level: levelOf(opening.title),
    descriptionEn: truncate(description, 5000),
    descriptionAr: "",
    requirementsEn: truncate(requirements, 5000),
    requirementsAr: "",
    salaryText: "",
    applyUrl: isWebLink(opening.applyUrl) ? opening.applyUrl : opening.url,
    // Feeds rarely state a closing date; the reviewer sets one before publishing.
    expiresOn: null,
    sourceUrl: opening.url,
    sourceName: truncate(source.name, 100),
    needsTranslation: true,
  };
}
