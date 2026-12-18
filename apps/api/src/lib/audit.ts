import type { Admin } from "../env.ts";
import { nowIso } from "./time.ts";

export type AuditAction =
  | "jobCreated"
  | "jobUpdated"
  | "jobPublished"
  | "jobUnpublished"
  | "jobClosed"
  | "jobArchived"
  | "jobRestored"
  | "jobDeleted"
  | "jobRejected"
  | "jobReopened"
  | "jobLocked"
  | "jobUnlocked"
  | "categorySaved"
  | "categoryDeleted"
  | "adminInvited"
  | "adminRemoved"
  | "sourceSaved"
  | "sourceDeleted"
  | "pdfImported"
  | "feedbackUpdated"
  | "feedbackDeleted";

/** A statement to put in the same batch as the change it records. */
export function audit(db: D1Database, actor: Admin, action: AuditAction, subject: string, entityId = ""): D1PreparedStatement {
  return db
    .prepare("INSERT INTO audit_log (at, actor_id, actor_name, action, subject, entity_id) VALUES (?, ?, ?, ?, ?, ?)")
    .bind(nowIso(), actor.id, actor.name, action, subject, entityId);
}
