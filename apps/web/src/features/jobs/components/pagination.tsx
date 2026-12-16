import Link from "next/link";

import { Icon } from "@/shared/components/icon";
import type { Locale } from "@/shared/i18n/config";
import type { Dictionary } from "@/shared/i18n/dictionaries/en";

import { formatNumber } from "./format";

type Props = { page: number; pageCount: number; hrefFor: (page: number) => string; locale: Locale; labels: Dictionary["jobs"] };

export function Pagination({ page, pageCount, hrefFor, locale, labels }: Props) {
  if (pageCount <= 1) return null;
  const pages = Array.from({ length: pageCount }, (_, index) => index + 1);

  return (
    <nav className="pagination" aria-label={labels.pagination}>
      {page > 1 && (
        <Link className="page-link" href={hrefFor(page - 1)} aria-label={labels.previous}>
          <span className="directional"><Icon name="prev" /></span>
        </Link>
      )}
      {pages.map((number) => (
        <Link key={number} className="page-link" href={hrefFor(number)} aria-current={number === page ? "page" : undefined}>
          {formatNumber(number, locale)}
        </Link>
      ))}
      {page < pageCount && (
        <Link className="page-link" href={hrefFor(page + 1)} aria-label={labels.next}>
          <span className="directional"><Icon name="next" /></span>
        </Link>
      )}
    </nav>
  );
}
