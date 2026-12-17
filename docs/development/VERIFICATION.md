# Testing guide

## Everything at once

```bash
git status --short -uall > verify-before.log
bash scripts/verify.sh all 2>&1 | tee verify-all.log
git status --short -uall > verify-after.log
```

Single targets: `design`, `api`, `collector`, `web`, `admin`, `mobile`.

## What is covered

| Part | Command | Covers |
|---|---|---|
| API | `npm test` in `apps/api` | Migrations, database rules, every route, sign-in and token checks, authorization on each admin route, locked-data exposure, limits, uploads, ingestion |
| Collector | `npm test` in `apps/collector` | Feed parsing, classification, translation checks, and one run against the real API |
| Website | `npm run lint`, `typecheck`, `test`, `build` | Rules and mapping |
| Website in a browser | see below | Listing, filters, search, share, apply, locked, Arabic, sizes, accessibility, publish then lock then close |
| Dashboard | `flutter analyze`, `flutter test` | Rules, screens with in-memory data, API client and mapping |

API tests use a throwaway local D1 and KV; they never touch your local data.

## Browser test

Needs Python with `playwright` (`pip install playwright && playwright install
chromium`) and `axe-core` from `npm ci`. Start the API on an **empty** local
database that was just seeded and has the administrator the script expects (see
the top of `apps/web/e2e/run.py`), start the website, then:

```bash
cd apps/web
WEB_URL=http://localhost:3000 API_URL=http://localhost:8787 python3 e2e/run.py
```

## Not covered

- No automated browser test drives the Flutter dashboard. Use the checklist below.
- Google Sign-In with a real account: needs your OAuth client.
- Behaviour and limits on real Cloudflare.

## Dashboard checklist

- [ ] Sign in; refresh the page and stay signed in; sign out
- [ ] Create a draft, preview, publish; see it on the website
- [ ] Lock it: the website shows the locked card, no details
- [ ] Unlock, close, republish, archive, restore
- [ ] Upload a logo; see it on the website
- [ ] Add, edit and delete a category in use (choose where jobs move)
- [ ] Add and remove an administrator; the last one cannot be removed
- [ ] Review queue: approve, reject, reopen, delete
- [ ] Analytics ranges; activity log
- [ ] Arabic: layout is right to left
- [ ] Stop the API: screens show an error and recover on retry

## Mobile

The mobile app has no tests. After building, smoke test with test accounts:
launch, sign in, seeker and company home, uploads, map. It talks to its live
backend.
