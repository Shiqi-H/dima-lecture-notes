import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/lecture.dart';
import '../services/recording_importer.dart';

final recordingImporterProvider = Provider((ref) => RecordingImporter());

/// The lectures of the user. Kept in memory for now, will come from Firestore
/// later. Starts with two fake ones.
class LecturesNotifier extends Notifier<List<Lecture>> {
  @override
  List<Lecture> build() => [
    Lecture(
      id: '1',
      course: 'DIMA',
      title: 'Lecture 1 - Introduction',
      date: DateTime(2026, 9, 22),
    ),
    Lecture(
      id: '2',
      course: 'DIMA',
      title: 'Lecture 2 - Flutter basics',
      date: DateTime(2026, 9, 29),
    ),
  ];

  /// Copies the recording into the app and adds a lecture for it.
  Future<Lecture> addRecording(
    PickedRecording recording, {
    required String title,
    required String course,
  }) async {
    final now = DateTime.now();
    final id = '${now.microsecondsSinceEpoch}';
    final lecture = Lecture(
      id: id,
      course: course,
      title: title,
      date: now,
      audioPath: await ref
          .read(recordingImporterProvider)
          .save(recording, id: id),
    );
    state = [...state, lecture];
    return lecture;
  }
}

final lecturesProvider = NotifierProvider<LecturesNotifier, List<Lecture>>(
  LecturesNotifier.new,
);

final lectureByIdProvider = Provider.family<Lecture?, String>((ref, id) {
  final lectures = ref.watch(lecturesProvider);
  for (final l in lectures) {
    if (l.id == id) return l;
  }
  return null;
});

/// Which lecture is open in the right pane on tablets.
class SelectedLectureNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) => state = id;
}

final selectedLectureIdProvider =
    NotifierProvider<SelectedLectureNotifier, String?>(
      SelectedLectureNotifier.new,
    );
