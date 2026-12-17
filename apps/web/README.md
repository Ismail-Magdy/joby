# JOBY Public Web

Next.js (App Router, TypeScript) website for browsing, searching and sharing
jobs, in English and Arabic (`/ar`). All data comes from the JOBY Web API.

## Run

Start `apps/api` first. Needs Node 22.18 or newer.

```bash
npm ci
cp .env.example .env.local
npm run dev        # http://localhost:3000
```

## Commands

| Command | What it does |
|---|---|
| `npm run lint`, `typecheck`, `test`, `build` | Checks |
| `npm run cf:build` | Cloudflare Workers build |
| `npm run cf:preview` | Runs that build locally (needs `.dev.vars` like `.env.example`) |
| `npm run cf:deploy` | Deploys. Read `docs/operations/DEPLOYMENT.md` first |
| `python3 e2e/run.py` | Browser tests, see `docs/development/VERIFICATION.md` |

## Layout

`src/app` (routes), `src/features/<name>/{model,data,components}`, `src/shared`
(API access, i18n, config, components, design).

The browser never calls the API. Data access stays in `data` and `shared/api`,
which are server-only. Styles come from `src/shared/design`; `tokens.css` is
generated (`docs/design/DESIGN_SYSTEM.md`).
