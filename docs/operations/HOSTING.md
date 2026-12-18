# Hosting

How to host the public website (Next.js) and the administration dashboard
(Flutter Web) at no cost and without a payment card.

**Status:** prepared locally. No account was created, nothing was connected to
GitHub and nothing is deployed.

> **Plan figures and terms below are unverified.** They come from general
> knowledge up to mid 2026; the official pages could not be opened while writing.
> Check the links in "Sources to check" before creating an account.

## 1. Platform comparison

| Platform | Free allowance | Builds | Fits the website? | Fits the dashboard? | Watch out for |
|---|---|---|---|---|---|
| **Cloudflare Workers** (with static assets) | 100,000 dynamic requests a day; static files unlimited; 10 ms CPU a request; 3 MB compressed code | Workers Builds 3,000 minutes a month | Yes, through OpenNext | Yes | CPU limit for server rendering |
| Cloudflare Pages | Unlimited static traffic; 20,000 files, 25 MB each | 500 builds a month | No: full server rendering needs Workers | Yes | Cloudflare steers new projects to Workers |
| Vercel Hobby | About 100 GB transfer a month | About 6,000 minutes a month, 100 deployments a day | Yes, natively | Yes | **Non-commercial use only**; limits on private and organization repositories |
| Netlify Free | 300 credits a month, spent by deploys and traffic | Each production deploy costs credits | Yes | Yes | The site is paused when credits run out |
| GitHub Pages | 1 GB site, about 100 GB a month | About 10 an hour | No: static only | Partly | Private repositories need a paid plan; no custom headers |
| Firebase Hosting (Spark) | 10 GB storage, about 360 MB a day | None built in | No: server rendering needs the Blaze plan (card) | Yes | Small daily transfer |
| Render (free) | Static sites free; free servers sleep when idle | Limited minutes | Slow first request after sleeping | Yes | Check whether it asks for a card |

Excluded: AWS, Azure and Google Cloud products that require a card, and any
plan with a trial period or automatic overage billing.

| Feature | Cloudflare | Vercel | Netlify | GitHub Pages | Firebase |
|---|---|---|---|---|---|
| HTTPS certificate | Automatic | Automatic | Automatic | Automatic | Automatic |
| Own domain on the free plan | Yes | Yes | Yes | Yes | Yes |
| Free subdomain | `*.workers.dev`, `*.pages.dev` | `*.vercel.app` | `*.netlify.app` | `*.github.io` | `*.web.app` |
| Deploy from GitHub | Workers Builds, Pages, or Actions | Built in | Built in | Actions | Actions |

Reliability: all are established providers, but **free plans carry no uptime
guarantee**. None was measured here.

## 2. Recommendation

**Both applications on Cloudflare**, next to the API:

| App | Product | Address (example, not checked for availability) |
|---|---|---|
| Website | Worker through `@opennextjs/cloudflare` | `joby-web.<account>.workers.dev` |
| Dashboard | Worker with static assets only | `joby-admin.<account>.workers.dev` |
| API | Worker, D1, KV (already designed this way) | `joby-api.<account>.workers.dev` |

Why:

- The backend already uses Workers, D1 and KV, so there is one account and one
  set of commands, and no architecture change.
- No card is needed for Workers, D1 or KV on the free plan. **Do not enable R2
  or Workers Paid.** Over a limit, requests fail; nothing is billed.
- Commercial use is allowed, which rules out Vercel Hobby for a job platform
  that is or may become a business.
- Static traffic of the dashboard does not use the daily request allowance.

The one real risk is the 10 ms CPU limit for server-rendered pages. It can only
be measured after a deployment. **Fallback:** host only the website on Netlify
Free and keep the API and dashboard where they are. The website identifies
visitors (for analytics rate limits) by Cloudflare's header and otherwise by
`X-Forwarded-For`; check that the other host sets it reliably.

`joby.pages.dev` style names are possible for the dashboard (Pages), but not for
the website, so both use Workers for consistency.

## 3. Architecture

```mermaid
flowchart LR
  V[Visitor] -->|HTTPS| W[joby-web Worker]
  A[Administrator] -->|HTTPS| D[joby-admin static files]
  A -. sign in .-> G[Google]
  W -->|server to server, WEB_API_SECRET| API[joby-api Worker]
  D -->|browser, CORS, session token| API
  API --> DB[(D1)]
  API --> KV[(KV)]
  M[Mobile app and its backend: not part of this]
```

- The website and dashboard are separate Workers with separate addresses and
  deployments.
- **CORS:** only the dashboard calls the API from a browser. `ADMIN_ORIGINS` in
  `apps/api/wrangler.jsonc` must be its exact origin, without a trailing slash.
  Preview addresses are refused on purpose.
- **Authentication:** bearer tokens, no cookies, so separate subdomains work.
  Google needs the dashboard origin under "Authorized JavaScript origins".
- **Routing and refresh:** the dashboard uses Flutter's default hash addresses
  (`/#/jobs`), so a refresh always loads `index.html`. The host is also set to
  answer unknown paths with `index.html`.

### Next.js compatibility

| Used by the website | On Workers |
|---|---|
| App Router with server rendering | Supported by OpenNext |
| `proxy.ts` (per-request CSP nonce) | Ran correctly in the local Workers runtime |
| Route handlers (events, logos, health) | Supported |
| Open Graph metadata from the query string | Server rendered |
| Image optimization, incremental regeneration | Not used |

The Workers build was tested **locally** (45 of 45 browser checks, about 1.3 MB
compressed). It was not tested on Cloudflare itself.

## 4. Domains

| Kind | Cost | Notes |
|---|---|---|
| Free hosting subdomain (`*.workers.dev`) | 0 | Recommended now. The account part is chosen once |
| Free custom domain | 0 | No dependable option. Free subdomain services have manual approval, conditions, or are meant for personal projects |
| Paid domain on free hosting (`example.com`) | Yearly fee, card needed | Optional, later. Hosting stays free; the domain does not |

A custom domain is **not** included with free hosting. Check trademark conflicts
before choosing a name.

## 5. Deployment

Do the API first: `DEPLOYMENT.md`, steps 1 and 2 (account, Google client,
database, secrets, first administrator). Then:

### Once

1. In `apps/api/wrangler.jsonc`: `ADMIN_ORIGINS` (dashboard address) and
   `GOOGLE_CLIENT_ID`; deploy the API.
2. In `apps/web/wrangler.jsonc`: `SITE_URL`, `API_URL`, `GOOGLE_PLAY_URL`.
   These are public values and can be committed.
3. Review `git status`. Commit and merge **to `master`**: GitHub shows the "Run
   workflow" button only for workflows on the default branch.
4. In the GitHub repository (the owner must do this): Settings, Secrets and
   variables, Actions. Add the values in section 6.
5. Cloudflare: create an API token from the "Edit Cloudflare Workers" template,
   limited to your account.
6. GitHub, Actions: run **Deploy website**, then **Deploy dashboard**.
7. Once, from your computer:
   `cd apps/web && npx wrangler secret put WEB_API_SECRET` (the API's value).

### Every release

Merge, then press **Run workflow** for the app that changed. Pushing never
deploys. Each workflow runs the checks first and stops if one fails.

### Build settings

| App | Build | Output | Deploy |
|---|---|---|---|
| Website | `npm ci && npm run cf:build` in `apps/web` | `.open-next/` | `opennextjs-cloudflare deploy` |
| Dashboard | `flutter build web --release --no-web-resources-cdn --dart-define-from-file=env/production.json`, then `node scripts/admin-headers.mjs` | `apps/admin/build/web` | `wrangler deploy -c ../admin/wrangler.jsonc` |

### Without GitHub

The same result from your computer, with no token stored anywhere:
`node scripts/deploy.mjs` (see `DEPLOYMENT.md`). This is the simplest choice for
the first release, and it replaces steps 1 to 7 above. Avoid a manual
`npm run cf:deploy` on a computer that has `apps/web/.env.local`: the build would
upload its values.

Cloudflare's own Git integration (Workers Builds) is another option for the
website. It gives Cloudflare access to the repository and deploys on push by
default; it has no Flutter installed, which is why both use GitHub Actions here.
Actions includes free minutes for private repositories (about 2,000 a month);
keep the spending limit at 0.

## 6. Environment variables

| Where | Name | Secret | Value |
|---|---|---|---|
| GitHub secret | `CLOUDFLARE_API_TOKEN` | **yes** | Token from step 5 |
| GitHub secret | `CLOUDFLARE_ACCOUNT_ID` | no, kept with it | Cloudflare dashboard |
| GitHub variable | `API_URL` | no | API address, for the dashboard |
| GitHub variable | `GOOGLE_CLIENT_ID` | no | OAuth web client id |
| `apps/web/wrangler.jsonc` | `SITE_URL`, `API_URL`, `GOOGLE_PLAY_URL` | no | Website settings |
| `apps/api/wrangler.jsonc` | `ADMIN_ORIGINS`, `GOOGLE_CLIENT_ID` | no | API settings |
| Cloudflare secret (API) | `WEB_API_SECRET`, `INGEST_SECRET`, `GEMINI_API_KEY` (optional) | **yes** | Random, 64 hex characters |
| Cloudflare secret (website) | `WEB_API_SECRET` | **yes** | Same as the API's |

No `.env`, `.dev.vars` or `env/*.json` with real values goes to GitHub. Never
set `DEV_LOGIN` or `DEV_SIGN_IN` in production. Use fresh secrets, not the local
ones.

## 7. Limitations and risks

| Risk | Effect | What to do |
|---|---|---|
| CPU limit on server rendering | Website errors | Watch the CPU graph; use the fallback above |
| Daily request or database limits | Errors until 00:00 UTC | `FREE_TIER_LIMITS.md` |
| Free terms change | Feature removed or limited | Re-check yearly; keep backups |
| A flood of traffic | Uses up the daily allowance | Accepted on the free plan |
| Leaked API token | Someone can change your Workers | Delete it in Cloudflare and create another |
| Repository collaborators | Anyone who can run workflows can deploy | Limit write access |
| Dashboard address is public | Anyone can load the page | The API refuses everyone not on the allow-list |
| Workflows never run yet | First run may fail | Read the log; nothing is published if a step fails |
| Dashboard tests not yet passed | The dashboard workflow stops at the check step | Fix before the first release |

## 8. Rollback

A failed workflow or `wrangler deploy` leaves the previous version live. For a
release that deployed but misbehaves:

```bash
cd apps/api
npx wrangler rollback --name joby-web
npx wrangler rollback --name joby-admin
npx wrangler rollback --name joby-api
```

Or in the Cloudflare dashboard: the Worker, Deployments, Rollback. Then fix or
revert the commit, so the next deployment does not bring the problem back.

Database migrations are **not** undone by a rollback. Back up first
(`BACKUP_RESTORE.md`), and keep migrations compatible with the previous version.

After any rollback: `/v1/health`, `/api/health`, sign in, open one job.

## Sources to check

- <https://developers.cloudflare.com/workers/platform/limits/>
- <https://developers.cloudflare.com/workers/static-assets/>
- <https://developers.cloudflare.com/pages/platform/limits/>
- <https://developers.cloudflare.com/workers/ci-cd/builds/limits-and-pricing/>
- <https://vercel.com/docs/limits/fair-use-guidelines>
- <https://www.netlify.com/pricing/>
- <https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits>
- <https://firebase.google.com/docs/hosting/usage-quotas-pricing>
- <https://render.com/docs/free>
- <https://docs.github.com/en/billing/concepts/product-billing/github-actions>
