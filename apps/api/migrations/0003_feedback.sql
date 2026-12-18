-- Complaints and suggestions sent from the website form. New table only:
-- nothing existing is changed. No address or other visitor identifier is kept;
-- name and contact are optional and written by the visitor.
CREATE TABLE feedback (
  id TEXT PRIMARY KEY,
  kind TEXT NOT NULL CHECK (kind IN ('complaint', 'suggestion', 'other')),
  message TEXT NOT NULL CHECK (length(message) BETWEEN 10 AND 2000),
  name TEXT NOT NULL DEFAULT '' CHECK (length(name) <= 100),
  contact TEXT NOT NULL DEFAULT '' CHECK (length(contact) <= 200),
  locale TEXT NOT NULL DEFAULT 'en' CHECK (locale IN ('en', 'ar')),
  status TEXT NOT NULL DEFAULT 'new' CHECK (status IN ('new', 'read', 'resolved')),
  created_at TEXT NOT NULL
);
CREATE INDEX feedback_status ON feedback (status, created_at DESC);
