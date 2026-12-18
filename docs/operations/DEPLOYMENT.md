# Deployment guide

**Nothing has been deployed.** Each step that creates an account, client or
public page is yours to do or approve. No step needs a card; stop if one is asked
for.

## Recommended: one command

After section 1 (accounts) and `cd apps/api && npx wrangler login`, from the
repository root:

```bash
node scripts/deploy.mjs --email you@gmail.com --name "Your Name" \
  --google-client-id <id>.apps.googleusercontent.com
```

It asks before creating anything, runs the checks, creates the database and the
logo store, deploys the API, website and dashboard, sets the website's API
secret, checks the live addresses and writes `deploy-report.log`. It is safe to
run again. Without `--google-client-id` nobody can sign in to the dashboard: run
it once, create the Google client with the dashboard address it prints, then run
it again with the id.

Sections 2 to 4 are the same steps by hand. The script does not set
`INGEST_SECRET`; set it when you start using the collector.

## Before

1. `bash scripts/verify.sh api collector web admin` one target at a time, all passing.
2. Read `FREE_TIER_LIMITS.md` and confirm the limits on the official pages.

## 1. Accounts (you)

- A free Cloudflare account. Choose your `workers.dev` subdomain.
- In Google Cloud Console: a project, the OAuth consent screen (External; only
  the basic email and profile scopes), then an **OAuth client id, type Web**.
  Authorized JavaScript origins: the dashboard address
  (`https://joby-admin.<you>.workers.dev`) and `http://localhost:8080`.
  Publish the consent screen, or add each administrator as a test user. The
  client secret is not used; do not copy it anywhere.

## 2. API

```bash
cd apps/api
npx wrangler login
npx wrangler d1 create joby-web            # copy database_id into wrangler.jsonc
npx wrangler kv namespace create LOGOS     # copy id into wrangler.jsonc
```

In `wrangler.jsonc` set `ADMIN_ORIGINS` to the dashboard address and
`GOOGLE_CLIENT_ID`. Then:

```bash
npm run db:migrate:remote
npm run deploy
npx wrangler secret put WEB_API_SECRET     # openssl rand -hex 32
npx wrangler secret put INGEST_SECRET      # a different one
npx wrangler secret put GEMINI_API_KEY     # optional: dashboard PDF import
npm run admin:add -- you@gmail.com "Your Name" --remote
curl https://joby-api.<you>.workers.dev/v1/health
```

Never set `DEV_LOGIN` or change `ENVIRONMENT` in production. Do not run
`db:seed` against production (it refuses `--remote`).

## 3. Website

In `apps/web/wrangler.jsonc` set `SITE_URL` (the website address), `API_URL` and
later `GOOGLE_PLAY_URL`. The download page is built ahead of time, so export the
same values for the build:

```bash
cd apps/web
# First move .env, .env.local, .env.production* and .dev.vars out of this folder.
export SITE_URL=https://joby-web.<you>.workers.dev API_URL=https://joby-api.<you>.workers.dev
npm run cf:deploy
npx wrangler secret put WEB_API_SECRET     # the API's value
curl https://joby-web.<you>.workers.dev/api/health
```

**Do not run `cf:deploy` while a local env file is in `apps/web`.** OpenNext
copies its values, secrets included, into the uploaded Worker.
`scripts/deploy.mjs` sets those files aside and checks the build output.

Then check the Workers CPU time graph. If requests fail with "exceeded CPU",
the website does not fit the free plan: see the architecture document.

## 4. Dashboard

```bash
cd apps/admin
cp env/production.example.json env/production.json   # API_URL and GOOGLE_CLIENT_ID
flutter build web --release --no-web-resources-cdn --dart-define-from-file=env/production.json
cd ../.. && node scripts/admin-headers.mjs
cd apps/api && npx wrangler deploy -c ../admin/wrangler.jsonc
```

## 5. After

- Sign in with Google, run the checklist in `../development/VERIFICATION.md`.
- Point the collector at the production API (`apps/collector/.env`).
- Take a first backup and schedule it (`BACKUP_RESTORE.md`).

## Monitoring

- Health: `/v1/health` (API and database), `/api/health` (website and API).
- Errors: Cloudflare dashboard, Workers, Logs. An API error reply carries an `id`
  to search for.
- There are no automatic alerts. Look at the health addresses and the usage
  graphs weekly, or use a free uptime checker that needs no card.

## Rolling back

`npx wrangler rollback` (in `apps/api` or `apps/web`) returns to the previous
version. Migrations are not rolled back by it: back up before applying one.

## Version number

The website footer, the dashboard sign-in page and the dashboard menu show
`v<VERSION>` and the deployment time (for example `v1.0.0` and `20261218.1245`).
The release number is the `VERSION` file at the repository root: change it by
hand for a release. The time is added by `scripts/deploy.mjs` on every
deployment, so each deployment shows a new value. Outside a deployment the
apps show `dev`.
