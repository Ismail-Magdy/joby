# Environment variables

Never commit real values. **Secret** values must never appear in the website's
browser bundle, the dashboard or the mobile app.

## API (`apps/api/.dev.vars` locally; Cloudflare in production)

| Variable | Secret | Where in production | Meaning |
|---|---|---|---|
| `ENVIRONMENT` | no | `wrangler.jsonc` (`production`) | `development` only locally |
| `DEV_LOGIN` | no | never set | Email-only sign-in on localhost |
| `ADMIN_ORIGINS` | no | `wrangler.jsonc` | Dashboard origins allowed by CORS, comma separated |
| `GOOGLE_CLIENT_ID` | no | `wrangler.jsonc` | OAuth web client id |
| `WEB_API_SECRET` | **yes** | `wrangler secret put` | Shared with the website |
| `INGEST_SECRET` | **yes** | `wrangler secret put` | Shared with the collector |

## Website (`apps/web/.env.local` locally)

| Variable | Secret | Meaning |
|---|---|---|
| `API_URL` | no | Address of the API |
| `SITE_URL` | no | Public address of the site, used in share links |
| `WEB_API_SECRET` | **yes** | Same as the API's |
| `GOOGLE_PLAY_URL` | no | Empty shows "coming soon" |

None is prefixed `NEXT_PUBLIC_`: all are read on the server. In production set
`SITE_URL`, `API_URL`, `GOOGLE_PLAY_URL` in `apps/web/wrangler.jsonc` and also
for the build, and `WEB_API_SECRET` with `wrangler secret put`.

## Dashboard (`apps/admin/env/*.json`, compiled into public JavaScript)

| Variable | Meaning |
|---|---|
| `API_URL` | Address of the API |
| `GOOGLE_CLIENT_ID` | Same as the API's |
| `DEV_SIGN_IN` | `true` locally only |

## Collector (`apps/collector/.env`)

| Variable | Secret | Meaning |
|---|---|---|
| `API_URL` | no | Address of the API |
| `INGEST_SECRET` | **yes** | Same as the API's |
| `OLLAMA_URL`, `OLLAMA_MODEL` | no | Local translation; empty model skips it |
| `COLLECT_LOCATIONS`, `MAX_PER_SOURCE` | no | Filters |

## Mobile (`apps/mobile/.env`, unchanged)

`SUPABASE_URL` and `SUPABASE_ANON_KEY` of the mobile app's own backend. The web
platform does not read them. Never put a service role key here.
