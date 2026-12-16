/** The product events. There is deliberately no listing-impression event. */
export const analyticsEvents = ["job_card_click", "job_details_view", "locked_job_click", "apply_now_click"] as const;

export type AnalyticsEvent = (typeof analyticsEvents)[number];

export type EventPayload = { event: AnalyticsEvent; jobId: string };

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Accepts exactly the two known fields; anything else is rejected. */
export function parseEvent(body: string): EventPayload | null {
  let data: unknown;
  try {
    data = JSON.parse(body);
  } catch {
    return null;
  }
  if (typeof data !== "object" || data === null || Object.keys(data).length !== 2) return null;
  const { event, jobId } = data as Record<string, unknown>;
  if (typeof jobId !== "string" || !uuid.test(jobId)) return null;
  const known = analyticsEvents.find((name) => name === event);
  return known ? { event: known, jobId } : null;
}
