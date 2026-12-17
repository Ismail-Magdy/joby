# Local setup, from scratch

Everything runs on your computer. No online account is needed.

## Tools

| Tool | Version | Needed for |
|---|---|---|
| Node | 22.18 or newer | API, website, collector |
| Flutter | 3.47 or newer | Dashboard, mobile |
| Chrome | any recent | Dashboard |
| Ollama | optional | Arabic translation |

## Quick setup

From the repository root, once:

```bash
bash scripts/setup-local.sh you@example.com "Your Name"
```

It does the installing, settings files and database steps below. Then only start
each app: `npm run dev` in `apps/api` and `apps/web`, and the `flutter run`
command for the dashboard.

## 1. API (terminal 1)

```bash
cd apps/api
npm ci
cp .dev.vars.example .dev.vars
```

Put two different secrets (`openssl rand -hex 32`) in `.dev.vars` as
`WEB_API_SECRET` and `INGEST_SECRET`. Then:

```bash
npm run db:migrate
npm run admin:add -- you@example.com "Your Name"
npm run db:seed      # optional invented jobs
npm run dev          # http://localhost:8787
```

## 2. Website (terminal 2)

```bash
cd apps/web
npm ci
cp .env.example .env.local   # set WEB_API_SECRET to the same value
npm run dev                  # http://localhost:3000, Arabic at /ar
```

## 3. Dashboard (terminal 3)

```bash
cd apps/admin
cp env/example.json env/local.json   # once
flutter pub get
flutter run -d chrome --web-port 8080 --dart-define-from-file=env/local.json
```

Sign in with the address you added, using "Sign in (development)". This button
works only against a local development API. For Google sign-in locally, create an
OAuth client (see `docs/operations/DEPLOYMENT.md`), add `http://localhost:8080`
as an authorized origin, and put its id in `env/local.json` and `.dev.vars`.

## 4. Collector (optional)

See `apps/collector/README.md`.

## Mobile app

Unchanged and separate: `cd apps/mobile`, create `.env` there, then
`flutter pub get && flutter run`. It talks to its own live backend, so use test
accounts.

## External drive

macOS metadata files (`._*`) can appear next to new files and break tooling.
`scripts/verify.sh` removes them from `apps/` and `packages/`; by hand, run
`dot_clean -m apps packages`.
