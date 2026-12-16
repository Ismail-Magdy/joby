"use client";

import Link, { useLinkStatus } from "next/link";
import type { ReactNode } from "react";

import { track } from "@/features/analytics/track";

type Props = { href: string; jobId: string; locked: boolean; children: ReactNode };

export function JobCardLink({ href, jobId, locked, children }: Props) {
  return (
    <Link
      className="card job-card"
      href={href}
      scroll={false}
      prefetch={false}
      data-job-id={jobId}
      onClick={() => track(locked ? "locked_job_click" : "job_card_click", jobId)}
    >
      {children}
      <Pending />
    </Link>
  );
}

function Pending() {
  const { pending } = useLinkStatus();
  return pending ? <span className="spinner job-card__spinner" aria-hidden="true" /> : null;
}
