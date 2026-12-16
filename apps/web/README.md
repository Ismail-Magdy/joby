# JOBY Public Web

Next.js (App Router, TypeScript). Requires Node 22.18 or newer.

```bash
npm ci
cp .env.example .env.local
npm run dev        # http://localhost:3000 (Arabic at /ar)
npm run lint && npm run typecheck && npm test && npm run build
```

## Sample data

The pages run on invented jobs from `features/jobs/data`. While they do, a banner
says so and search engines are told not to index the site. Set
`MOCK_JOBS_STATE` to `empty`, `error` or `slow` to review those states.

Analytics events are raised in the browser (`features/analytics/track.ts`) and
not sent anywhere yet.

Layout: `src/app` (routes only), `src/features/<name>/{model,data,components}`,
`src/shared` (i18n, config, Supabase, components, design).

Styles come from `src/shared/design`. `tokens.css` is generated; see
`docs/design/DESIGN_SYSTEM.md`. No literal colors in components.

Rules: job data is read only in `features/jobs/data`, on the server. Restricted
fields of locked jobs must never reach the browser.
