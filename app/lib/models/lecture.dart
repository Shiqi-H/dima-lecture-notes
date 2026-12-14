/// One recorded lecture.
class Lecture {
  const Lecture({
    required this.id,
    required this.course,
    required this.title,
    required this.date,
    this.audioPath,
  });

  final String id;
  final String course;
  final String title;
  final DateTime date;

  /// The recording, stored on this device. Null for lectures without one.
  final String? audioPath;
}
