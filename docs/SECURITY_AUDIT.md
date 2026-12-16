# Security audit: public website and admin dashboard

Scope: `apps/web`, `apps/admin` and repository hygiene, before any backend
integration. No database, Supabase policy or production data was touched.

## Action needed now

**A Gemini API key is in the Git history.** It was hard-coded in
`lib/features/users/ai/manager/ai_chat_cubit.dart` (added in `690a837`, the
feature was removed in `eb4bb1d`). The commit is on pushed branches, so removing
the file did not remove the key. Revoke it in Google AI Studio or Google Cloud
Console and review its usage and billing. Rewriting history is not needed once
the key is revoked, and was not done.

## Fixed: public website

Verified with unit tests, lint, type check, production build and browser tests.

| Area | Change |
| --- | --- |
| XSS | Per-request nonce Content Security Policy with `strict-dynamic`, no `unsafe-eval` in production. Descriptions are parsed into data, never HTML. |
| Headers | `nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy`, `Permissions-Policy`, `COOP`, HSTS. |
| External links | Apply links must be `https` or `mailto` without embedded credentials; logos must be `https`. Unsafe values are dropped on the server. |
| Input | Category and location filters accept known values only. |
| Events endpoint | `POST /api/events`: same-origin, JSON only, 512 byte limit, strict schema, rate limited. It stores nothing yet. |
| Secrets | The server refuses to start with a secret (service role) key in `SUPABASE_ANON_KEY`. No server setting names appear in the client bundle. |
| Locked jobs | Details are not part of the public type and are not in the server response. |
| Open redirect | The locale redirect was probed with `//`, encoded slashes and backslashes; it stays on the site. |

## Fixed: admin dashboard

These are client-side protections for a dashboard that still runs on sample data.
**Run `flutter analyze`, `flutter test` and a web build before relying on them.**

- Sample reads and writes require a signed-in administrator.
- Release builds refuse the sample sign-in unless built with `ALLOW_DEMO=true`.
- A secret key in the configuration stops the app from starting.
- Five failed sign-ins pause sign-in for a minute.
- Sessions expire after 8 hours, and after 30 minutes without input.
- Logo upload accepts PNG, JPEG and WebP by content, up to 1 MB and 2048 px.
- `apps/admin/security-headers.json` lists the headers a host must send;
  `scripts/serve-admin.mjs` applies them locally.

## Needs the backend or database

Nothing below can be enforced by a client.

1. **Admin authorization**: an administrator role checked by Row Level Security
   or server functions on every table and action. UI and route guards are not
   authorization.
2. **Admin invitations**: a server function holding the service role key;
   single-use, expiring links; no public sign-up path to the role.
3. **Last active administrator**: a database constraint or transaction.
4. **Locked jobs**: a view or function that does not return restricted columns
   to the anonymous role.
5. **Publishing**: server-side validation; automated suggestions can never
   publish themselves.
6. **Logo storage**: bucket policies for administrator-only writes, size and MIME
   limits, and server-side re-encoding.
7. **Apply URLs**: validate on write as well as on read.
8. **Rate limiting**: the current limiter is per server instance. Page and search
   requests need a limit at the host or CDN.
9. **Sessions**: Supabase Auth with refresh token rotation and sign-out
   everywhere; multi-factor authentication is recommended for administrators.
10. **Audit log**: written by the database, append-only.
11. **Existing schema and RLS policies have not been reviewed.** The anon key is
    in the Git history; that is acceptable only if every policy is correct.

## Found in the mobile app and repository (not changed)

- The Android release build is signed with the debug key
  (`apps/mobile/android/app/build.gradle.kts`). It needs a real upload key
  before publishing.
- `apps/mobile/android/build/reports/problems/problems-report.html` is tracked
  and is a build artifact.
- `google-services.json` and `firebase_options.dart` are tracked. These keys are
  identifiers by design; restrict them by package and SHA in Google Cloud.

## Dependencies

`npm audit` for the website: 0 known vulnerabilities (production and
development). Dart and Flutter packages were not checked for advisories: no tool
for that was available. `flutter pub outdated` shows upgrades, not advisories.
