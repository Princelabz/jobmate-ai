import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/resume_data.dart';
import '../repositories/resume_repository.dart';
import 'local_store.dart';
import 'resume_bytes_stub.dart'
    if (dart.library.io) 'resume_bytes_io.dart';

/// A resume file the user picked from the device.
class PickedResume {
  final String fileName;
  final int sizeBytes;
  final String? path;
  final Uint8List? bytes;

  const PickedResume({
    required this.fileName,
    required this.sizeBytes,
    this.path,
    this.bytes,
  });

  String get sizeLabel => sizeBytes < 1024 * 1024
      ? '${(sizeBytes / 1024).round()} KB'
      : '${(sizeBytes / 1024 / 1024).toStringAsFixed(1)} MB';
}

class ResumePickFailure implements Exception {
  final String message;
  const ResumePickFailure(this.message);

  @override
  String toString() => message;
}

/// Opens the system file picker for a PDF or DOCX resume (max 5 MB).
/// Returns null when the user cancels.
///
/// Uses file_picker 13's [FilePicker.pickFile]; the picked file's bytes
/// are read eagerly (via [PlatformFile.readAsBytes], which works on web
/// and mobile) so the resume is ready to upload or parse.
Future<PickedResume?> pickResume() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['pdf', 'docx'],
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  final size = await file.length() ?? bytes.lengthInBytes;
  if (size > 5 * 1024 * 1024) {
    throw const ResumePickFailure('File is larger than 5 MB.');
  }
  return PickedResume(
    fileName: file.name,
    sizeBytes: size,
    path: file.path,
    bytes: bytes,
  );
}

/// Reads the bytes of a picked file when the picker did not supply
/// them (mobile). On web the bytes always come from the picker.
Future<Uint8List?> readPickedBytes(PickedResume resume) async {
  final bytes = resume.bytes;
  if (bytes != null) return bytes;
  if (resume.path == null) return null;
  return readFileBytes(resume.path!);
}

/// Cloud resume storage (Phase 2): the private `resumes` bucket plus
/// the `resumes` metadata table. See [ResumeRepository].
final resumeRepositoryProvider = Provider<ResumeRepository>(
  (ref) => ResumeRepository(),
);

/// Holds the parsed resume data, persisted in [LocalStore] so the
/// analysis screen survives a restart.
class ResumeDataNotifier extends StateNotifier<ResumeData?> {
  ResumeDataNotifier(this._store) : super(_load(_store));

  final LocalStore _store;

  static ResumeData? _load(LocalStore store) {
    final json = store.getJson(StoreKeys.resumeData);
    if (json == null) return null;
    try {
      return ResumeData.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  void save(ResumeData data) {
    state = data;
    _store.setJson(StoreKeys.resumeData, data.toJson());
  }

  void clear() {
    state = null;
    _store.remove(StoreKeys.resumeData);
  }
}

final resumeDataProvider =
    StateNotifierProvider<ResumeDataNotifier, ResumeData?>(
  (ref) => ResumeDataNotifier(ref.watch(localStoreProvider)),
);
