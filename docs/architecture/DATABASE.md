# Database

SQLite on Cloudflare D1. The source of truth is `apps/api/migrations/`.
Timestamps are UTC ISO 8601 text; closing dates are calendar dates read in
Africa/Cairo.

## Entity relationships

```mermaid
erDiagram
  admins ||--o{ sessions : has
  companies ||--o{ jobs : posts
  categories ||--o{ jobs : groups
  locations |o--o{ jobs : places
  jobs ||--|| job_details : "private half"
  jobs ||--o{ analytics_daily : counts
  categories |o--o{ job_candidates : suggests
  locations |o--o{ job_candidates : suggests
```

`audit_log`, `sources`, `ignored_candidates` and `rate_limits` stand alone.
`audit_log.actor_id` and `analytics_daily.job_id` are deliberately not foreign
keys: history survives a removed administrator or a deleted draft.

## Rules enforced by the database

| Rule | How |
|---|---|
| A job is published only when complete (company, category, closing date, description, apply link) | Triggers |
| A published job cannot lose its description or apply link | Trigger |
| Only drafts can be deleted | Trigger |
| At least one active administrator remains | Triggers |
| The activity log is append-only | Triggers |
| Apply links are `https` or `mailto`; source links are `https` | Checks |
| A category in use cannot be deleted | Foreign key `RESTRICT` |
| Unique administrator email, category names, company name, candidate source link | Unique constraints |

## Tables

### admins

| Column | Definition |
|---|---|
| `id` | TEXT PRIMARY KEY |
| `email` | TEXT NOT NULL UNIQUE COLLATE NOCASE CHECK (email = lower(email)) |
| `name` | TEXT NOT NULL |
| `google_sub` | TEXT UNIQUE |
| `status` | TEXT NOT NULL DEFAULT 'invited' CHECK (status IN ('invited', 'active')) |
| `created_at` | TEXT NOT NULL |
| `last_login_at` | TEXT |

### sessions

| Column | Definition |
|---|---|
| `token_hash` | TEXT PRIMARY KEY |
| `admin_id` | TEXT NOT NULL REFERENCES admins (id) ON DELETE CASCADE |
| `created_at` | TEXT NOT NULL |
| `expires_at` | TEXT NOT NULL |
| `last_seen_at` | TEXT NOT NULL |

### categories

| Column | Definition |
|---|---|
| `id` | TEXT PRIMARY KEY |
| `name_en` | TEXT NOT NULL UNIQUE COLLATE NOCASE CHECK (length(trim(name_en)) > 0) |
| `name_ar` | TEXT NOT NULL UNIQUE CHECK (length(trim(name_ar)) > 0) |
| `active` | INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0, 1)) |
| `position` | INTEGER NOT NULL DEFAULT 1000 |

### locations

| Column | Definition |
|---|---|
| `id` | TEXT PRIMARY KEY |
| `name_en` | TEXT NOT NULL |
| `name_ar` | TEXT NOT NULL |
| `position` | INTEGER NOT NULL DEFAULT 1000 |

### companies

| Column | Definition |
|---|---|
| `id` | TEXT PRIMARY KEY |
| `name` | TEXT NOT NULL UNIQUE COLLATE NOCASE CHECK (length(trim(name)) > 0) |
| `logo_key` | TEXT |
| `created_at` | TEXT NOT NULL |

### jobs

Card-level fields. Everything a locked job hides beyond the card filters lives in job_details or is never selected for locked rows.

| Column | Definition |
|---|---|
| `id` | TEXT PRIMARY KEY |
| `title_en` | TEXT NOT NULL CHECK (length(trim(title_en)) > 0) |
| `title_ar` | TEXT NOT NULL DEFAULT '' |
| `company_id` | TEXT REFERENCES companies (id) |
| `category_id` | TEXT REFERENCES categories (id) ON DELETE RESTRICT |
| `location_id` | TEXT REFERENCES locations (id) |
| `job_type` | TEXT NOT NULL CHECK (job_type IN ('fullTime', 'partTime', 'contract', 'internship')) |
| `work_mode` | TEXT NOT NULL CHECK (work_mode IN ('onSite', 'remote', 'hybrid')) |
| `level` | TEXT NOT NULL CHECK (level IN ('junior', 'mid', 'senior', 'lead')) |
| `status` | TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'archived')) |
| `visibility` | TEXT NOT NULL DEFAULT 'public' CHECK (visibility IN ('public', 'locked')) |
| `source` | TEXT NOT NULL DEFAULT 'manual' CHECK (source IN ('manual', 'automation')) |
| `fingerprint` | TEXT NOT NULL |
| `expires_on` | TEXT CHECK (expires_on IS NULL OR expires_on GLOB '????-??-??') |
| `published_at` | TEXT |
| `created_at` | TEXT NOT NULL |
| `updated_at` | TEXT NOT NULL |

### job_details

| Column | Definition |
|---|---|
| `job_id` | TEXT PRIMARY KEY REFERENCES jobs (id) ON DELETE CASCADE |
| `description_en` | TEXT NOT NULL DEFAULT '' |
| `description_ar` | TEXT NOT NULL DEFAULT '' |
| `requirements_en` | TEXT NOT NULL DEFAULT '' |
| `requirements_ar` | TEXT NOT NULL DEFAULT '' |
| `salary_text` | TEXT NOT NULL DEFAULT '' |
| `apply_url` | TEXT NOT NULL DEFAULT '' CHECK (apply_url = '' OR apply_url LIKE 'https://%' OR apply_url LIKE 'mailto:%') |
| `source_url` | TEXT NOT NULL DEFAULT '' CHECK (source_url = '' OR source_url LIKE 'https://%') |

### job_candidates

Suggestions from the collector. Separate from jobs: nothing here is public.

| Column | Definition |
|---|---|
| `id` | TEXT PRIMARY KEY |
| `status` | TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'rejected', 'approved')) |
| `fingerprint` | TEXT NOT NULL |
| `source_url` | TEXT NOT NULL UNIQUE |
| `source_name` | TEXT NOT NULL DEFAULT '' |
| `title_en` | TEXT NOT NULL |
| `title_ar` | TEXT NOT NULL DEFAULT '' |
| `company_name` | TEXT NOT NULL |
| `category_id` | TEXT REFERENCES categories (id) ON DELETE SET NULL |
| `location_id` | TEXT REFERENCES locations (id) |
| `job_type` | TEXT NOT NULL DEFAULT 'fullTime' |
| `work_mode` | TEXT NOT NULL DEFAULT 'onSite' |
| `level` | TEXT NOT NULL DEFAULT 'mid' |
| `description_en` | TEXT NOT NULL DEFAULT '' |
| `description_ar` | TEXT NOT NULL DEFAULT '' |
| `requirements_en` | TEXT NOT NULL DEFAULT '' |
| `requirements_ar` | TEXT NOT NULL DEFAULT '' |
| `salary_text` | TEXT NOT NULL DEFAULT '' |
| `apply_url` | TEXT NOT NULL DEFAULT '' |
| `expires_on` | TEXT |
| `needs_translation` | INTEGER NOT NULL DEFAULT 0 |
| `rejection_reason` | TEXT NOT NULL DEFAULT '' |
| `created_at` | TEXT NOT NULL |
| `updated_at` | TEXT NOT NULL |

### ignored_candidates

Remembers deleted suggestions so the collector does not add them again.

| Column | Definition |
|---|---|
| `source_url` | TEXT PRIMARY KEY |
| `fingerprint` | TEXT NOT NULL |
| `created_at` | TEXT NOT NULL |

### sources

| Column | Definition |
|---|---|
| `id` | TEXT PRIMARY KEY |
| `name` | TEXT NOT NULL |
| `kind` | TEXT NOT NULL CHECK (kind IN ('greenhouse', 'lever', 'ashby', 'rss')) |
| `url` | TEXT NOT NULL UNIQUE CHECK (url LIKE 'https://%') |
| `company_name` | TEXT NOT NULL DEFAULT '' |
| `terms_note` | TEXT NOT NULL CHECK (length(trim(terms_note)) > 0) |
| `active` | INTEGER NOT NULL DEFAULT 0 CHECK (active IN (0, 1)) |
| `last_run_at` | TEXT |
| `last_result` | TEXT NOT NULL DEFAULT '' |

### feedback

Added by `0003_feedback.sql`. Complaints and suggestions sent from the website.
No IP address or other tracking data is stored.

| Column | Definition |
|---|---|
| `id` | TEXT PRIMARY KEY |
| `kind` | TEXT NOT NULL, `complaint`, `suggestion` or `other` |
| `message` | TEXT NOT NULL, 10 to 2000 characters |
| `name` | TEXT NOT NULL DEFAULT '', up to 100 |
| `contact` | TEXT NOT NULL DEFAULT '', up to 200 |
| `locale` | TEXT NOT NULL DEFAULT 'en', `en` or `ar` |
| `status` | TEXT NOT NULL DEFAULT 'new', `new`, `read` or `resolved` |
| `created_at` | TEXT NOT NULL |

### audit_log

| Column | Definition |
|---|---|
| `id` | INTEGER PRIMARY KEY AUTOINCREMENT |
| `at` | TEXT NOT NULL |
| `actor_id` | TEXT NOT NULL |
| `actor_name` | TEXT NOT NULL |
| `action` | TEXT NOT NULL |
| `subject` | TEXT NOT NULL |
| `entity_id` | TEXT NOT NULL DEFAULT '' |

### analytics_daily

Daily totals only: no visitor identifiers are stored.

| Column | Definition |
|---|---|
| `day` | TEXT NOT NULL |
| `job_id` | TEXT NOT NULL |
| `event` | TEXT NOT NULL CHECK (event IN ('job_card_click', 'job_details_view', 'locked_job_click', 'apply_now_click')) |
| `count` | INTEGER NOT NULL DEFAULT 0 |
| `(table)` | PRIMARY KEY (day, job_id, event) |

### rate_limits

| Column | Definition |
|---|---|
| `key` | TEXT NOT NULL |
| `window_start` | INTEGER NOT NULL |
| `count` | INTEGER NOT NULL |
| `(table)` | PRIMARY KEY (key, window_start) |

## Changing the schema

Add `migrations/0003_name.sql`, run `npm run db:migrate`, run the tests, then
apply to production with `npm run db:migrate:remote` after a backup.
