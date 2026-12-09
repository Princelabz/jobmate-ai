import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/backend_config.dart';
import '../services/auth_service.dart';
import '../services/resume_service.dart';

/// Metadata for one uploaded resume (a row in the `resumes` table).
class ResumeRecord {
  const ResumeRecord({
    required this.id,
    required this.storagePath,
    required this.fileName,
    required this.fileSizeKb,
    required this.createdAt,
  });

  final String id;
  final String storagePath;
  final String fileName;
  final int fileSizeKb;
  final DateTime createdAt;

  factory ResumeRecord.fromRow(Map<String, dynamic> row) {
    return ResumeRecord(
      id: row['id'] as String? ?? '',
      storagePath: row['storage_path'] as String? ?? '',
      fileName: row['file_name'] as String? ?? '',
      fileSizeKb: (row['file_size_kb'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(
            (row['created_at'] as Object?)?.toString() ?? '',
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// Cloud resume storage: the private `resumes` Storage bucket plus the
/// `resumes` metadata table.
///
/// Files live under `<user_id>/<file_name>` — the Storage policy only
/// allows a user to touch their own folder, and RLS on the table does
/// the same for metadata. Nothing here is readable without signing in.
class ResumeRepository {
  ResumeRepository([SupabaseClient? client]) : _injectedClient = client;

  final SupabaseClient? _injectedClient;

  static const int maxSizeBytes = 5 * 1024 * 1024;

  SupabaseClient get _client {
    final injected = _injectedClient;
    if (injected != null) return injected;
    if (!BackendConfig.isConfigured) {
      throw const AuthFailure(
        'Supabase is not connected. Add your Supabase URL and '
        'publishable key to .env and restart the app.',
      );
    }
    return Supabase.instance.client;
  }

  /// Uploads [resume] for [userId] and records it in the `resumes`
  /// table. Re-uploading the same file name replaces the old file
  /// (upsert). Returns the stored record.
  Future<ResumeRecord> upload({
    required PickedResume resume,
    required String userId,
  }) async {
    final bytes = resume.bytes;
    if (bytes == null || bytes.isEmpty) {
      throw const AuthFailure('Could not read the selected file.');
    }
    if (resume.sizeBytes > maxSizeBytes) {
      throw const AuthFailure('File is larger than 5 MB.');
    }
    final client = _client;
    final storagePath = '$userId/${resume.fileName}';
    final contentType = resume.fileName.toLowerCase().endsWith('.pdf')
        ? 'application/pdf'
        : 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    try {
      await client.storage.from('resumes').uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType,
              upsert: true,
            ),
          );
      final row = await client
          .from('resumes')
          .upsert(
            {
              'user_id': userId,
              'storage_path': storagePath,
              'file_name': resume.fileName,
              'file_size_kb': (resume.sizeBytes / 1024).round(),
            },
            onConflict: 'user_id,storage_path',
          )
          .select()
          .single();
      return ResumeRecord.fromRow(row);
    } on StorageException catch (e) {
      throw AuthFailure(_friendlyStorageError(e));
    } on PostgrestException catch (e) {
      throw AuthFailure(_friendlyDbError(e));
    } catch (e) {
      throw AuthFailure(_friendlyDbError(e));
    }
  }

  /// The user's most recently uploaded resume, or null.
  Future<ResumeRecord?> latest({required String userId}) async {
    try {
      final row = await _client
          .from('resumes')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (row == null) return null;
      return ResumeRecord.fromRow(row);
    } on PostgrestException catch (e) {
      throw AuthFailure(_friendlyDbError(e));
    } catch (e) {
      throw AuthFailure(_friendlyDbError(e));
    }
  }

  /// A short-lived signed URL for viewing/downloading the resume.
  /// The bucket is private, so only a signed URL can open the file.
  Future<String> signedUrl(ResumeRecord record) async {
    try {
      return await _client.storage
          .from('resumes')
          .createSignedUrl(record.storagePath, 60 * 10);
    } on StorageException catch (e) {
      throw AuthFailure(_friendlyStorageError(e));
    } catch (e) {
      throw AuthFailure(_friendlyDbError(e));
    }
  }

  /// Deletes the file from Storage and its metadata row.
  Future<void> delete(ResumeRecord record) async {
    try {
      await _client.storage.from('resumes').remove([record.storagePath]);
      await _client.from('resumes').delete().eq('id', record.id);
    } on StorageException catch (e) {
      throw AuthFailure(_friendlyStorageError(e));
    } on PostgrestException catch (e) {
      throw AuthFailure(_friendlyDbError(e));
    } catch (e) {
      throw AuthFailure(_friendlyDbError(e));
    }
  }

  static String _friendlyStorageError(StorageException e) {
    final message = e.message;
    if (message.contains('Bucket not found')) {
      return 'The resume storage is not set up yet. Ask the app owner '
          'to run the Phase 2 SQL migrations in Supabase.';
    }
    if (message.contains('exceeded the maximum allowed size') ||
        message.contains('Payload too large')) {
      return 'File is larger than 5 MB.';
    }
    if (message.contains('row-level security') ||
        message.contains('new row violates')) {
      return 'You do not have permission to upload this file. '
          'Please sign in again.';
    }
    return 'Resume upload failed. Please try again.';
  }

  static String _friendlyDbError(Object e) {
    final text = e.toString();
    if (text.contains('Failed host lookup') ||
        text.contains('SocketException') ||
        text.contains('Network is unreachable') ||
        text.contains('Connection closed') ||
        text.contains('Connection refused')) {
      return 'Could not reach the server. Check your internet '
          'connection and try again.';
    }
    if (text.contains('PGRST205') ||
        text.contains('Could not find the table')) {
      return 'The database tables are not set up yet. Ask the app '
          'owner to run the Phase 2 SQL migrations in Supabase.';
    }
    if (text.contains('JWT expired') || text.contains('Invalid JWT')) {
      return 'Your session expired. Please sign in again.';
    }
    return 'Could not reach the resume store. Please try again.';
  }
}
