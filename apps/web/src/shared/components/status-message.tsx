import type { ReactNode } from "react";

import { Icon, type IconName } from "./icon";

/** Shared layout for empty, error and not-found states. */
type Props = {
  title: string;
  body: string;
  icon?: IconName;
  /** `h1` when the message is the whole page. */
  heading?: "h1" | "h2";
  children?: ReactNode;
};

export function StatusMessage({ title, body, icon = "jobs", heading: Heading = "h2", children }: Props) {
  return (
    <section className="status">
      <span className="status__icon">
        <Icon name={icon} />
      </span>
      <Heading>{title}</Heading>
      <p>{body}</p>
      {children}
    </section>
  );
}
