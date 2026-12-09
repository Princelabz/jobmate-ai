import 'dart:io';
import 'dart:typed_data';

/// Reads a picked file's bytes from disk (mobile/desktop only — selected
/// by the conditional import in resume_service.dart).
Future<Uint8List?> readFileBytes(String path) async =>
    File(path).readAsBytes();
