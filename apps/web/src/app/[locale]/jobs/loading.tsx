"use client";

import { useParams } from "next/navigation";

import { ar } from "@/shared/i18n/dictionaries/ar";
import { en } from "@/shared/i18n/dictionaries/en";

/** Listing placeholder. The shimmer is decorative; the role announces loading. */
export default function Loading() {
  const { locale } = useParams<{ locale: string }>();

  return (
    <div role="status" aria-busy="true" aria-label={(locale === "ar" ? ar : en).jobs.loading}>
      <div className="skeleton" />
      <div className="skeleton" />
      <div className="skeleton" />
    </div>
  );
}
