# Web platform: final architecture and system design

Implemented and tested locally. **Not deployed**: no account was created, no
payment data was entered and nothing was published.

Constraints: zero cost, no payment method, fully independent from the mobile app
(no shared database, authentication, credentials, storage or backend code).

## Components

```mermaid
flowchart LR
  V[Visitor] --> W[Website<br/>Next.js on Workers]
  A[Administrator] --> D[Dashboard<br/>Flutter Web, static files]
  A -. ID token .-> G[Google Sign-In]
  W -- server to server --> API[Web API<br/>Hono Worker]
  D -- bearer token --> API
  C[Collector<br/>on the team's Mac] -- ingest secret --> API
  C --> F[Public job feeds]
  C --> O[Ollama, local]
  API --> DB[(D1)]
  API --> KV[(KV logos)]
  CRON[Daily cron] --> API
```

| Part | Folder | Runs on |
|---|---|---|
| Website | `apps/web` | Cloudflare Workers through `@opennextjs/cloudflare` |
| Dashboard | `apps/admin` | Cloudflare static assets |
| API | `apps/api` | Cloudflare Workers |
| Database | `apps/api/migrations` | Cloudflare D1 (SQLite) |
| Logos | | Cloudflare KV |
| Collector | `apps/collector` | The team's computer |

The mobile app (`apps/mobile`, Supabase) is outside this system and unchanged.

## System design

- **One door to the data.** Only the API can reach the database, so every rule
  lives there, backed by database constraints and triggers.
- **Website.** Renders on the server and calls the API from the server, so the
  browser never talks to the API and holds no secret. Logos and analytics events
  pass through the website's own routes. Nothing is cached: a lock or a close
  applies to the next request.
- **Dashboard.** A static single-page app. Signs in with Google, then sends a
  short-lived session token in a header.
- **Locked jobs.** The API selects only card columns for them. Details never
  leave the database for a public request. See "Locked jobs" below.
- **Status and visibility are separate.** Stored status is `draft`, `published`
  or `archived`; `expired` is derived from the closing date (Africa/Cairo), so no
  scheduled job is needed to hide an expired listing.
- **Automation suggests, people publish.** The collector can only create
  candidates. A separate table, separate credential, no publish route.
- **Failure.** If a free limit is reached the API answers 503 and both clients
  show an error state. Nothing upgrades itself. If the Mac is off, only
  collection and translation wait.

## Locked jobs

| A visitor gets | A visitor never gets |
|---|---|
| Title (both languages), company name, logo | Description, requirements, salary, apply link, category, location, type, mode, level, dates |

A locked job also never matches a filter, is not ordered by its closing date, and
has generic share-preview text. Searching matches its title and company only.

This differs from one early requirement (social previews showing the
description): for locked jobs that would leak it.

## Product decisions made during implementation

Change any of them if you want something else.

| Topic | Behaviour |
|---|---|
| Deleting a used category | Refused until you choose where its jobs move |
| Expired or closed jobs | Disappear from the site; old links show "not available" |
| "Close" | Sets the closing date to yesterday (status becomes expired) |
| Location | Optional |
| Deleting jobs | Drafts only; others are archived |
| Company | A name and logo per job; jobs with the same name share the logo |
| Arabic fields | Optional; the site falls back to English |

## Trade-offs

- No database row security: a faulty route would not be caught by the database.
  Mitigated by one authorization middleware, column lists and security tests.
- Administrators need a Google account.
- D1 is SQLite. Moving to Postgres means adapting SQL.
- Workers Free allows little CPU per request. The website build fits the size
  limit (about 1.3 MB compressed against 3 MB) and runs locally on the Workers
  runtime, but **CPU time can only be measured after a deployment**. If it does
  not fit, host the website elsewhere (Netlify Free) and keep the rest.
- Without a custom domain the addresses end in `workers.dev`.
