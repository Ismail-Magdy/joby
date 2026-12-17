# Application boundaries

| App | Users | Backend | Reads | Writes |
| --- | --- | --- | --- | --- |
| Mobile | Seekers, companies | Its own (Supabase) | Own profiles, candidates | Own data |
| Admin | Administrators | Web API | Jobs, categories, analytics, activity log | Jobs, categories, administrators, sources |
| Public web | Anonymous | Web API | Public job data | Analytics events only |
| Collector | Scheduled script | Web API | Sources | Candidates only |

The mobile backend and the web backend share nothing.

## Shared code

- Flutter and Next.js share contracts (the API), not code.
- Create a package in `packages/` only when two Flutter apps need the same code
  and it does not depend on mobile-only plugins.

## Adding a feature

- **API:** a migration if needed, a route under `src/routes`, validation in
  `lib/validate.ts`, an audit entry for administrator changes, and tests.
- **Admin:** `lib/features/<name>/{data,domain,presentation}`, register in
  `core/di/injector.dart`, a fake in `test/fakes`, a route and ARB strings in
  both languages.
- **Web:** `src/features/<name>/{model,data,components}`; routes in
  `src/app/[locale]`; strings in both dictionaries. Data access imports
  `server-only`.
- **Mobile:** follow the existing `data / manager / presentation` layout.

## Web routing and sharing

`/jobs` is English and `/ar/jobs` Arabic. The share link is `/jobs?job=ID` (or
`/ar/jobs?job=ID`). The server renders Open Graph tags from the query string, so
crawlers see them without running scripts.
