-- A closing date is optional: a job without one stays listed until an
-- administrator closes it. Only the publish check changes; no data is touched.
DROP TRIGGER jobs_publish_complete;

CREATE TRIGGER jobs_publish_complete BEFORE UPDATE ON jobs
WHEN NEW.status = 'published' AND (
  NEW.company_id IS NULL OR NEW.category_id IS NULL
  OR NEW.published_at IS NULL
  OR NOT EXISTS (
    SELECT 1 FROM job_details d
    WHERE d.job_id = NEW.id AND length(trim(d.description_en)) > 0 AND d.apply_url <> ''
  )
)
BEGIN SELECT RAISE(ABORT, 'incomplete_job'); END;
