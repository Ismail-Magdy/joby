# Free tier limits and cost

**These figures are from memory (mid 2026) and were not checked against the
official pages: web access was not available while building. Open each link and
confirm before creating an account.**

Expected monthly cost: **0**. No step needs a payment method. If a page asks for
a card, stop and do not continue with that service.

| Service | Free allowance (unverified) | At the limit | Official page |
|---|---|---|---|
| Workers | 100,000 requests a day, 10 ms CPU each, 3 MB compressed code, 50 database queries per request, 5 cron triggers | Errors until 00:00 UTC | <https://developers.cloudflare.com/workers/platform/limits/> |
| Static assets | Requests free; 25 MB per file | | <https://developers.cloudflare.com/workers/static-assets/> |
| D1 | 5 million rows read and 100,000 written a day; 500 MB per database; point-in-time restore for 7 days | Queries fail until reset | <https://developers.cloudflare.com/d1/platform/pricing/> |
| KV | 100,000 reads and 1,000 writes a day; 1 GB | Operations fail until reset | <https://developers.cloudflare.com/kv/platform/pricing/> |
| Workers Logs | About 200,000 events a day, kept a few days | Dropped | <https://developers.cloudflare.com/workers/observability/logs/workers-logs/> |
| Google Sign-In | No charge for basic sign-in | | <https://developers.google.com/identity/gsi/web> |
| Ollama | Free, runs on your computer | | <https://ollama.com> |

## What a visit costs

- A listing page: about 1 website request and 2 API requests, plus one per logo
  until the browser has cached it.
- A tracked click: 2 database writes, so about 50,000 events a day is the write
  ceiling, shared with everything else.

A few thousand visitors a day fit comfortably on these figures. Measure after
launch in the Cloudflare dashboard.

## Guarantees and their limits

- The system contains no code that upgrades a plan or buys anything. Over a
  limit it answers with an error and the clients show it.
- Never enable Workers Paid or R2 (R2 asks for a card).
- A provider can change a free plan. The data can be exported at any time
  (`npm run backup`), and the API also runs on any Node host with a SQLite
  database after adapting two bindings.
- Not free: a custom domain (optional).
