# Security audit: public website and admin dashboard

Scope: the web platform (`apps/api`, `apps/web`, `apps/admin`, `apps/collector`)
and repository hygiene. No production system or data was touched.

## Action needed now

**A Gemini API key is in the Git history.** It was hard-coded in
`lib/features/users/ai/manager/ai_chat_cubit.dart` (added in `690a837`, the
feature was removed in `eb4bb1d`). The commit is on pushed branches, so removing
the file did not remove the key. Revoke it in Google AI Studio or Google Cloud
Console and review its usage and billing. Rewriting history is not needed once
the key is revoked, and was not done.

## Reviewed and verified

Design decisions are in `security/AUTH_AND_SECURITY.md`. "Test" means an
automated test fails if the protection is removed.

| Area | Result | Verified by |
| --- | --- | --- |
| Authentication | Google ID token checked for signature, audience, issuer, expiry and verified email; allow-list; account binding | API tests with locally signed tokens. **Not yet with a real Google account** |
| Authorization | Every administrator route refuses missing, forged, expired and idle sessions, and removed administrators | API tests |
| Locked jobs | No details in public list, search, filter, single job or page HTML | API and browser tests |
| Collector credential | Cannot read or write jobs or publish | API and collector tests |
| Last administrator, publish completeness, append-only log | Enforced by database triggers | API tests |
| Input and injection | Strict schemas, bound parameters, size limits | API tests |
| Uploads | Content-checked PNG, JPEG, WebP up to 1 MB | API tests |
| Links and redirects | `https`/`mailto` only, no credentials | API and website tests |
| XSS and headers | Nonce CSP, security headers | Website browser tests (no console errors) |
| CSRF and CORS | No cookies; only listed origins | API tests |
| Secrets | None in the repository or client code; local secret files ignored by Git | Search of the sources |
| Dashboard | Same rules enforced by the API | **Dashboard code not compiled or tested where it was written** |

## Found and fixed during the review

- A flood of requests could spend the free plan's daily database writes through
  the rate limiter. An in-memory check now runs first.
- Per-job totals in the dashboard would have scanned all analytics rows for every
  job. An index was added.

## Accepted limitations

See the end of `security/AUTH_AND_SECURITY.md`. Also untested until deployment:
behaviour behind Cloudflare and its limits.

## Found in the mobile app and repository (not changed)

- The Android release build is signed with the debug key
  (`apps/mobile/android/app/build.gradle.kts`). It needs a real upload key
  before publishing.
- `apps/mobile/android/build/reports/problems/problems-report.html` is tracked
  and is a build artifact.
- `google-services.json` and `firebase_options.dart` are tracked. These keys are
  identifiers by design; restrict them by package and SHA in Google Cloud.

## Dependencies

`npm audit` for the API, collector and website: 0 known vulnerabilities (the
website pins `terser` to a fixed version through `overrides`). Dart and Flutter
packages were not checked for advisories: no tool for that was available.
