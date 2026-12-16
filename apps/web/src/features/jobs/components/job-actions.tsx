"use client";

import { useEffect, useState } from "react";

import { track } from "@/features/analytics/track";
import { Icon } from "@/shared/components/icon";
import type { Dictionary } from "@/shared/i18n/dictionaries/en";

export function ApplyButton({ jobId, href, label }: { jobId: string; href: string; label: string }) {
  return (
    <a className="button" href={href} target="_blank" rel="noopener noreferrer nofollow" onClick={() => track("apply_now_click", jobId)}>
      {label}
    </a>
  );
}

/** Uses the system share sheet where there is one, otherwise copies the link. */
export function ShareButton({ path, title, labels }: { path: string; title: string; labels: Dictionary["jobs"] }) {
  const [message, setMessage] = useState("");

  useEffect(() => {
    if (!message) return;
    const timer = setTimeout(() => setMessage(""), 2500);
    return () => clearTimeout(timer);
  }, [message]);

  async function share() {
    const url = new URL(path, window.location.origin).href;
    try {
      if (navigator.share && window.matchMedia("(pointer: coarse)").matches) {
        await navigator.share({ title, url });
        return;
      }
      await navigator.clipboard.writeText(url);
      setMessage(labels.copied);
    } catch (error) {
      // Closing the share sheet is not a failure.
      if (error instanceof DOMException && error.name === "AbortError") return;
      setMessage(labels.copyFailed);
    }
  }

  return (
    <>
      <button className="button button--outline" type="button" onClick={share}>
        <Icon name="share" />
        {labels.share}
      </button>
      <span className="toast" role="status">{message}</span>
    </>
  );
}
