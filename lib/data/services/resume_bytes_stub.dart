import 'dart:typed_data';

/// Reads a picked file's bytes from disk. Web stub — on web the picker
/// always supplies bytes (`withData: true`), so this is never called.
/// The `dart:io` implementation lives in resume_bytes_io.dart and is
/// selected by the conditional import in resume_service.dart.
Future<Uint8List?> readFileBytes(String path) async => null;
