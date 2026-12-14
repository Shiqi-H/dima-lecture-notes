import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// An audio file chosen by the user, not copied yet.
class PickedRecording {
  const PickedRecording({required this.fileName, required this.read});

  final String fileName;
  final Stream<List<int>> Function() read;
}

/// Lets the user choose a recording and keeps a copy inside the app.
class RecordingImporter {
  /// Returns null if the user changes their mind.
  Future<PickedRecording?> pick() async {
    // on iOS the "audio" type opens the music library instead of the files
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    final file = await FilePicker.pickFile(
      type: isIos ? FileType.custom : FileType.audio,
      allowedExtensions: isIos
          ? ['m4a', 'mp3', 'wav', 'aac', 'ogg', 'flac']
          : null,
    );
    if (file == null) return null;
    return PickedRecording(fileName: file.name, read: file.readAsByteStream);
  }

  /// Copies the recording into the app folder and returns its path.
  Future<String> save(PickedRecording recording, {required String id}) async {
    final documents = await getApplicationDocumentsDirectory();
    final folder = Directory('${documents.path}/recordings');
    await folder.create(recursive: true);
    final file = File('${folder.path}/$id');
    try {
      // copied in chunks: a recording can be hundreds of MB
      await recording.read().cast<List<int>>().pipe(file.openWrite());
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    }
    return file.path;
  }
}
