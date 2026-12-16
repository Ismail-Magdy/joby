"use client";

import Link from "next/link";
import { useParams } from "next/navigation";

import { StatusMessage } from "@/shared/components/status-message";
import { defaultLocale, isLocale } from "@/shared/i18n/config";
import { ar } from "@/shared/i18n/dictionaries/ar";
import { en } from "@/shared/i18n/dictionaries/en";
import { localizedPath } from "@/shared/i18n/routing";

export default function NotFound() {
  const { locale } = useParams<{ locale: string }>();
  const current = isLocale(locale) ? locale : defaultLocale;
  const { errors } = current === "ar" ? ar : en;

  return (
    <StatusMessage heading="h1" icon="home" title={errors.notFoundTitle} body={errors.notFoundBody}>
      <Link className="button" href={localizedPath("/", current)}>
        {errors.backHome}
      </Link>
    </StatusMessage>
  );
}
