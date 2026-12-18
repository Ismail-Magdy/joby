# API reference

Base: `http://localhost:8787` locally. JSON in and out (`Content-Type:
application/json`), except logo upload. Unknown body fields are rejected.

## Errors

`{ "error": "code", "fields": ["..."] }` with the matching status. Server errors
add an `id` that appears in the logs; no internal details are returned.

| Status | Codes |
|---|---|
| 401 | `unauthorized` |
| 403 | `not_an_admin` |
| 404 | `not_found` |
| 409 | `duplicate`, `wrong_state`, `archived`, `last_admin`, `not_draft`, `category_in_use` |
| 413 / 415 | `too_large`, `unsupported_type` |
| 422 | `invalid`, `incomplete` |
| 429 | `rate_limited` |
| 500 / 503 | `server_error`, `over_capacity`, `google_not_configured` |

## Health

`GET /v1/health` returns `{ "ok": true }` when the database answers.

## Public (no authentication)

| Route | Notes |
|---|---|
| `GET /v1/public/reference` | Active categories and locations |
| `GET /v1/public/jobs` | `q`, `category`, `location`, `type`, `mode`, `level`, `sort=latest\|closing`, `page`. 8 per page. Returns `items`, `total`, `page`, `pageCount` |
| `GET /v1/public/jobs/:id` | `{ job }`, or 404 for drafts, expired, archived and unknown ids |
| `GET /v1/public/logos/:key` | Image bytes |
| `POST /v1/public/events` | `{ event, jobId }`, events `job_card_click`, `job_details_view`, `locked_job_click`, `apply_now_click`. 60 a minute per visitor |
| `POST /v1/public/feedback` | `{ kind: complaint\|suggestion\|other, message (10-2000), name?, contact?, locale }`. 204. 3 an hour per visitor and 200 a day in total. The website sends it through its own `/api/feedback`, which adds a honeypot and a same-origin check |

A locked item holds only `id`, `titleEn`, `titleAr`, `companyName`, `logoKey`,
`visibility`.

## Authentication

| Route | Notes |
|---|---|
| `POST /v1/auth/google` | `{ idToken }` returns `{ token, expiresAt, admin }`. 10 a minute per address |
| `POST /v1/auth/dev` | `{ email }`. Exists only in development on localhost |
| `GET /v1/auth/me` | Current administrator |
| `POST /v1/auth/logout` | Ends the session |

## Administrator (`Authorization: Bearer <token>`)

All under `/v1/admin`.

| Route | Body or query |
|---|---|
| `GET /jobs`, `GET /jobs/:id` | |
| `POST /jobs`, `PUT /jobs/:id` | `{ job, publish }` |
| `POST /jobs/:id/actions` | `{ action, expiresOn? }`: `publish`, `unpublish`, `close`, `archive`, `restore`, `duplicate`, `lock`, `unlock` |
| `DELETE /jobs/:id` | Drafts only |
| `GET /candidates` | Pending and rejected suggestions |
| `POST /candidates/:id/approve` | `{ job, publish }` returns `{ jobId }` |
| `POST /candidates/:id/reject` | `{ reason }` |
| `POST /candidates/:id/reopen`, `DELETE /candidates/:id` | Rejected only |
| `GET /categories`, `POST /categories`, `PUT /categories/:id` | `{ nameEn, nameAr, active }` |
| `DELETE /categories/:id?reassignTo=` | |
| `GET /admins`, `POST /admins`, `DELETE /admins/:id` | `{ name, email }` |
| `POST /logos` | Raw PNG, JPEG or WebP, up to 1 MB. Returns `{ key }` |
| `GET /companies` | |
| `GET /sources`, `POST /sources`, `PUT /sources/:id`, `DELETE /sources/:id` | `{ name, kind, url, companyName, termsNote, active }` |
| `GET /feedback?status=new\|read\|resolved`, `PUT /feedback/:id`, `DELETE /feedback/:id` | `{ status }`. The list returns `feedback` and `counts`. Changes are written to the audit log |
| `GET /analytics?from=&to=` | Dates `YYYY-MM-DD`, up to 366 days, default 30 |
| `GET /audit?limit=&before=` | Newest first |

### Job object

`titleEn` (required), `titleAr`, `companyName`, `categoryId`, `locationId`,
`jobType` (`fullTime`, `partTime`, `contract`, `internship`), `workMode`
(`onSite`, `remote`, `hybrid`), `level` (`junior`, `mid`, `senior`, `lead`),
`descriptionEn`, `descriptionAr`, `requirementsEn`, `requirementsAr` (5000
characters each), `salaryText`, `applyUrl`, `sourceUrl`, `expiresOn`,
`visibility` (`public`, `locked`), `companyLogoKey` (omit to keep, `null` to
remove).

Descriptions use a small markup: `## heading`, `- list item`, `**bold**`. HTML is
shown as text.

## Ingestion (`Authorization: Bearer <INGEST_SECRET>`)

All under `/v1/ingest`. These routes cannot read or write jobs.

| Route | Notes |
|---|---|
| `GET /sources` | Active sources, categories, locations |
| `POST /sources/:id/result` | `{ result }` |
| `POST /candidates` | `{ candidates: [...] }`, up to 20. Returns `created`, `duplicates`, `rejected` |
| `GET /untranslated` | Pending suggestions without Arabic |
| `POST /candidates/:id/translation` | `{ titleAr, descriptionAr, requirementsAr }` |
