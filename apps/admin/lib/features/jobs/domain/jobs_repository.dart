import 'job.dart';
import 'reference_data.dart';

/// Jobs as administrators manage them. Implement with Supabase later; the
/// database must enforce the same rules as the sample implementation.
abstract interface class JobsRepository {
  Future<List<Job>> fetchAll();

  Future<Job> fetch(String id);

  Future<List<Company>> fetchCompanies();

  /// Creates or updates a draft or an already published job. An empty id
  /// creates a new record.
  Future<Job> save(Job job);

  /// Saves and makes the job live. Fails when required fields are missing.
  Future<Job> publish(Job job);

  /// Ends applications now: the job becomes expired.
  Future<void> close(String id);

  Future<void> archive(String id);

  /// Brings an archived job back as a draft.
  Future<void> restore(String id);

  Future<Job> duplicate(String id);

  /// Permanent. Only drafts can be deleted.
  Future<void> deleteDraft(String id);

  /// Removes an item from the review queue and archives it.
  Future<void> reject(String id, String reason);

  /// Puts a rejected item back in the review queue.
  Future<void> reopen(String id);

  /// Permanent. Only rejected items can be deleted this way.
  Future<void> deleteRejected(String id);

  /// Locks or unlocks the details of a job.
  Future<void> setVisibility(String id, JobVisibility visibility);

  /// Moves an item from the review queue to the drafts.
  Future<void> acceptAsDraft(String id);

  /// Puts a job back exactly as it was, to undo an action.
  Future<void> restoreSnapshot(Job original);
}
