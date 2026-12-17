# JOBY Web Platform: UI Status and Backend Proposal

> **Historical and superseded.** The Supabase proposal below was replaced by an
> independent, zero-cost backend. See `architecture/WEB_BACKEND_ARCHITECTURE.md`.

December 2026. Nothing in sections 4 to 9 is built or approved. No Supabase
table, policy or data was touched, and nothing was committed or pushed.

## Summary

- **Public website:** built and checked in a browser on sample data.
- **Admin dashboard:** every screen and flow is written, but the code has **never
  been compiled, analyzed or tested**. It is not complete until `flutter analyze`,
  `flutter test` and `flutter build web` pass.
- **Backend:** recommended approach is Supabase for data, scheduling and
  automation, with a language model used only to extract and translate. Every
  collected job waits in the review queue until an administrator publishes it.

## 1. Design completion report

| Area | Built | Checked |
| --- | --- | --- |
| Website: home, job search with filters, sort and pages, job details modal, share, apply, locked job, download page, English and Arabic | Yes | Lint, type check, 12 unit tests, production build, 40 browser checks at 390, 768 and 1280 px |
| Website: loading, empty, error and unavailable states | Yes | In the browser with `MOCK_JOBS_STATE` |
| Admin: sign-in, overview, jobs, editor, preview, review queue, categories, administrators, analytics, activity log | Yes | **Read through only** |
| Admin: loading, empty and error states, RTL, wide and narrow layouts | Yes | **Not run** |
| Shared design tokens, fonts and logo taken from the mobile app | Yes | Token check passed |

The browser checks were run with temporary scripts and are not part of the
repository. To finish the admin, run `bash scripts/verify.sh admin` and fix what
it reports.

The website uses its own CSS built from the same tokens as the Flutter theme.
Light theme only, like the mobile app.

## 2. UX review

Common admin tasks, counted from the jobs list:

| Task | Steps |
| --- | --- |
| Publish a complete draft | Publish, confirm |
| Close a published job | Close job, confirm |
| Approve a suggested job | Approve and publish (one click, with undo) |
| Reject a suggestion | Reject, pick a reason |
| Save unfinished work | Save as draft (only a title is required) |
| Find a job | Type in search, or pick a status tab |

- An incomplete job cannot be published. The editor names the missing fields.
- Leaving the editor with unsaved changes asks first.
- Permanent deletion is limited to drafts and always confirmed.
- On the website, a locked job never sends its details to the browser. Restricted
  filters exclude locked jobs, so filtering cannot reveal what they contain.

These are judgments from the design and code. No real user has tried either app.

## 3. Remaining gaps and decisions

**Missing in the UI**

- Company logo upload (needs storage).
- A list of rejected suggestions. A rejection can be undone from its message only.
- A rich-text toolbar. Descriptions use `## ` headings and `- ` bullets.
- Session and language are not remembered after a reload in the admin.
- Arabic uses the system font, because the mobile fonts have no Arabic letters.

**Needs the backend**

- Real sign-in, password reset and administrator invitations (all simulated).
- Saving data (the sample data resets on reload).
- Sending analytics events (the website raises them, nothing receives them).
- Company list and authorization rules.

**Needs your decision** (details in `architecture/OPEN_DECISIONS.md`)

1. The mobile app has no jobs feature. What should a locked job ask people to do?
2. Which fields of a locked job are public? Today: title, company and logo.
3. The list of locations. Today it is a placeholder of six cities.
4. What an old share link shows after a job closes. Today: "not available".
5. Which domain the website uses.
6. Which job sources the automation may use (section 5).

## 4. Recommended backend architecture

One Supabase project (the existing one, after the security audit), with changes
developed on a separate staging project first.

| Table | Purpose |
| --- | --- |
| `jobs` | Published work: content in two languages, status, visibility, expiry |
| `job_candidates` | Collected jobs waiting for review. Separate from `jobs` |
| `job_categories`, `job_locations` | Reference lists |
| `admins` | Who is an administrator. Clients cannot write it |
| `job_sources` | Approved sources and how to read each one |
| `ingestion_runs` | One row per run: counts, errors, cost |
| `audit_logs` | Written by the database only |
| `job_analytics_events` | Website events |

- Anonymous visitors read through a function or view that leaves out restricted
  fields. They have no direct access to `jobs`.
- Administrator actions are checked by the database, not only by the screens.
- Approving a candidate is one server function that copies it into `jobs`.
- Each app already reads data through a repository interface, so connecting it
  means replacing the sample implementations.

**Before this:** dump the current schema and fix the items in section 5 of
`architecture/EXISTING_PROJECT_AUDIT.md`.

## 5. Automation architecture

```text
Schedule (nightly)
  -> one queued task per source
  -> fetch (official API, feed, or structured data on a career page)
  -> remove already seen items
  -> model: extract JOBY fields, write English and Arabic
  -> validate (required fields, dates, https links, known category)
  -> mark likely duplicates
  -> job_candidates  -> admin review queue
                        -> Approve and publish | Edit and publish
                        -> Save as draft | Reject
```

- **Nothing publishes automatically.** The automation's database role can insert
  candidates and nothing else. Publishing requires a signed-in administrator.
- A failed source is retried a few times, recorded, and does not stop the others.
- Each run has a maximum number of items and a spending limit.
- Deduplicate on the source link first, then on company plus normalized title.
- The model gets no tools and no browsing. Code fetches pages; the model only
  turns text into fields.

**Sources are the main open risk.** Many job sites forbid automated collection in
their terms. I have not reviewed any source. Start with sources that offer an API
or a feed, or that gave written permission.

## 6. Tool comparison

From knowledge up to mid-2026. I could not check current features or prices.

| | Supabase (cron, queue, functions) | Inngest | Trigger.dev | n8n | Autonomous AI agent |
| --- | --- | --- | --- | --- | --- |
| Integration | Already in the stack | SDK plus a place to host the code | SDK, runs your code | Separate service, visual editor | Custom setup |
| Extra cost | None at small scale | Free tier, then paid | Free tier, then paid | Cloud subscription, or your own server | High and hard to predict |
| Retries and errors | You write them (queue helps) | Built in, per step | Built in | Built in, per node | Weak, results vary |
| Schedules and long jobs | Cron is built in; functions have time limits | Strong | Strong, long runs | Good | Needs a scheduler |
| AI steps | Call the model API | Call the API, with step retries | Call the API, long calls are fine | Ready-made AI nodes | Central |
| Scale | Good for thousands of items a day | High | High | Depends on hosting | Poor per unit of cost |
| Monitoring | Basic logs plus your run table | Very good run view | Very good run view | Good execution history | Hard to audit |
| Security | Secrets stay in Supabase | Another vendor gets access | Another vendor gets access | Another system holds keys; self-hosting needs patching | Widest attack surface |
| Maintenance | In the repository | In the repository | In the repository | Workflows live outside the code | Hard to test |

**Recommendation:** start with Supabase alone. Each source is a small task, which
fits the function time limits, and no second vendor gets a database key. Move the
workflow to Trigger.dev or Inngest if tasks outgrow those limits or debugging
failed runs becomes a chore. Choose n8n only if someone who does not write code
must edit the workflows. Do not use an autonomous agent for this.

The language model is not an alternative to these: it is one step inside whichever
runs the workflow.

## 7. Estimated monthly costs

**Rough estimates from assumed prices. Check current pricing before approving.**

Assumptions: about 6,000 input and 2,500 output tokens per candidate, on a small
model at $1 and $5 per million tokens, so about $0.02 per candidate. Supabase Pro
at $25 and website hosting at about $20.

| Candidates per day | Model | Supabase | Hosting | Total |
| --- | --- | --- | --- | --- |
| 20 | about $11 | $25 | $20 | about $56 |
| 100 | about $56 | $25 | $20 | about $101 |
| 500 | about $278 | $25 or more | $20 or more | about $325 or more |

Not included: a domain, a paid search or job-data API, email delivery for
invitations at volume, and development time. An outside workflow tool would add
from nothing on a free tier to roughly $100 a month.

Removing already seen items before calling the model is the main cost control.

## 8. Security considerations

- The service role key exists only inside server functions, never in an app.
- Administrators are listed in a protected table. Signing up never grants access,
  and the last active administrator cannot be removed.
- Locked job details are left out by the database, not hidden by the interface.
- Collected pages are untrusted. Text in them may try to instruct the model, so
  its output is checked against a fixed format and can only create a candidate.
- Fetch only from approved domains, and block private network addresses.
- Accept only `https` and `mailto` application links.
- Rate-limit the analytics endpoint; store no personal data in events.
- Audit logs cannot be edited from any client.
- Confirm that job content and translation may be sent to the model provider.

## 9. Implementation roadmap

| Phase | Work | Done when |
| --- | --- | --- |
| 0 | Finish verification: mobile move and admin build | All `verify.sh` targets pass |
| 1 | Dump and audit the current database | Findings reviewed with you |
| 2 | Staging project and migrations for jobs, categories, admins | Access rules have tests |
| 3 | Connect the admin, then the website | Real data end to end on staging |
| 4 | Analytics events and reports | Numbers match test actions |
| 5 | Review queue with one approved source | A week of runs, nothing published without approval |
| 6 | More sources, monitoring, spending alerts | Failures are visible the next morning |

**To start phase 1 I need your approval, plus a schema dump or read access.**
