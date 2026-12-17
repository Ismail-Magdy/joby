import type { Opening, Source } from "../types.ts";
import { ashby } from "./ashby.ts";
import { greenhouse } from "./greenhouse.ts";
import { lever } from "./lever.ts";
import { rss } from "./rss.ts";

export type Adapter = {
  /** The address to request for a configured source. */
  url(source: Source): string;
  parse(body: string, source: Source): Opening[];
};

export const adapters: Record<Source["kind"], Adapter> = { greenhouse, lever, ashby, rss };
