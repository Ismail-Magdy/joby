-- JOBY web platform. Independent from the mobile app's backend.
-- Timestamps are UTC ISO 8601 text. Closing dates are calendar dates (YYYY-MM-DD)
-- read in the Africa/Cairo time zone.

CREATE TABLE admins (
  id TEXT PRIMARY KEY,
  email TEXT NOT NULL UNIQUE COLLATE NOCASE CHECK (email = lower(email)),
  name TEXT NOT NULL,
  -- Set on first sign-in; later sign-ins must present the same Google account.
  google_sub TEXT UNIQUE,
  status TEXT NOT NULL DEFAULT 'invited' CHECK (status IN ('invited', 'active')),
  created_at TEXT NOT NULL,
  last_login_at TEXT
);

CREATE TABLE sessions (
  token_hash TEXT PRIMARY KEY,
  admin_id TEXT NOT NULL REFERENCES admins (id) ON DELETE CASCADE,
  created_at TEXT NOT NULL,
  expires_at TEXT NOT NULL,
  last_seen_at TEXT NOT NULL
);
CREATE INDEX sessions_admin ON sessions (admin_id);

CREATE TABLE categories (
  id TEXT PRIMARY KEY,
  name_en TEXT NOT NULL UNIQUE COLLATE NOCASE CHECK (length(trim(name_en)) > 0),
  name_ar TEXT NOT NULL UNIQUE CHECK (length(trim(name_ar)) > 0),
  active INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0, 1)),
  position INTEGER NOT NULL DEFAULT 1000
);

CREATE TABLE locations (
  id TEXT PRIMARY KEY,
  name_en TEXT NOT NULL,
  name_ar TEXT NOT NULL,
  position INTEGER NOT NULL DEFAULT 1000
);

CREATE TABLE companies (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL UNIQUE COLLATE NOCASE CHECK (length(trim(name)) > 0),
  logo_key TEXT,
  created_at TEXT NOT NULL
);

-- Card-level fields. Everything a locked job hides beyond the card filters lives
-- in job_details or is never selected for locked rows.
CREATE TABLE jobs (
  id TEXT PRIMARY KEY,
  title_en TEXT NOT NULL CHECK (length(trim(title_en)) > 0),
  title_ar TEXT NOT NULL DEFAULT '',
  company_id TEXT REFERENCES companies (id),
  category_id TEXT REFERENCES categories (id) ON DELETE RESTRICT,
  location_id TEXT REFERENCES locations (id),
  job_type TEXT NOT NULL CHECK (job_type IN ('fullTime', 'partTime', 'contract', 'internship')),
  work_mode TEXT NOT NULL CHECK (work_mode IN ('onSite', 'remote', 'hybrid')),
  level TEXT NOT NULL CHECK (level IN ('junior', 'mid', 'senior', 'lead')),
  -- Expired is not stored: a published job past expires_on is expired.
  status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'archived')),
  visibility TEXT NOT NULL DEFAULT 'public' CHECK (visibility IN ('public', 'locked')),
  source TEXT NOT NULL DEFAULT 'manual' CHECK (source IN ('manual', 'automation')),
  fingerprint TEXT NOT NULL,
  expires_on TEXT CHECK (expires_on IS NULL OR expires_on GLOB '????-??-??'),
  published_at TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
CREATE INDEX jobs_listing ON jobs (status, expires_on, published_at);
CREATE INDEX jobs_category ON jobs (category_id);
CREATE INDEX jobs_fingerprint ON jobs (fingerprint);

CREATE TABLE job_details (
  job_id TEXT PRIMARY KEY REFERENCES jobs (id) ON DELETE CASCADE,
  description_en TEXT NOT NULL DEFAULT '',
  description_ar TEXT NOT NULL DEFAULT '',
  requirements_en TEXT NOT NULL DEFAULT '',
  requirements_ar TEXT NOT NULL DEFAULT '',
  salary_text TEXT NOT NULL DEFAULT '',
  apply_url TEXT NOT NULL DEFAULT ''
    CHECK (apply_url = '' OR apply_url LIKE 'https://%' OR apply_url LIKE 'mailto:%'),
  source_url TEXT NOT NULL DEFAULT ''
    CHECK (source_url = '' OR source_url LIKE 'https://%')
);
CREATE INDEX job_details_source ON job_details (source_url);

-- A job becomes visible only by an update, after its details exist.
CREATE TRIGGER jobs_no_published_insert BEFORE INSERT ON jobs
WHEN NEW.status = 'published'
BEGIN SELECT RAISE(ABORT, 'publish_via_update'); END;

CREATE TRIGGER jobs_publish_complete BEFORE UPDATE ON jobs
WHEN NEW.status = 'published' AND (
  NEW.company_id IS NULL OR NEW.category_id IS NULL OR NEW.expires_on IS NULL
  OR NEW.published_at IS NULL
  OR NOT EXISTS (
    SELECT 1 FROM job_details d
    WHERE d.job_id = NEW.id AND length(trim(d.description_en)) > 0 AND d.apply_url <> ''
  )
)
BEGIN SELECT RAISE(ABORT, 'incomplete_job'); END;

CREATE TRIGGER job_details_stay_complete BEFORE UPDATE ON job_details
WHEN (length(trim(NEW.description_en)) = 0 OR NEW.apply_url = '')
  AND EXISTS (SELECT 1 FROM jobs j WHERE j.id = NEW.job_id AND j.status = 'published')
BEGIN SELECT RAISE(ABORT, 'incomplete_job'); END;

-- Only drafts can be deleted permanently.
CREATE TRIGGER jobs_delete_drafts_only BEFORE DELETE ON jobs
WHEN OLD.status <> 'draft'
BEGIN SELECT RAISE(ABORT, 'not_draft'); END;

CREATE TRIGGER admins_keep_one BEFORE DELETE ON admins
WHEN OLD.status = 'active' AND (SELECT COUNT(*) FROM admins WHERE status = 'active') <= 1
BEGIN SELECT RAISE(ABORT, 'last_admin'); END;

CREATE TRIGGER admins_keep_one_active BEFORE UPDATE OF status ON admins
WHEN OLD.status = 'active' AND NEW.status <> 'active'
  AND (SELECT COUNT(*) FROM admins WHERE status = 'active') <= 1
BEGIN SELECT RAISE(ABORT, 'last_admin'); END;

-- Suggestions from the collector. Separate from jobs: nothing here is public.
CREATE TABLE job_candidates (
  id TEXT PRIMARY KEY,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'rejected', 'approved')),
  fingerprint TEXT NOT NULL,
  source_url TEXT NOT NULL UNIQUE,
  source_name TEXT NOT NULL DEFAULT '',
  title_en TEXT NOT NULL,
  title_ar TEXT NOT NULL DEFAULT '',
  company_name TEXT NOT NULL,
  category_id TEXT REFERENCES categories (id) ON DELETE SET NULL,
  location_id TEXT REFERENCES locations (id),
  job_type TEXT NOT NULL DEFAULT 'fullTime',
  work_mode TEXT NOT NULL DEFAULT 'onSite',
  level TEXT NOT NULL DEFAULT 'mid',
  description_en TEXT NOT NULL DEFAULT '',
  description_ar TEXT NOT NULL DEFAULT '',
  requirements_en TEXT NOT NULL DEFAULT '',
  requirements_ar TEXT NOT NULL DEFAULT '',
  salary_text TEXT NOT NULL DEFAULT '',
  apply_url TEXT NOT NULL DEFAULT '',
  expires_on TEXT,
  needs_translation INTEGER NOT NULL DEFAULT 0,
  rejection_reason TEXT NOT NULL DEFAULT '',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
CREATE INDEX candidates_status ON job_candidates (status, created_at);
CREATE INDEX candidates_fingerprint ON job_candidates (fingerprint);

-- Remembers deleted suggestions so the collector does not add them again.
CREATE TABLE ignored_candidates (
  source_url TEXT PRIMARY KEY,
  fingerprint TEXT NOT NULL,
  created_at TEXT NOT NULL
);

CREATE TABLE sources (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('greenhouse', 'lever', 'ashby', 'rss')),
  url TEXT NOT NULL UNIQUE CHECK (url LIKE 'https://%'),
  company_name TEXT NOT NULL DEFAULT '',
  -- Where the permission to reuse the listings is recorded.
  terms_note TEXT NOT NULL CHECK (length(trim(terms_note)) > 0),
  active INTEGER NOT NULL DEFAULT 0 CHECK (active IN (0, 1)),
  last_run_at TEXT,
  last_result TEXT NOT NULL DEFAULT ''
);

CREATE TABLE audit_log (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  at TEXT NOT NULL,
  actor_id TEXT NOT NULL,
  actor_name TEXT NOT NULL,
  action TEXT NOT NULL,
  subject TEXT NOT NULL,
  entity_id TEXT NOT NULL DEFAULT ''
);
CREATE TRIGGER audit_no_update BEFORE UPDATE ON audit_log
BEGIN SELECT RAISE(ABORT, 'append_only'); END;
CREATE TRIGGER audit_no_delete BEFORE DELETE ON audit_log
BEGIN SELECT RAISE(ABORT, 'append_only'); END;

-- Daily totals only: no visitor identifiers are stored.
CREATE TABLE analytics_daily (
  day TEXT NOT NULL,
  job_id TEXT NOT NULL,
  event TEXT NOT NULL CHECK (event IN ('job_card_click', 'job_details_view', 'locked_job_click', 'apply_now_click')),
  count INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (day, job_id, event)
);
-- Per-job totals in the dashboard must not scan every day of every job: the free
-- plan counts rows read.
CREATE INDEX analytics_job ON analytics_daily (job_id, event, count);

CREATE TABLE rate_limits (
  key TEXT NOT NULL,
  window_start INTEGER NOT NULL,
  count INTEGER NOT NULL,
  PRIMARY KEY (key, window_start)
);
