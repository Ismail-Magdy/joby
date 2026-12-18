"use client";

import { useEffect, useId, useRef, useState } from "react";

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

type Target = { key: string; label: string; badge: string; href: (url: string, title: string) => string };

// Brand names are not translated. The badges use the app's own colors.
const targets: Target[] = [
  { key: "whatsapp", label: "WhatsApp", badge: "WA", href: (url, title) => `https://wa.me/?text=${encodeURIComponent(`${title} ${url}`)}` },
  { key: "linkedin", label: "LinkedIn", badge: "in", href: (url) => `https://www.linkedin.com/sharing/share-offsite/?url=${encodeURIComponent(url)}` },
  { key: "facebook", label: "Facebook", badge: "f", href: (url) => `https://www.facebook.com/sharer/sharer.php?u=${encodeURIComponent(url)}` },
  { key: "x", label: "X", badge: "X", href: (url, title) => `https://twitter.com/intent/tweet?text=${encodeURIComponent(title)}&url=${encodeURIComponent(url)}` },
  { key: "telegram", label: "Telegram", badge: "TG", href: (url, title) => `https://t.me/share/url?url=${encodeURIComponent(url)}&text=${encodeURIComponent(title)}` },
];

/** A sheet in the app's style: copy the link, or send it to a chat or network. */
export function ShareButton({ path, title, labels }: { path: string; title: string; labels: Dictionary["jobs"] }) {
  const ref = useRef<HTMLDialogElement>(null);
  const titleId = useId();
  const [url, setUrl] = useState("");
  const [message, setMessage] = useState("");
  const canShareNatively = typeof navigator !== "undefined" && typeof navigator.share === "function";

  useEffect(() => {
    if (!message) return;
    const timer = setTimeout(() => setMessage(""), 2500);
    return () => clearTimeout(timer);
  }, [message]);

  function open() {
    setUrl(new URL(path, window.location.origin).href);
    ref.current?.showModal();
  }

  async function copy() {
    try {
      await navigator.clipboard.writeText(url);
      setMessage(labels.copied);
    } catch {
      setMessage(labels.copyFailed);
    }
  }

  async function more() {
    try {
      await navigator.share({ title, url });
    } catch (error) {
      // Closing the share sheet is not a failure.
      if (!(error instanceof DOMException && error.name === "AbortError")) setMessage(labels.copyFailed);
    }
  }

  return (
    <>
      <button className="button button--outline" type="button" onClick={open} aria-haspopup="dialog">
        <Icon name="share" />
        {labels.share}
      </button>
      <dialog
        ref={ref}
        className="sheet share-sheet"
        aria-labelledby={titleId}
        onClick={(event) => {
          // A click on the backdrop lands on the dialog element itself.
          if (event.target === event.currentTarget) ref.current?.close();
        }}
      >
        <div className="sheet__handle" aria-hidden="true" />
        <div className="sheet__head">
          <h2 id={titleId}>{labels.shareTitle}</h2>
          <button className="icon-button" type="button" onClick={() => ref.current?.close()} aria-label={labels.close}>
            <Icon name="close" />
          </button>
        </div>
        <p className="share-sheet__hint">{labels.shareHint}</p>
        <div className="share-sheet__link">
          <input className="input" readOnly value={url} dir="ltr" aria-label={labels.copyLink} onFocus={(event) => event.currentTarget.select()} />
          <button className="button" type="button" onClick={copy}>
            <Icon name="copy" />
            {labels.copyLink}
          </button>
        </div>
        <ul className="share-grid">
          {targets.map((target) => (
            <li key={target.key}>
              <a className="share-option" href={url ? target.href(url, title) : "#"} target="_blank" rel="noopener noreferrer">
                <span className="share-option__badge" aria-hidden="true">{target.badge}</span>
                {target.label}
              </a>
            </li>
          ))}
          <li>
            <a className="share-option" href={url ? `mailto:?subject=${encodeURIComponent(title)}&body=${encodeURIComponent(url)}` : "#"}>
              <span className="share-option__badge" aria-hidden="true"><Icon name="mail" /></span>
              {labels.email}
            </a>
          </li>
          {canShareNatively && (
            <li>
              <button className="share-option" type="button" onClick={more}>
                <span className="share-option__badge" aria-hidden="true"><Icon name="share" /></span>
                {labels.moreOptions}
              </button>
            </li>
          )}
        </ul>
        <span className="toast" role="status">{message}</span>
      </dialog>
    </>
  );
}
