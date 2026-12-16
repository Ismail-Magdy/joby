"use client";

import { useRouter } from "next/navigation";
import { useRef, useState, useTransition, type FormEvent, type ReactNode } from "react";

import { Icon } from "@/shared/components/icon";
import type { Dictionary } from "@/shared/i18n/dictionaries/en";

import { activeFilterCount, emptyFilters, toQuery, type JobFilters } from "../model/filters";

export type FilterOptions = Record<"category" | "location" | "type" | "mode" | "level", { value: string; label: string }[]>;

type Props = {
  basePath: string;
  filters: JobFilters;
  options: FilterOptions;
  labels: Dictionary["jobs"];
  resultsLabel: string;
  children: ReactNode;
};

const fields = ["category", "location", "type", "mode", "level"] as const;

function FilterFields({ prefix, value, options, labels, onChange }: { prefix: string; value: JobFilters; options: FilterOptions; labels: Dictionary["jobs"]; onChange: (next: JobFilters) => void }) {
  return fields.map((field) => (
    <label key={field} className="field" htmlFor={`${prefix}-${field}`}>
      <span>{labels[field]}</span>
      <select
        id={`${prefix}-${field}`}
        className="input"
        value={value[field]}
        onChange={(event) => onChange({ ...value, [field]: event.target.value, page: 1 })}
      >
        <option value="">{labels.all}</option>
        {options[field].map((option) => (
          <option key={option.value} value={option.value}>{option.label}</option>
        ))}
      </select>
    </label>
  ));
}

/** Search, filters and sort. All state lives in the URL, so results are shareable. */
export function JobsBrowser({ basePath, filters, options, labels, resultsLabel, children }: Props) {
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [draft, setDraft] = useState(filters);
  const sheet = useRef<HTMLDialogElement>(null);
  const count = activeFilterCount(filters);

  function apply(next: JobFilters) {
    startTransition(() => router.push(`${basePath}${toQuery(next)}`, { scroll: false }));
  }

  function search(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const q = String(new FormData(event.currentTarget).get("q") ?? "").trim();
    apply({ ...filters, q, page: 1 });
  }

  function openSheet() {
    setDraft(filters);
    sheet.current?.showModal();
  }

  const clear = () => apply({ ...emptyFilters, sort: filters.sort });

  return (
    <div className="browser">
      <form className="search" role="search" action={basePath} onSubmit={search}>
        <label className="visually-hidden" htmlFor="job-search">{labels.searchLabel}</label>
        {/* The key resets the box when the URL changes, for example with Back. */}
        <input key={filters.q} id="job-search" className="input" type="search" name="q" maxLength={100} defaultValue={filters.q} placeholder={labels.searchPlaceholder} />
        <button className="button" type="submit">
          <Icon name="search" />
          <span>{labels.search}</span>
        </button>
      </form>

      <aside className="filters" aria-label={labels.filters}>
        <FilterFields prefix="side" value={filters} options={options} labels={labels} onChange={apply} />
        {(count > 0 || filters.q) && (
          <button className="text-button" type="button" onClick={clear}>{labels.clear}</button>
        )}
      </aside>

      <section className="results" aria-busy={pending}>
        <div className="results__bar">
          <p role="status">{resultsLabel}</p>
          <div className="results__actions">
            <button className="chip filters-toggle" type="button" onClick={openSheet} aria-haspopup="dialog">
              <Icon name="filter" />
              {labels.filters}
              {count > 0 && <span className="badge">{count}</span>}
            </button>
            <label className="sort">
              <span className="visually-hidden">{labels.sort}</span>
              <select className="input" value={filters.sort} onChange={(event) => apply({ ...filters, sort: event.target.value === "closing" ? "closing" : "newest", page: 1 })}>
                <option value="newest">{labels.newest}</option>
                <option value="closing">{labels.closing}</option>
              </select>
            </label>
          </div>
        </div>
        {pending && <div className="progress" role="progressbar" aria-label={labels.loading} />}
        {children}
      </section>

      <dialog ref={sheet} className="sheet" aria-label={labels.filters}>
        <div className="sheet__handle" aria-hidden="true" />
        <div className="sheet__head">
          <h2>{labels.filters}</h2>
          <button className="icon-button" type="button" onClick={() => sheet.current?.close()} aria-label={labels.close}>
            <Icon name="close" />
          </button>
        </div>
        <FilterFields prefix="sheet" value={draft} options={options} labels={labels} onChange={setDraft} />
        <div className="sheet__actions">
          <button className="button button--outline" type="button" onClick={() => setDraft({ ...emptyFilters, q: draft.q, sort: draft.sort })}>{labels.clear}</button>
          <button className="button" type="button" onClick={() => { sheet.current?.close(); apply(draft); }}>{labels.showResults}</button>
        </div>
      </dialog>
    </div>
  );
}
