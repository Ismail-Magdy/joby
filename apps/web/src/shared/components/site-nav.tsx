"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

import type { Locale } from "@/shared/i18n/config";
import type { Dictionary } from "@/shared/i18n/dictionaries/en";
import { localizedPath, splitLocale } from "@/shared/i18n/routing";

import { Icon, type IconName } from "./icon";

type Props = { locale: Locale; labels: Dictionary["nav"]; variant: "top" | "bottom" };

const items: { path: string; icon: IconName; label: "home" | "jobs" | "download" | "feedback" }[] = [
  { path: "/", icon: "home", label: "home" },
  { path: "/jobs", icon: "jobs", label: "jobs" },
  { path: "/download", icon: "download", label: "download" },
  { path: "/feedback", icon: "support", label: "feedback" },
];

/** Header links on wide screens, the floating pill on narrow ones. */
export function SiteNav({ locale, labels, variant }: Props) {
  const current = splitLocale(usePathname()).path;

  return (
    <nav className={variant === "top" ? "top-nav" : "bottom-nav"}>
      {items.map(({ path, icon, label }) => (
        <Link
          key={path}
          className={variant === "top" ? "nav-link" : undefined}
          href={localizedPath(path, locale)}
          aria-current={current === path ? "page" : undefined}
        >
          {variant === "bottom" ? (
            <span className="bottom-nav__icon">
              <Icon name={icon} />
            </span>
          ) : (
            <Icon name={icon} />
          )}
          <span className="nav-label">{labels[label]}</span>
        </Link>
      ))}
    </nav>
  );
}
