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

/// The recordings on this device, one file per lecture.
class RecordingStorage {
  /// Lets the user choose a recording. Null if they change their mind.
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

  // the path of the app folder can change when the app is updated, so it must
  // not be saved anywhere
  Future<File> _file(String lectureId) async {
    final documents = await getApplicationDocumentsDirectory();
    return File('${documents.path}/recordings/$lectureId');
  }

  /// Path of the recording, or null if it is not on this device.
  Future<String?> find(String lectureId) async {
    final file = await _file(lectureId);
    return await file.exists() ? file.path : null;
  }

  /// Copies the recording into the app folder.
  Future<void> save(String lectureId, PickedRecording recording) async {
    final file = await _file(lectureId);
    await file.parent.create(recursive: true);
    try {
      // copied in chunks: a recording can be hundreds of MB
      await recording.read().cast<List<int>>().pipe(file.openWrite());
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    }
  }

  Future<void> delete(String lectureId) async {
    final file = await _file(lectureId);
    if (await file.exists()) await file.delete();
  }
}
