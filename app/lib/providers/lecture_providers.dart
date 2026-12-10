import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/lecture.dart';

/// Fake data for now, will come from Firestore later.
final lecturesProvider = Provider<List<Lecture>>((ref) {
  return [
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
});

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
