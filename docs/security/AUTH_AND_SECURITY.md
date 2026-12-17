# Authentication, authorization and security decisions

## Sign-in

```mermaid
sequenceDiagram
  participant A as Administrator
  participant D as Dashboard
  participant G as Google
  participant API
  A->>D: Sign in with Google
  D->>G: Request ID token
  G-->>D: Signed ID token
  D->>API: POST /v1/auth/google
  API->>API: Verify signature, audience, issuer, expiry, verified email
  API->>API: Email on the allow-list, same Google account as before
  API-->>D: Random session token
  D->>API: Requests with Authorization: Bearer
  API->>API: Token hash found, not expired, not idle, admin still active
```

- No passwords exist anywhere in this system. Two-step verification is the
  Google account's; turn it on for every administrator.
- The session token is 256 random bits. Only its SHA-256 hash is stored.
- Sessions end after 8 hours, after 30 idle minutes, on sign-out, or as soon as
  the administrator is removed.
- The first sign-in binds the Google account id to the address. A different
  account using the same address is refused; remove and add it to reset.
- The first administrator is added from the command line (`npm run admin:add`).
  There is no sign-up.

## Authorization

| Caller | Credential | May reach |
|---|---|---|
| Visitor | None | `/v1/public` |
| Website server | `WEB_API_SECRET` | `/v1/public`, and may state the visitor address for rate limiting |
| Administrator | Session token | `/v1/admin`, `/v1/auth` |
| Collector | `INGEST_SECRET` | `/v1/ingest` |

All administrators have the same permissions. Every `/v1/admin` route sits behind
one middleware. UI guards in the dashboard are conveniences, not security.

## Decisions

| Risk | Decision |
|---|---|
| Locked data leaking | Never selected for public requests; excluded from filters and closing-date order |
| CSRF | No cookies: the token is a header the browser never adds by itself. CORS allows only `ADMIN_ORIGINS` |
| SQL injection | Every value is a bound parameter; `LIKE` wildcards are escaped |
| XSS | Text is never inserted as HTML; nonce-based CSP on the website; strict CSP for the dashboard |
| Open redirect / unsafe links | Apply links are `https` or `mailto`, without embedded credentials, checked on write and read |
| Uploads | Type decided by content, PNG/JPEG/WebP only (no SVG), 1 MB, random name |
| Server-side request forgery | Sources are public https host names only; board sources must use the provider's API host; the collector refuses redirects and large responses |
| Brute force and floods | Limits on sign-in, events and ingestion, in memory first and then in the database |
| Untrusted feed text and the local model | Markup is stripped; the model has no tools; output must be Arabic text of bounded size; a person approves |
| Error details | Stable codes to clients, details to logs |
| Visitor privacy | Analytics are daily totals; no visitor identifiers stored. Rate limit rows hold an address for at most a day |
| Secrets | Cloudflare secrets and untracked local files; none in client bundles |

## Accepted limitations

- The dashboard keeps its token in browser storage, so a script injection there
  could read it. CSP and the short lifetime reduce this.
- Page and search requests are limited per server instance only; a flood can
  use up the free daily request allowance (the site then errors until the next
  day; it cannot cost money).
- Analytics counts can be inflated by someone determined, within the rate limit.
- A logo replaced or removed stays in storage until deleted by hand.
- Sign-ins are recorded on the administrator (`last_login_at`), not in the
  activity log, which records changes.
