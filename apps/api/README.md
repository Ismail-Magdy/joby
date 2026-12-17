# JOBY Web API

The backend of the website and the admin dashboard: a Cloudflare Worker (Hono,
TypeScript) with a D1 (SQLite) database and KV for company logos. It shares
nothing with the mobile app or its backend.

## Run locally

Needs Node 22.18 or newer. No Cloudflare account is needed.

```bash
npm ci
cp .dev.vars.example .dev.vars   # fill WEB_API_SECRET and INGEST_SECRET
npm run db:migrate
npm run admin:add -- you@example.com "Your Name"
npm run db:seed                  # optional invented jobs, local only
npm run dev                      # http://localhost:8787
```

Generate a secret with `openssl rand -hex 32`.

## Commands

| Command | What it does |
|---|---|
| `npm test` | Tests against a real local D1 and KV |
| `npm run typecheck` | TypeScript |
| `npm run build` | Bundles the Worker without deploying |
| `npm run db:migrate[:remote]` | Applies `migrations/` |
| `npm run admin:add -- email "Name" [--remote]` | First administrator |
| `npm run backup [-- --remote]` | Database and logos to `backups/` |
| `npm run restore -- <folder> [--remote]` | Into an empty migrated database |
| `npm run deploy` | Deploys. Read `docs/operations/DEPLOYMENT.md` first |

## Layout

- `src/routes`: one file per area. Every `/v1/admin` route passes `requireAdmin`.
- `src/lib`: validation, errors, limits, audit, text, time.
- `migrations`: the schema. Add a new file for each change; never edit an
  applied one.

See `docs/api/API_REFERENCE.md` and `docs/architecture/DATABASE.md`.
