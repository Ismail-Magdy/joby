"use client";

import { useParams } from "next/navigation";

import { StatusMessage } from "@/shared/components/status-message";
import { defaultLocale, isLocale } from "@/shared/i18n/config";
import { ar } from "@/shared/i18n/dictionaries/ar";
import { en } from "@/shared/i18n/dictionaries/en";

export default function ErrorPage({ reset }: { error: Error; reset: () => void }) {
  const { locale } = useParams<{ locale: string }>();
  const current = isLocale(locale) ? locale : defaultLocale;
  const { errors } = current === "ar" ? ar : en;

  return (
    <StatusMessage heading="h1" title={errors.title} body={errors.body}>
      <button className="button" type="button" onClick={reset}>
        {errors.retry}
      </button>
    </StatusMessage>
  );
}
