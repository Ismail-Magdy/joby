# Application Boundaries

| App | Users | Reads | Writes |
| --- | --- | --- | --- |
| Mobile | Seekers, companies | Own profiles, candidates | Own data |
| Admin | Administrators | Jobs, categories, analytics, audit logs | Jobs, categories, admins |
| Public web | Anonymous | Public job data | Analytics events only |

Apps never call each other. Supabase is the only shared runtime dependency, and
the database is the only place authorization is enforced.

## Shared code

- Flutter and Next.js share contracts (schema, RPC names, event names), not code.
- Create a package in `packages/` only when two Flutter apps need the same code
  and it does not depend on mobile-only plugins.

## Backend (recommendation, not approved)

**Use the existing Supabase project for production**, with additive migrations,
and a separate local or staging project to develop them. Jobs can then reference
real companies and there is one identity system. The cost: a bad migration or
policy can affect mobile users, so dump the schema and review section 5 of the
audit first. A separate project isolates that risk but duplicates companies and
identities.

Design constraints for when it is built:

- **Admins:** a dedicated table that clients cannot write, checked by an
  `is_admin()` function in every admin policy. Accounts are created by an Edge
  Function that holds the service role key and verifies the caller is an admin.
  A database trigger prevents removing the last admin, safe under concurrency.
- **Locked jobs:** RLS filters rows, not columns. Anonymous users get no direct
  `select` on the jobs table; they read through an RPC or view that returns null
  for restricted fields, including rich-text images.
- **Status and visibility** are separate columns. Public queries filter on
  `status = published` **and** `expires_at > now()`, so an expired job
  disappears even before a scheduled job updates its status.
- **Job company:** nullable reference to `companies`, or external name and logo,
  with a check constraint requiring exactly one.
- **Audit logs:** written by triggers or server functions; no client update or delete.
- **Analytics:** one event per user interaction, inserted through a
  rate-limited function; clients cannot read events.

Candidate entities (to design after the schema dump): `jobs`, `job_categories`,
admin membership, `audit_logs`, `job_analytics_events`.

## Adding a feature

- **Admin:** `lib/features/<name>/{data,domain,presentation}`, register in
  `core/di/injector.dart`, add a route and ARB strings in both languages.
- **Web:** `src/features/<name>/{model,data,components}`; routes in
  `src/app/[locale]`; strings in both dictionaries. Data access stays in `data`
  and imports `server-only`.
- **Mobile:** follow the existing `data / manager / presentation` layout.
- **Database:** a new file in `supabase/migrations/`, reviewed and tried on a
  non-production project first.

## Web routing and sharing

`/jobs` is English and `/ar/jobs` Arabic. The share link is `/jobs?job=ID` (or
`/ar/jobs?job=ID`). The server renders Open Graph tags from the query string, so
crawlers see them without running scripts; the modal (not built yet) opens over
the listing from the same parameter.
