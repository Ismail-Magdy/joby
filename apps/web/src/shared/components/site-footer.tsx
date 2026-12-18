import Link from "next/link";

import type { Locale } from "@/shared/i18n/config";
import type { Dictionary } from "@/shared/i18n/dictionaries/en";
import { localizedPath } from "@/shared/i18n/routing";

import { Icon } from "./icon";

// Public profile pages of the people who built JOBY.
const people = [
  { key: "owner", href: "https://www.linkedin.com/in/menna-elwan/" },
  { key: "collaborator", href: "https://www.linkedin.com/in/ismailmagdy021/" },
] as const;

export function SiteFooter({ locale, dictionary }: { locale: Locale; dictionary: Dictionary }) {
  const { footer } = dictionary;
  const year = new Date().getFullYear();

  return (
    <footer className="site-footer">
      <div className="container site-footer__inner">
        <div className="site-footer__brand">
          <strong>{footer.rights}</strong>
          <span>{footer.tagline}</span>
          <Link className="site-footer__feedback" href={localizedPath("/feedback", locale)}>
            <Icon name="support" />
            {footer.feedback}
          </Link>
        </div>
        <ul className="site-footer__people">
          {people.map(({ key, href }) => {
            const name = key === "owner" ? footer.owner : footer.collaboratorName;
            return (
              <li key={key}>
                <a className="person-link" href={href} target="_blank" rel="noopener noreferrer" aria-label={`${name}, ${footer.linkedin}`}>
                  <span className="person-link__icon"><Icon name="linkedin" /></span>
                  <span className="person-link__text">
                    <span className="person-link__name">{name}</span>
                    <span className="person-link__role">{key === "owner" ? footer.linkedin : `${footer.collaborator} · ${footer.linkedin}`}</span>
                  </span>
                </a>
              </li>
            );
          })}
        </ul>
        <p className="site-footer__legal">
          <span>© {year} {footer.owner}. {footer.copyright}</span>
          <small className="build-version" dir="ltr">v{process.env.NEXT_PUBLIC_APP_VERSION ?? "dev"}</small>
        </p>
      </div>
    </footer>
  );
}
