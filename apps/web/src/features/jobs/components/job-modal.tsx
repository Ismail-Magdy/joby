"use client";

import { useRouter } from "next/navigation";
import { useEffect, useRef, type ReactNode } from "react";

import { track } from "@/features/analytics/track";
import { Icon } from "@/shared/components/icon";

type Props = { jobId: string; closeHref: string; closeLabel: string; labelledBy: string; viewed: boolean; children: ReactNode };

/** The details modal. It is rendered by the server from `?job=`, so links can be shared. */
export function JobModal({ jobId, closeHref, closeLabel, labelledBy, viewed, children }: Props) {
  const router = useRouter();
  const ref = useRef<HTMLDialogElement>(null);
  const tracked = useRef<string | null>(null);

  useEffect(() => {
    const dialog = ref.current;
    if (dialog && !dialog.open) dialog.showModal();
    if (viewed && tracked.current !== jobId) {
      tracked.current = jobId;
      track("job_details_view", jobId);
    }
  }, [jobId, viewed]);

  function close() {
    ref.current?.close();
    router.replace(closeHref, { scroll: false });
    // Return focus to the card that opened the dialog, when it is on this page.
    document.querySelector<HTMLElement>(`[data-job-id="${CSS.escape(jobId)}"]`)?.focus({ preventScroll: true });
  }

  return (
    <dialog
      ref={ref}
      className="modal"
      aria-labelledby={labelledBy}
      onCancel={(event) => {
        event.preventDefault();
        close();
      }}
      onClick={(event) => {
        // A click on the backdrop lands on the dialog element itself.
        if (event.target === event.currentTarget) close();
      }}
    >
      <div className="modal__panel">
        <button className="icon-button modal__close" type="button" onClick={close} aria-label={closeLabel}>
          <Icon name="close" />
        </button>
        {children}
      </div>
    </dialog>
  );
}
