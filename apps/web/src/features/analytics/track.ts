import type { AnalyticsEvent } from "./events";

export type { AnalyticsEvent };

/** Reports an event without delaying navigation. Failures are ignored. */
export function track(event: AnalyticsEvent, jobId: string): void {
  window.dispatchEvent(new CustomEvent("joby:analytics", { detail: { event, jobId } }));
  void fetch("/api/events", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ event, jobId }),
    keepalive: true,
    credentials: "omit",
  }).catch(() => {});
}
