/** The product events. There is deliberately no listing-impression event. */
export type AnalyticsEvent = "job_card_click" | "job_details_view" | "locked_job_click" | "apply_now_click";

/**
 * Sends nothing yet: there is no events endpoint. The DOM event lets the calls
 * be verified, and is the single place to add the real request.
 */
export function track(event: AnalyticsEvent, jobId: string): void {
  window.dispatchEvent(new CustomEvent("joby:analytics", { detail: { event, jobId } }));
}
