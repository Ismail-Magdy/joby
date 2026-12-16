import type { ReactNode } from "react";

import { Icon, type IconName } from "./icon";

/** Shared layout for empty, error and not-found states. */
export function StatusMessage({ title, body, icon = "jobs", children }: { title: string; body: string; icon?: IconName; children?: ReactNode }) {
  return (
    <section className="status">
      <span className="status__icon">
        <Icon name={icon} />
      </span>
      <h2>{title}</h2>
      <p>{body}</p>
      {children}
    </section>
  );
}
