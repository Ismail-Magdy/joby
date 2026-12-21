import 'package:supabase_flutter/supabase_flutter.dart';

/// Helper for safely deleting superseded files from Supabase Storage buckets.
class StorageCleanupHelper {
  StorageCleanupHelper._();

  /// Extracts the object path inside [bucketName] from a Supabase Storage URL.
  ///
  /// Returns `null` for external URLs (e.g. `googleusercontent.com`) or invalid URLs.
  static String? extractBucketFilePath(
    String? url, {
    required String bucketName,
  }) {
    if (url == null || url.trim().isEmpty) return null;
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme) return null;

    final marker = '/storage/v1/object/public/$bucketName/';
    final path = uri.path;
    final idx = path.indexOf(marker);
    if (idx == -1) return null;

    final objectPath = Uri.decodeComponent(path.substring(idx + marker.length));
    return objectPath.isEmpty ? null : objectPath;
  }

  /// Permanently deletes [oldUrl] from [bucketName] if it belongs to our
  /// Supabase Storage bucket and differs from [newUrl]. Never throws.
  static Future<void> deleteOldFileIfOwned({
    required SupabaseClient client,
    required String bucketName,
    required String? oldUrl,
    String? newUrl,
  }) async {
    try {
      final oldFile = extractBucketFilePath(oldUrl, bucketName: bucketName);
      if (oldFile == null) return;

      final newFile = extractBucketFilePath(newUrl, bucketName: bucketName);
      if (newFile != null && newFile == oldFile) return;

      await client.storage.from(bucketName).remove([oldFile]);
    } catch (_) {
      // Non-critical cleanup; ignore storage errors
    }
  }
}
