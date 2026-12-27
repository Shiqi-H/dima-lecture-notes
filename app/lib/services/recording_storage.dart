import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

/// An audio or video file chosen by the user, not copied yet.
class PickedRecording {
  const PickedRecording({required this.fileName, required this.read});

  final String fileName;
  final Stream<List<int>> Function() read;
}

/// The recordings on this device, one file per lecture.
class RecordingStorage {
  RecordingStorage({this._appFolder = getApplicationDocumentsDirectory});

  // the path of the app folder can change when the app is updated, so it must
  // not be saved anywhere
  final Future<Directory> Function() _appFolder;

  /// Recorded lectures are often videos: we only use their sound.
  static const extensions = ['m4a', 'mp3', 'wav', 'aac', 'flac', 'mp4', 'mov'];

  /// Lets the user choose a recording. Null if they change their mind.
  Future<PickedRecording?> pick() async {
    // not FileType.audio: on iOS it opens the music library instead of the
    // files, and it leaves out videos
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: extensions,
    );
    if (file == null) return null;
    return PickedRecording(fileName: file.name, read: file.readAsByteStream);
  }

  /// Deletes the copy that the file picker makes of a chosen file. The original
  /// of the user is not touched.
  Future<void> clearPicked() => FilePicker.clearTemporaryFiles();

  Future<Directory> _folder() async =>
      Directory('${(await _appFolder()).path}/recordings');

  Future<File?> _find(String lectureId) async {
    final folder = await _folder();
    if (!await folder.exists()) return null;
    await for (final file in folder.list()) {
      final name = file.uri.pathSegments.last;
      if (file is File && name.split('.').first == lectureId) return file;
    }
    return null;
  }

  /// Path of the recording, or null if it is not on this device.
  Future<String?> find(String lectureId) async =>
      (await _find(lectureId))?.path;

  /// Copies the recording into the app folder.
  Future<void> save(String lectureId, PickedRecording recording) async {
    // the player of iOS recognizes the format from the extension
    final extension = RegExp(r'\.[A-Za-z0-9]+$')
        .stringMatch(recording.fileName);
    final folder = await _folder();
    await folder.create(recursive: true);
    final file = File('${folder.path}/$lectureId${extension ?? ''}');
    try {
      // copied in chunks: a recording can be hundreds of MB
      await recording.read().cast<List<int>>().pipe(file.openWrite());
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    }
  }

  Future<void> delete(String lectureId) async =>
      (await _find(lectureId))?.delete();
}
