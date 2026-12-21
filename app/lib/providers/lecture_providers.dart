import '../services/slides.dart';
import '../services/reminders.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/lecture.dart';
import '../models/transcript.dart';
import '../services/recording_storage.dart';
import 'transcription_providers.dart';
import 'user_providers.dart';

final recordingStorageProvider = Provider((ref) => RecordingStorage());

/// The lectures of the user, newest first.
final lecturesProvider = StreamProvider<List<Lecture>>(
  (ref) =>
      ref.watch(userRepositoryProvider)?.watchLectures() ??
      Stream.value(const []),
);

final lectureByIdProvider = Provider.family<Lecture?, String>((ref, id) {
  final lectures = ref.watch(lecturesProvider).value ?? const [];
  for (final l in lectures) {
    if (l.id == id) return l;
  }
  return null;
});

/// Names of the courses, in alphabetical order.
final coursesProvider = Provider<List<String>>((ref) {
  final lectures = ref.watch(lecturesProvider).value ?? const [];
  return {for (final l in lectures) l.course}.toList()..sort();
});

/// Null if the lecture was not transcribed yet.
final transcriptProvider = StreamProvider.autoDispose
    .family<Transcript?, String>(
      (ref, lectureId) =>
          ref.watch(userRepositoryProvider)?.watchTranscript(lectureId) ??
          Stream.value(null),
    );

/// Path of the recording, null if it was imported on another device.
final audioPathProvider = FutureProvider.autoDispose.family<String?, String>(
  (ref, lectureId) => ref.watch(recordingStorageProvider).find(lectureId),
);

/// Adds and deletes lectures.
class LectureActions {
  LectureActions(this._ref);

  final Ref _ref;

  /// Copies the recording into the app, adds a lecture for it and starts the
  /// transcription. Returns the id of the lecture.
  Future<String> import(
    PickedRecording recording, {
    required String title,
    required String course,
  }) async {
    final repository = _ref.read(userRepositoryProvider)!;
    final id = repository.newLectureId();
    await _ref.read(recordingStorageProvider).save(id, recording);
    // not awaited: it would wait forever without internet
    unawaited(
      repository.saveLecture(
        Lecture(id: id, course: course, title: title, date: DateTime.now()),
      ),
    );
    unawaited(
      _ref.read(transcriptionProvider(id).notifier).start(course: course),
    );
    return id;
  }

  Future<void> delete(String id) async {
    if (_ref.read(selectedLectureIdProvider) == id) {
      _ref.read(selectedLectureIdProvider.notifier).select(null);
    }
    unawaited(_ref.read(userRepositoryProvider)!.deleteLecture(id));
    await _ref.read(recordingStorageProvider).delete(id);
    await Slides.delete(id).catchError((Object _) {});
    await Reminders.cancel(id).catchError((Object _) {});
  }
}

final lectureActionsProvider = Provider(LectureActions.new);

/// Which lecture is open in the right pane on tablets.
class SelectedLectureNotifier extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(userIdProvider); // start again when the user changes
    return null;
  }

  void select(String? id) => state = id;
}

final selectedLectureIdProvider =
    NotifierProvider<SelectedLectureNotifier, String?>(
      SelectedLectureNotifier.new,
    );
