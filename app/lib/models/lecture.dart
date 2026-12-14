/// One recorded lecture. The recording itself stays on the device that
/// imported it, see RecordingStorage.
class Lecture {
  const Lecture({
    required this.id,
    required this.course,
    required this.title,
    required this.date,
    this.jobId,
  });

  final String id;
  final String course;
  final String title;
  final DateTime date;

  /// The transcription running on our processing service, if any. Saved so that
  /// we can go on following it after the app was closed.
  final String? jobId;
}
